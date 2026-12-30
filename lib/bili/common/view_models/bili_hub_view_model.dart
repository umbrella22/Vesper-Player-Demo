import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/bili_playback_target.dart';

import 'package:signals/signals_flutter.dart';

import 'package:vesper_media/download/download.dart';

import '../models/bili_models.dart';
import '../services/bili_api_core.dart';
import '../services/bili_client.dart';
import '../services/bili_history_store.dart';
import '../services/bili_logout_service.dart';
import '../services/bili_session_store.dart';
import '../services/bili_text.dart';

enum BiliHubTab { home, mine }

typedef BiliHubPlaybackTarget = BiliPlaybackTarget;

final class BiliHubException implements Exception {
  const BiliHubException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class BiliHubViewModel {
  BiliHubViewModel({
    BiliClient? client,
    BiliHistoryStore? historyStore,
    BiliSessionStore? sessionStore,
    BiliOfflineDownloadController? offlineController,
  }) : client = client ?? BiliClient.instance,
       historyStore = historyStore ?? const BiliHistoryStore(),
       sessionStore = sessionStore ?? const BiliSessionStore(),
       offlineController =
           offlineController ?? BiliOfflineDownloadController.instance {
    feedItems = _feedItems.readonly();
    results = _results.readonly();
    history = _history.readonly();
    profile = _profile.readonly();
    profilePendingVerification = _profilePendingVerification.readonly();
    selectedTab = _selectedTab.readonly();
    isBootstrapping = _isBootstrapping.readonly();
    isRefreshingFeed = _isRefreshingFeed.readonly();
    isLoadingMoreFeed = _isLoadingMoreFeed.readonly();
    isSearching = _isSearching.readonly();
    isLoadingMoreSearch = _isLoadingMoreSearch.readonly();
    isRefreshingProfile = _isRefreshingProfile.readonly();
    hasMoreFeed = _hasMoreFeed.readonly();
    hasMoreSearch = _hasMoreSearch.readonly();
    query = _query.readonly();
    activeSearchKeyword = _activeSearchKeyword.readonly();
    feedErrorMessage = _feedErrorMessage.readonly();
    searchErrorMessage = _searchErrorMessage.readonly();
    profileErrorMessage = _profileErrorMessage.readonly();
    directBvid = computed(() => biliExtractBvid(_query.value));
    showsSearchResults = computed(() => _activeSearchKeyword.value != null);
  }

  final BiliClient client;
  final BiliHistoryStore historyStore;
  final BiliSessionStore sessionStore;
  final BiliOfflineDownloadController offlineController;

  final _feedItems = signal<List<BiliFeedVideo>>(const <BiliFeedVideo>[]);
  final _results = signal<List<BiliSearchResult>>(const <BiliSearchResult>[]);
  final _history = signal<List<BiliPlaybackHistoryEntry>>(
    const <BiliPlaybackHistoryEntry>[],
  );
  static const _signedOutProfile = BiliUserProfile(
    isLoggedIn: false,
    name: '未登录',
    avatarUrl: '',
  );
  final _profile = signal(_signedOutProfile);
  final _profilePendingVerification = signal(false);
  int? _verifiedProfileRevision;
  int _profileRequestGeneration = 0;
  final _selectedTab = signal(BiliHubTab.home);
  final _isBootstrapping = signal(true);
  final _isRefreshingFeed = signal(false);
  final _isLoadingMoreFeed = signal(false);
  final _isSearching = signal(false);
  final _isLoadingMoreSearch = signal(false);
  final _isRefreshingProfile = signal(false);
  final _hasMoreFeed = signal(true);
  final _hasMoreSearch = signal(true);
  final _query = signal('');
  final _activeSearchKeyword = signal<String?>(null);
  final _feedErrorMessage = signal<String?>(null);
  final _searchErrorMessage = signal<String?>(null);
  final _profileErrorMessage = signal<String?>(null);
  final _feedPage = signal(1);
  final _searchPage = signal(1);
  var _feedRequestGeneration = 0;
  var _searchRequestGeneration = 0;

  late final ReadonlySignal<List<BiliFeedVideo>> feedItems;
  late final ReadonlySignal<List<BiliSearchResult>> results;
  late final ReadonlySignal<List<BiliPlaybackHistoryEntry>> history;
  late final ReadonlySignal<BiliUserProfile> profile;
  late final ReadonlySignal<bool> profilePendingVerification;
  late final ReadonlySignal<BiliHubTab> selectedTab;
  late final ReadonlySignal<bool> isBootstrapping;
  late final ReadonlySignal<bool> isRefreshingFeed;
  late final ReadonlySignal<bool> isLoadingMoreFeed;
  late final ReadonlySignal<bool> isSearching;
  late final ReadonlySignal<bool> isLoadingMoreSearch;
  late final ReadonlySignal<bool> isRefreshingProfile;
  late final ReadonlySignal<bool> hasMoreFeed;
  late final ReadonlySignal<bool> hasMoreSearch;
  late final ReadonlySignal<String> query;
  late final ReadonlySignal<String?> activeSearchKeyword;
  late final ReadonlySignal<String?> feedErrorMessage;
  late final ReadonlySignal<String?> searchErrorMessage;
  late final ReadonlySignal<String?> profileErrorMessage;
  late final FlutterComputed<String?> directBvid;
  late final FlutterComputed<bool> showsSearchResults;

  Future<void> bootstrap() async {
    // Session restore must never take the whole app down: a Keychain
    // PlatformException or a corrupt session file degrades to "not logged in"
    // instead of failing bootstrap. The store already guards its own read
    // paths; this is the last line of defense for unexpected failures.
    if (client.sessionRevision == 0 && !client.hasAuthenticatedSession) {
      try {
        final cookies = await sessionStore.loadCookies();
        if (_isBootstrapping.disposed) return;
        if (cookies.isNotEmpty && client.sessionRevision == 0) {
          client.restoreCookies(cookies);
        }
      } catch (error) {
        debugPrint('[BiliHub] session restore failed: ${error.runtimeType}');
      }
    }

    if (_isBootstrapping.disposed) return;
    try {
      await Future.wait(<Future<void>>[
        loadHistory(),
        loadFeed(),
        refreshProfile(
          clearInvalidSession: client.hasAuthenticatedSession,
          persistIfLoggedIn: true,
        ),
      ]);
    } finally {
      if (!_isBootstrapping.disposed) _isBootstrapping.value = false;
    }
  }

  Future<void> refreshAll() async {
    await Future.wait(<Future<void>>[
      loadHistory(),
      loadFeed(),
      refreshProfile(clearInvalidSession: true, persistIfLoggedIn: true),
    ]);
  }

  Future<void> loadHistory() async {
    try {
      final entries = await historyStore.loadEntries();
      if (!_history.disposed) _history.value = entries;
    } on Exception catch (error) {
      // History is optional. Keep the last successful read on storage failure.
      debugPrint('[BiliHub] history read failed: ${error.runtimeType}');
    }
  }

  Future<void> loadFeed() async {
    final generation = ++_feedRequestGeneration;
    _isRefreshingFeed.value = true;
    _isLoadingMoreFeed.value = false;
    _feedErrorMessage.value = null;
    _hasMoreFeed.value = true;

    try {
      final items = await client.fetchRecommendedFeed(page: 1);
      if (generation != _feedRequestGeneration) return;
      _feedItems.value = items;
      unawaited(client.prefetchFeedPlayback(items));
      _feedPage.value = 1;
      _hasMoreFeed.value = items.isNotEmpty;
    } catch (error) {
      if (generation != _feedRequestGeneration) return;
      _feedErrorMessage.value = biliErrorMessage(error);
    } finally {
      if (generation == _feedRequestGeneration) {
        _isRefreshingFeed.value = false;
      }
    }
  }

  Future<String?> loadMoreFeed() async {
    if (_isRefreshingFeed.value ||
        _isLoadingMoreFeed.value ||
        !_hasMoreFeed.value) {
      return null;
    }

    final nextPage = _feedPage.value + 1;
    final generation = _feedRequestGeneration;
    _isLoadingMoreFeed.value = true;

    try {
      final items = await client.fetchRecommendedFeed(page: nextPage);
      if (generation != _feedRequestGeneration) return null;
      final existingBvids = _feedItems.value.map((item) => item.bvid).toSet();
      final nextItems = items
          .where((item) => existingBvids.add(item.bvid))
          .toList(growable: false);
      _feedItems.value = <BiliFeedVideo>[..._feedItems.value, ...nextItems];
      unawaited(client.prefetchFeedPlayback(nextItems));
      _feedPage.value = nextPage;
      _hasMoreFeed.value = items.isNotEmpty && nextItems.isNotEmpty;
      return null;
    } catch (error) {
      if (generation != _feedRequestGeneration) return null;
      return '加载更多推荐失败：${biliErrorMessage(error)}';
    } finally {
      if (generation == _feedRequestGeneration) {
        _isLoadingMoreFeed.value = false;
      }
    }
  }

  Future<void> refreshProfile({
    required bool clearInvalidSession,
    required bool persistIfLoggedIn,
  }) async {
    final revision = client.sessionRevision;
    final request = ++_profileRequestGeneration;
    bool isCurrent() =>
        request == _profileRequestGeneration &&
        client.sessionRevision == revision;
    if (_verifiedProfileRevision != revision ||
        !client.hasAuthenticatedSession) {
      _setProfile(_signedOutProfile);
    }
    _profilePendingVerification.value =
        client.hasAuthenticatedSession && !_profile.value.isLoggedIn;
    _isRefreshingProfile.value = true;
    _profileErrorMessage.value = null;

    try {
      BiliUserProfile next;
      try {
        next = await client.fetchCurrentUserProfile();
      } catch (error) {
        if (!isCurrent()) return;
        _profileErrorMessage.value = biliErrorMessage(error);
        // Keep this session's last verified profile, or leave its restored
        // cookies pending confirmation until the next successful request.
        if (!isBiliSessionInvalidError(error)) return;
        next = _signedOutProfile;
      }
      if (!isCurrent()) return;
      _setProfile(next);
      if (next.isLoggedIn && persistIfLoggedIn) {
        await sessionStore.saveCookies(client.snapshotCookies());
      } else if (!next.isLoggedIn && clearInvalidSession) {
        client.clearSession();
        await sessionStore.clear();
      }
    } catch (error) {
      if (request == _profileRequestGeneration) {
        _profileErrorMessage.value = '本机登录信息同步失败，请重试。';
        debugPrint(
          '[BiliHub] session persistence failed: ${error.runtimeType}',
        );
      }
    } finally {
      if (request == _profileRequestGeneration) {
        _isRefreshingProfile.value = false;
      }
    }
  }

  void _setProfile(BiliUserProfile value) {
    _verifiedProfileRevision = value.isLoggedIn ? client.sessionRevision : null;
    _profile.value = value;
    _profilePendingVerification.value = false;
  }

  void updateQuery(String value) {
    _query.value = value.trim();
  }

  Future<void> runSearch() async {
    final keyword = _query.value;
    if (keyword.isEmpty) {
      return;
    }

    final requestGeneration = ++_searchRequestGeneration;
    _isSearching.value = true;
    _isLoadingMoreSearch.value = false;
    _searchErrorMessage.value = null;
    _results.value = const <BiliSearchResult>[];
    _searchPage.value = 1;
    _hasMoreSearch.value = true;
    _activeSearchKeyword.value = keyword;

    try {
      final nextResults = await client.searchVideos(keyword, page: 1);
      if (requestGeneration != _searchRequestGeneration) {
        return;
      }
      _results.value = nextResults;
      _hasMoreSearch.value = nextResults.isNotEmpty;
    } catch (error) {
      if (requestGeneration != _searchRequestGeneration) {
        return;
      }
      _searchErrorMessage.value = biliErrorMessage(error);
    } finally {
      if (requestGeneration == _searchRequestGeneration) {
        _isSearching.value = false;
      }
    }
  }

  Future<String?> loadMoreSearch() async {
    final keyword = _activeSearchKeyword.value;
    if (keyword == null ||
        _isSearching.value ||
        _isLoadingMoreSearch.value ||
        !_hasMoreSearch.value) {
      return null;
    }

    final nextPage = _searchPage.value + 1;
    final requestGeneration = _searchRequestGeneration;
    _isLoadingMoreSearch.value = true;

    try {
      final nextResults = await client.searchVideos(keyword, page: nextPage);
      if (requestGeneration != _searchRequestGeneration ||
          _activeSearchKeyword.value != keyword) {
        return null;
      }
      final existingBvids = _results.value.map((item) => item.bvid).toSet();
      final uniqueResults = nextResults
          .where((item) => existingBvids.add(item.bvid))
          .toList(growable: false);
      _results.value = <BiliSearchResult>[..._results.value, ...uniqueResults];
      _searchPage.value = nextPage;
      _hasMoreSearch.value = nextResults.isNotEmpty && uniqueResults.isNotEmpty;
      return null;
    } catch (error) {
      if (requestGeneration != _searchRequestGeneration) {
        return null;
      }
      return '加载更多搜索结果失败：${biliErrorMessage(error)}';
    } finally {
      if (requestGeneration == _searchRequestGeneration) {
        _isLoadingMoreSearch.value = false;
      }
    }
  }

  void clearSearch() {
    _searchRequestGeneration += 1;
    _query.value = '';
    _results.value = const <BiliSearchResult>[];
    _isSearching.value = false;
    _isLoadingMoreSearch.value = false;
    _searchErrorMessage.value = null;
    _activeSearchKeyword.value = null;
    _searchPage.value = 1;
    _hasMoreSearch.value = true;
  }

  void seedFeedForTesting(List<BiliFeedVideo> items) {
    _feedItems.value = items;
    _hasMoreFeed.value = false;
    _isBootstrapping.value = false;
  }

  Future<BiliHubPlaybackTarget> resolvePlaybackTarget(
    String bvid, {
    int? aid,
    int? cid,
    int? episodeId,
  }) async {
    return client.resolvePlaybackTarget(
      BiliPendingPlaybackTarget(
        bvid: bvid,
        aid: aid,
        cid: cid,
        episodeId: episodeId,
      ),
    );
  }

  Future<void> applyLoggedInProfile(BiliUserProfile nextProfile) async {
    _profileRequestGeneration++;
    _isRefreshingProfile.value = false;
    _setProfile(nextProfile);
    _profileErrorMessage.value = null;
    _selectedTab.value = BiliHubTab.mine;
    await Future.wait(<Future<void>>[loadFeed(), loadHistory()]);
  }

  Future<void> logout() async {
    await clearBiliAuthenticatedSession(
      client: client,
      sessionStore: sessionStore,
      offlineController: offlineController,
    );
    _profileRequestGeneration++;
    _isRefreshingProfile.value = false;
    _setProfile(_signedOutProfile);
    _profileErrorMessage.value = null;
    await loadFeed();
  }

  Future<void> refreshMine() {
    return Future.wait(<Future<void>>[
      loadHistory(),
      refreshProfile(clearInvalidSession: true, persistIfLoggedIn: true),
    ]).then((_) {});
  }

  void selectTab(BiliHubTab tab) {
    _selectedTab.value = tab;
  }

  void selectMineTab() {
    _selectedTab.value = BiliHubTab.mine;
  }

  void dispose() {
    _profileRequestGeneration++;
    _feedRequestGeneration += 1;
    _searchRequestGeneration += 1;
    directBvid.dispose();
    showsSearchResults.dispose();
    _feedItems.dispose();
    _results.dispose();
    _history.dispose();
    _profile.dispose();
    _profilePendingVerification.dispose();
    _selectedTab.dispose();
    _isBootstrapping.dispose();
    _isRefreshingFeed.dispose();
    _isLoadingMoreFeed.dispose();
    _isSearching.dispose();
    _isLoadingMoreSearch.dispose();
    _isRefreshingProfile.dispose();
    _hasMoreFeed.dispose();
    _hasMoreSearch.dispose();
    _query.dispose();
    _activeSearchKeyword.dispose();
    _feedErrorMessage.dispose();
    _searchErrorMessage.dispose();
    _profileErrorMessage.dispose();
    _feedPage.dispose();
    _searchPage.dispose();
  }
}
