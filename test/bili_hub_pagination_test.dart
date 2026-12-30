import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vesper_media/bili/common/models/bili_models.dart';
import 'package:vesper_media/bili/common/services/bili_client.dart';
import 'package:vesper_media/bili/common/services/bili_history_store.dart';
import 'package:vesper_media/bili/common/view_models/bili_hub_view_model.dart';

void main() {
  test(
    'unreadable history never blocks feed or clears previously loaded entries',
    () async {
      final root = await Directory.systemTemp.createTemp('hub-history-');
      addTearDown(() => root.delete(recursive: true));
      final path = '${root.path}/history';
      final store = BiliHistoryStore(
        baseDirectory: Directory(path),
        legacyDirectory: root,
      );
      final client = _PagingClient()..clearSession();
      final model = BiliHubViewModel(client: client, historyStore: store);
      addTearDown(model.dispose);
      await File(path).create();
      final startup = model.bootstrap();
      client.feedRequests.single.complete([_feed('first')]);
      await startup;
      expect(model.isBootstrapping.value, isFalse);
      expect(model.feedItems.value.single.bvid, 'first');
      expect(model.history.value, isEmpty);

      await File(path).delete();
      await store.saveEntry(
        BiliPlaybackHistoryEntry.fromJson({'bvid': 'saved'}),
      );
      await model.loadHistory();
      await Directory(path).delete(recursive: true);
      await File(path).create();
      await model.loadHistory();
      expect(model.history.value.single.bvid, 'saved');
    },
  );

  test(
    'disposing during bootstrap ignores late history and feed results',
    () async {
      final root = await Directory.systemTemp.createTemp('hub-dispose-');
      addTearDown(() => root.delete(recursive: true));
      final client = _PagingClient()..clearSession();
      final model = BiliHubViewModel(
        client: client,
        historyStore: BiliHistoryStore(
          baseDirectory: root,
          legacyDirectory: root,
        ),
      );
      final startup = model.bootstrap();
      model.dispose();
      client.feedRequests.single.complete([_feed('late')]);
      await startup;
    },
  );

  for (final nextPage in [false, true]) {
    for (final fails in [false, true]) {
      test(
        'dispose invalidates search (nextPage=$nextPage, fails=$fails)',
        () async {
          final client = _PagingClient();
          final model = BiliHubViewModel(client: client)..updateQuery('query');
          if (nextPage) await model.runSearch();
          final pending = Completer<List<BiliSearchResult>>();
          client.pendingSearch = pending;
          final request = nextPage ? model.loadMoreSearch() : model.runSearch();
          expect(client.searchRequests.last, nextPage ? 'query:2' : 'query:1');
          model.dispose();
          if (fails) {
            pending.completeError(StateError('late error'));
          } else {
            pending.complete([]);
          }
          await request;
        },
      );
    }
  }

  test(
    'refresh discards old pages without clearing a newer loading state',
    () async {
      final client = _PagingClient();
      final model = BiliHubViewModel(client: client);
      addTearDown(model.dispose);
      final initial = model.loadFeed();
      client.feedRequests.last.complete([_feed('old-first')]);
      await initial;

      final oldPage = model.loadMoreFeed();
      final oldRequest = client.feedRequests.last;
      final refresh = model.loadFeed();
      client.feedRequests.last.complete([_feed('new-first')]);
      await refresh;
      final newPage = model.loadMoreFeed();
      final newRequest = client.feedRequests.last;

      oldRequest.complete([_feed('old-second')]);
      await oldPage;
      expect(model.feedItems.value.map((item) => item.bvid), ['new-first']);
      expect(model.isLoadingMoreFeed.value, isTrue);
      newRequest.complete([_feed('new-second')]);
      await newPage;
      expect(model.feedItems.value.map((item) => item.bvid), [
        'new-first',
        'new-second',
      ]);
      expect(client.feedPages, [1, 2, 1, 2]);
    },
  );

  test(
    'only the latest refresh may publish an error or clear loading',
    () async {
      final client = _PagingClient();
      final model = BiliHubViewModel(client: client);
      addTearDown(model.dispose);
      final first = model.loadFeed();
      final second = model.loadFeed();
      client.feedRequests.first.completeError(StateError('stale request'));
      await first;
      expect(model.isRefreshingFeed.value, isTrue);
      expect(model.feedErrorMessage.value, isNull);
      client.feedRequests.last.complete([_feed('new')]);
      await second;
      expect(model.feedItems.value.single.bvid, 'new');
      expect(model.isRefreshingFeed.value, isFalse);
    },
  );

  test('unsubmitted draft preserves pagination of submitted results', () async {
    final client = _PagingClient();
    final model = BiliHubViewModel(client: client);
    addTearDown(model.dispose);
    model.updateQuery('submitted-A');
    await model.runSearch();
    model.updateQuery('draft-B');
    await model.loadMoreSearch();
    expect(client.searchRequests, ['submitted-A:1', 'submitted-A:2']);
    expect(model.activeSearchKeyword.value, 'submitted-A');
    expect(model.query.value, 'draft-B');
    expect(model.results.value, hasLength(2));
    expect(model.showsSearchResults.value, isTrue);
  });
}

class _PagingClient extends BiliClient {
  final feedRequests = <Completer<List<BiliFeedVideo>>>[];
  final feedPages = <int>[];
  final searchRequests = <String>[];
  Completer<List<BiliSearchResult>>? pendingSearch;

  @override
  Future<BiliUserProfile> fetchCurrentUserProfile() async =>
      const BiliUserProfile(isLoggedIn: false, name: '', avatarUrl: '');

  @override
  Future<void> prefetchFeedPlayback(List<BiliFeedVideo> items) async {}

  @override
  Future<List<BiliFeedVideo>> fetchRecommendedFeed({int page = 1}) {
    feedPages.add(page);
    final request = Completer<List<BiliFeedVideo>>();
    feedRequests.add(request);
    return request.future;
  }

  @override
  Future<List<BiliSearchResult>> searchVideos(
    String keyword, {
    int page = 1,
  }) async {
    searchRequests.add('$keyword:$page');
    if (pendingSearch case final pending?) return pending.future;
    return [
      BiliSearchResult(
        aid: page,
        bvid: '$keyword:$page',
        title: keyword,
        author: '',
        coverUrl: '',
        durationLabel: '',
        playCountLabel: '',
        danmakuCountLabel: '',
      ),
    ];
  }
}

BiliFeedVideo _feed(String id) => BiliFeedVideo(
  aid: 1,
  bvid: id,
  title: id,
  author: '',
  coverUrl: '',
  durationLabel: '',
  playCountLabel: '',
  danmakuCountLabel: '',
);
