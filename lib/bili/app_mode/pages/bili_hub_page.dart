import 'dart:async';
import 'dart:math' as math;

import '../../common/services/bili_playback_target.dart';

import 'package:vesper_media/media/diagnostics/media_playback_startup_timing.dart';

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import 'package:vesper_media/common/widgets/app_network_image.dart';
import 'package:vesper_media/media/design/app_icons.dart';
import 'package:vesper_media/media/design/app_typography.dart';
import 'package:vesper_media/app/design/app_glass_controls.dart';
import 'package:vesper_media/media/design/app_visual_theme.dart';
import 'package:vesper_media/app/services/app_settings_store.dart';
import 'package:vesper_media/app/services/bili_ui_mode_controller.dart';
import 'package:vesper_media/bili/common/models/bili_models.dart';
import 'package:vesper_media/bili/common/services/bili_api_core.dart';
import 'package:vesper_media/bili/common/services/bili_client.dart';
import 'package:vesper_media/bili/common/services/bili_history_store.dart';
import 'package:vesper_media/bili/common/services/bili_session_store.dart';
import 'package:vesper_media/bili/common/services/bili_text.dart'
    show biliFormatCount;
import 'package:vesper_media/bili/common/view_models/bili_hub_view_model.dart';
import 'package:vesper_media/bili/common/widgets/bili_cache_download_panel.dart';
import 'package:vesper_media/media/player/media_glass_sheet.dart';
import 'package:vesper_media/bili/common/widgets/bili_qr_login_sheet.dart';
import 'package:vesper_media/download/download.dart';
import 'package:vesper_media/bili/common/pages/bili_playback_page.dart';

import '../widgets/bili_video_grid_card.dart';
import 'bili_region_hub_page.dart';
import 'bili_library_page.dart';
import 'bili_favorites_page.dart';
import 'bili_settings_page.dart';
import 'bili_user_space_page.dart';

part 'bili_hub_common.dart';
part 'bili_hub_home.dart';
part 'bili_hub_mine.dart';

class BiliHubPage extends StatefulWidget {
  const BiliHubPage({
    super.key,
    this.client,
    this.historyStore,
    this.sessionStore,
    this.offlineController,
    this.appSettings,
    this.uiModeController,
  });

  final BiliClient? client;
  final BiliHistoryStore? historyStore;
  final BiliSessionStore? sessionStore;
  final BiliOfflineDownloadController? offlineController;
  final AppSettingsStore? appSettings;
  final BiliUiModeController? uiModeController;

  @override
  State<BiliHubPage> createState() => _BiliHubPageState();
}

class _BiliHubPageState extends State<BiliHubPage> {
  static const double _homeAppBarHeight = 48;
  static const ValueKey<String> _homeTopClearanceKey = ValueKey<String>(
    'bili-home-top-clearance',
  );

  late final TextEditingController _queryController;
  late final FocusNode _searchFocusNode;
  late final ScrollController _homeScrollController;
  late final ScrollController _mineScrollController;
  late ScrollController _bottomBarScrollController;
  late final GlassTabBarMinimizeController _bottomBarMinimizeController;
  late final BiliHubViewModel _viewModel;
  final _isSearchActive = signal(false);
  final _feedPageFailed = signal(false);
  final _searchPageFailed = signal(false);

  String get _query => _queryController.text.trim();

  ScrollController _scrollControllerFor(BiliHubTab tab) {
    return switch (tab) {
      BiliHubTab.home => _homeScrollController,
      BiliHubTab.mine => _mineScrollController,
    };
  }

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController();
    _searchFocusNode = FocusNode();
    _homeScrollController = ScrollController()..addListener(_handleHomeScroll);
    _mineScrollController = ScrollController();
    _bottomBarScrollController = _homeScrollController;
    _bottomBarMinimizeController = GlassTabBarMinimizeController(
      behavior: GlassBarMinimizeBehavior.onScrollDown,
    );
    _viewModel = BiliHubViewModel(
      client: widget.client,
      historyStore: widget.historyStore,
      sessionStore: widget.sessionStore,
      offlineController: widget.offlineController,
    );
    unawaited(_viewModel.bootstrap());
  }

  @override
  void dispose() {
    _bottomBarMinimizeController.dispose();
    _homeScrollController
      ..removeListener(_handleHomeScroll)
      ..dispose();
    _mineScrollController.dispose();
    _searchFocusNode.dispose();
    _queryController.dispose();
    _isSearchActive.dispose();
    _feedPageFailed.dispose();
    _searchPageFailed.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    _searchFocusNode.unfocus();
    if (_query.isEmpty) {
      return;
    }
    final directBvid = _viewModel.directBvid.value;
    if (directBvid != null) {
      await _openPlayback(directBvid);
      return;
    }
    _resetHomeScroll();
    _searchPageFailed.value = false;
    await _viewModel.runSearch();
  }

  void _resetHomeScroll() {
    if (_homeScrollController.hasClients && _homeScrollController.offset != 0) {
      _homeScrollController.jumpTo(0);
    }
  }

  void _clearSearch() {
    if (_viewModel.showsSearchResults.value) _resetHomeScroll();
    _queryController.clear();
    _viewModel.clearSearch();
  }

  void _updateSearchQuery(String value) {
    _viewModel.updateQuery(value);
    if (value.trim().isEmpty) {
      _clearSearch();
    }
  }

  void _setSearchActive(bool active) {
    if (active) {
      _openSearch();
      return;
    }
    _closeSearch();
  }

  void _openSearch() {
    if (_viewModel.selectedTab.value != BiliHubTab.home) {
      _selectTab(BiliHubTab.home);
    }
    _bottomBarMinimizeController.expand();
    _isSearchActive.value = true;
  }

  void _closeSearch() {
    _searchFocusNode.unfocus();
    _clearSearch();
    _bottomBarMinimizeController.expand();
    _isSearchActive.value = false;
  }

  void _selectTab(BiliHubTab tab) {
    if (_isSearchActive.value) {
      _closeSearch();
    } else {
      _bottomBarMinimizeController.expand();
    }
    if (_viewModel.selectedTab.value == tab) {
      return;
    }
    _viewModel.selectTab(tab);
    _observeBottomBarScrollController(tab);
  }

  void _observeBottomBarScrollController(BiliHubTab tab) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _viewModel.selectedTab.value != tab) {
        return;
      }
      final nextController = _scrollControllerFor(tab);
      if (identical(_bottomBarScrollController, nextController)) {
        return;
      }
      setState(() {
        _bottomBarScrollController = nextController;
      });
    });
  }

  void _handlePopInvoked(bool didPop) {
    if (didPop || !_isSearchActive.value) {
      return;
    }
    if (_searchFocusNode.hasFocus) {
      _searchFocusNode.unfocus();
      return;
    }
    _closeSearch();
  }

  void _handleHomeScroll() {
    if (_viewModel.selectedTab.value != BiliHubTab.home ||
        !_homeScrollController.hasClients) {
      return;
    }
    final position = _homeScrollController.position;
    if (position.extentAfter > 900) {
      return;
    }
    if (_viewModel.showsSearchResults.value) {
      if (!_searchPageFailed.value) unawaited(_loadMoreSearch());
      return;
    }
    if (!_feedPageFailed.value) unawaited(_loadMoreFeed());
  }

  Future<void> _loadMoreFeed() async {
    _feedPageFailed.value = false;
    final message = await _viewModel.loadMoreFeed();
    if (message != null && mounted) {
      _feedPageFailed.value = true;
      _showMessage(message);
    }
  }

  Future<void> _loadMoreSearch() async {
    _searchPageFailed.value = false;
    final message = await _viewModel.loadMoreSearch();
    if (message != null && mounted) {
      _searchPageFailed.value = true;
      _showMessage(message);
    }
  }

  Future<void> _openPlayback(String bvid, {int? cid}) async {
    final timing = MediaPlaybackStartupTiming()..markPushed();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BiliPlaybackPage.pending(
          pendingTarget: BiliPendingPlaybackTarget(bvid: bvid, cid: cid),
          startupTiming: timing,
          client: _viewModel.client,
          historyStore: _viewModel.historyStore,
          offlineController: _viewModel.offlineController,
        ),
      ),
    );
    await _viewModel.loadHistory();
  }

  Future<void> _openHomeCacheSurface(_HomeVideoItem item) async {
    final isPortrait =
        MediaQuery.sizeOf(context).height >= MediaQuery.sizeOf(context).width;
    if (isPortrait) {
      await showMediaGlassSheet<void>(
        context: context,
        contentHandlesScrolling: true,
        contentPadding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        builder: (_) => _HomeCacheSurface(
          client: _viewModel.client,
          historyStore: _viewModel.historyStore,
          bvid: item.bvid,
          controller: _viewModel.offlineController,
          onMessage: _showMessage,
        ),
      );
      return;
    }

    await showMediaReadableSideDrawer<void>(
      context: context,
      surfaceKey: const ValueKey<String>('media-readable-home-cache-drawer'),
      scrollable: false,
      builder: (_) => _HomeCacheSurface(
        client: _viewModel.client,
        historyStore: _viewModel.historyStore,
        bvid: item.bvid,
        controller: _viewModel.offlineController,
        onMessage: _showMessage,
      ),
    );
  }

  Future<void> _openOfflineCachePage() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OfflineCachePage(
          controller: _viewModel.offlineController,
          client: _viewModel.client,
          historyStore: _viewModel.historyStore,
        ),
      ),
    );
  }

  Future<void> _openRegionHub() async {
    final hasSession =
        _viewModel.profile.value.isLoggedIn ||
        _viewModel.client.hasAuthenticatedSession;
    if (!hasSession) {
      final shouldLogin = await _confirmRegionLogin();
      if (!mounted || shouldLogin != true) {
        return;
      }
      await _openQrLogin();
      if (!mounted ||
          (!_viewModel.profile.value.isLoggedIn &&
              !_viewModel.client.hasAuthenticatedSession)) {
        return;
      }
    }
    final duration = AppVisualTokens.motionDuration(
      context,
      AppVisualTokens.overlayDuration,
    );
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        transitionsBuilder: (_, animation, _, child) {
          if (duration == Duration.zero) return child;
          return SlideTransition(
            position: animation.drive(
              Tween<Offset>(
                begin: const Offset(-1, 0),
                end: Offset.zero,
              ).chain(CurveTween(curve: Curves.easeOutCubic)),
            ),
            child: child,
          );
        },
        pageBuilder: (_, _, _) => BiliRegionHubPage(
          client: _viewModel.client,
          historyStore: _viewModel.historyStore,
          offlineController: _viewModel.offlineController,
        ),
      ),
    );
  }

  Future<bool?> _confirmRegionLogin() {
    return showMediaGlassDialog<bool>(
      context: context,
      title: '需要登录',
      message: '分区内容需要登录后才能观看，请先登录 Bilibili 账号。',
      actions: const [
        MediaGlassDialogAction(label: '取消', value: false),
        MediaGlassDialogAction(label: '登录', value: true, isPrimary: true),
      ],
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BiliSettingsPage(
          appSettings: widget.appSettings,
          client: _viewModel.client,
          historyStore: _viewModel.historyStore,
          uiModeController: widget.uiModeController,
          sessionStore: _viewModel.sessionStore,
          offlineController: _viewModel.offlineController,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _viewModel.refreshProfile(
      clearInvalidSession: true,
      persistIfLoggedIn: true,
    );
  }

  Future<void> _openQrLogin() async {
    final profile = await showBiliQrLoginSheet(
      context: context,
      client: _viewModel.client,
      sessionStore: _viewModel.sessionStore,
    );
    if (profile == null || !mounted) {
      return;
    }
    await _viewModel.applyLoggedInProfile(profile);
    if (!mounted) {
      return;
    }
    _bottomBarMinimizeController.expand();
    _observeBottomBarScrollController(BiliHubTab.mine);
  }

  void _handleAccountEntry() {
    if (_viewModel.isBootstrapping.value ||
        _viewModel.profile.value.isLoggedIn ||
        _viewModel.profilePendingVerification.value) {
      _selectTab(BiliHubTab.mine);
      return;
    }
    unawaited(_openQrLogin());
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openLibrary(BiliLibrarySection section) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BiliLibraryPage(
          client: _viewModel.client,
          initialSection: section,
          historyStore: _viewModel.historyStore,
          offlineController: _viewModel.offlineController,
          onLoginTap: _openQrLogin,
        ),
      ),
    );
  }

  Future<void> _openFavorites() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BiliFavoritesPage(
          client: _viewModel.client,
          historyStore: _viewModel.historyStore,
          offlineController: _viewModel.offlineController,
          onLoginTap: _openQrLogin,
        ),
      ),
    );
  }

  Future<void> _openOwnSpace() async {
    final profile = _viewModel.profile.value;
    final mid = profile.mid;
    if (!profile.isLoggedIn || mid == null || mid <= 0) {
      await _openQrLogin();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BiliUserSpacePage(
          client: _viewModel.client,
          user: BiliFollowingUser(
            mid: mid,
            name: profile.name,
            avatarUrl: profile.avatarUrl,
            vipLabel: profile.vipLabel,
          ),
          isSelf: true,
          historyStore: _viewModel.historyStore,
          offlineController: _viewModel.offlineController,
          onLoginTap: _openQrLogin,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (context) {
        final selectedTab = _viewModel.selectedTab.value;
        final searchActive = _isSearchActive.value;
        final visualTheme = AppVisualTheme.of(context);
        return PopScope<void>(
          canPop: !searchActive,
          onPopInvokedWithResult: (didPop, _) => _handlePopInvoked(didPop),
          child: AppGlassScaffold(
            backgroundColor: visualTheme.background,
            statusBarStyle: GlassStatusBarStyle.auto,
            // Material wrappers hide the bars from GlassScaffold's detection
            // (liquid_glass_widgets#744). Only the opaque fallback needs a fade.
            topEdgeFade: false,
            bottomEdgeFade: MediaQuery.highContrastOf(context),
            resizeToAvoidBottomInset: true,
            appBarHeight: _homeAppBarHeight,
            bottomBarHeight: AppGlassBottomNavigation.extent,
            appBar: selectedTab == BiliHubTab.home
                ? _buildHomeAppBar(context)
                : null,
            body: switch (selectedTab) {
              BiliHubTab.home => _buildHomeTab(),
              BiliHubTab.mine => _MineTab(
                scrollController: _mineScrollController,
                profile: _viewModel.profile.value,
                profileErrorMessage: _viewModel.profileErrorMessage.value,
                hasUnverifiedProfile:
                    _viewModel.profilePendingVerification.value,
                isRefreshingProfile:
                    _viewModel.isBootstrapping.value ||
                    _viewModel.isRefreshingProfile.value,
                historyCount: _viewModel.history.value.length,
                onLoginTap: _openQrLogin,
                onSpaceTap: () => unawaited(_openOwnSpace()),
                onFavoritesTap: () => unawaited(_openFavorites()),
                onCacheTap: () => unawaited(_openOfflineCachePage()),
                onHistoryTap: () async {
                  await _openLibrary(BiliLibrarySection.history);
                },
                onFollowingTap: () =>
                    unawaited(_openLibrary(BiliLibrarySection.following)),
                onWatchLaterTap: () =>
                    unawaited(_openLibrary(BiliLibrarySection.watchLater)),
                onSettingsTap: () => unawaited(_openSettings()),
                onRefresh: _viewModel.refreshMine,
              ),
            },
            bottomBar: _HubNavigationBar(
              selectedTab: selectedTab,
              onSelected: _selectTab,
              minimizeController: _bottomBarMinimizeController,
              scrollController: _bottomBarScrollController,
              search: AppGlassNavigationSearchConfig(
                controller: _queryController,
                focusNode: _searchFocusNode,
                isActive: searchActive,
                isLoading: _viewModel.isSearching.value,
                onActiveChanged: _setSearchActive,
                onChanged: _updateSearchQuery,
                onSubmitted: (_) => unawaited(_runSearch()),
                onClear: _clearSearch,
              ),
            ),
          ),
        );
      },
    );
  }

  GlassAppBar _buildHomeAppBar(BuildContext context) {
    final theme = Theme.of(context);
    final visualTheme = AppVisualTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final solid =
        MediaQuery.highContrastOf(context) ||
        GlassAdaptiveScopeData.maybeOf(context)?.effectiveQuality ==
            GlassQuality.minimal;
    return GlassAppBar(
      scrollController: _homeScrollController,
      surfaceStyle: GlassAppBarSurfaceStyle.fullBlur,
      surfaceAppearanceExtent: 56,
      backdropBlurSigma: solid ? 0 : 18,
      backdropTint: visualTheme.surface.withValues(
        alpha: solid
            ? 1
            : isDark
            ? 0.74
            : 0.82,
      ),
      bottomBorder: BorderSide(
        color: (isDark ? Colors.white : Colors.black).withValues(
          alpha: isDark ? 0.16 : 0.08,
        ),
        width: 0.5,
      ),
      toolbarHeight: _homeAppBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      leading: _RegionMenuButton(
        key: const ValueKey<String>('bili-home-region-button'),
        onTap: _openRegionHub,
      ),
      title: Text(
        _viewModel.showsSearchResults.value ? '搜索结果' : '推荐',
        key: const ValueKey<String>('bili-home-title'),
        style: theme.textTheme.titleMedium?.copyWith(
          color: visualTheme.textPrimary,
          fontWeight: AppTypography.titleWeight,
        ),
      ),
      actions: [
        _AvatarButton(
          key: const ValueKey<String>('bili-home-avatar-button'),
          name: _viewModel.profilePendingVerification.value
              ? ''
              : _viewModel.profile.value.name,
          avatarUrl: _viewModel.profile.value.avatarUrl,
          onTap: _handleAccountEntry,
        ),
      ],
    );
  }

  Widget _buildHomeTab() {
    return RefreshIndicator(
      onRefresh: () async {
        if (_viewModel.showsSearchResults.value) {
          // Refresh the submitted results even if the field now contains a draft.
          final submitted = _viewModel.activeSearchKeyword.value!;
          final draft = _viewModel.query.value;
          _viewModel.updateQuery(submitted);
          _searchPageFailed.value = false;
          final request = _viewModel.runSearch();
          _viewModel.updateQuery(draft);
          await request;
        } else {
          _feedPageFailed.value = false;
          await _viewModel.refreshAll();
        }
      },
      child: CustomScrollView(
        key: const PageStorageKey<String>('bili-hub-home-scroll'),
        controller: _homeScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              key: _homeTopClearanceKey,
              height: MediaQuery.paddingOf(context).top + _homeAppBarHeight,
            ),
          ),
          SignalBuilder(builder: _buildHomeBody),
          SliverToBoxAdapter(
            child: SizedBox(
              key: AppGlassBottomNavigation.contentClearanceKey,
              height: AppGlassBottomNavigation.contentClearance(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeBody(BuildContext context) {
    final showsSearchResults = _viewModel.showsSearchResults.value;
    late final int itemCount;
    late final _HomeVideoItem Function(int index) itemAt;
    if (showsSearchResults) {
      final results = _viewModel.results.value;
      itemCount = results.length;
      itemAt = (index) => _HomeVideoItem.fromSearch(results[index]);
    } else {
      final feedItems = _viewModel.feedItems.value;
      itemCount = feedItems.length;
      itemAt = (index) => _HomeVideoItem.fromFeed(feedItems[index]);
    }

    if (_viewModel.isBootstrapping.value) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        if (showsSearchResults && _viewModel.searchErrorMessage.value != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: _InlineErrorBanner(
                message: _viewModel.searchErrorMessage.value!,
                actionLabel: '重新搜索',
                onPressed: _runSearch,
              ),
            ),
          ),
        if (!showsSearchResults && _viewModel.feedErrorMessage.value != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: _InlineErrorBanner(
                message: _viewModel.feedErrorMessage.value!,
                actionLabel: '重新加载',
                onPressed: _viewModel.loadFeed,
              ),
            ),
          ),
        if (itemCount == 0 &&
            (showsSearchResults
                ? _viewModel.isSearching.value
                : _viewModel.isRefreshingFeed.value))
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (showsSearchResults &&
            !_viewModel.isSearching.value &&
            _viewModel.searchErrorMessage.value == null &&
            itemCount == 0)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: _EmptyPanel(
                title: '没有搜到内容',
                body: '试试更短的关键词，或者直接贴 BV 号和完整视频链接。',
              ),
            ),
          )
        else
          _HomeVideoGrid(
            itemCount: itemCount,
            itemAt: itemAt,
            onTap: (item) => _openPlayback(item.bvid, cid: item.cid),
            onCacheTap: (item) => unawaited(_openHomeCacheSurface(item)),
          ),
        if (itemCount > 0)
          SliverToBoxAdapter(
            child:
                (showsSearchResults
                    ? _searchPageFailed.value
                    : _feedPageFailed.value)
                ? Center(
                    child: TextButton(
                      onPressed: showsSearchResults
                          ? _loadMoreSearch
                          : _loadMoreFeed,
                      child: const Text('重试加载更多'),
                    ),
                  )
                : _LoadMoreFooter(
                    isLoading: showsSearchResults
                        ? _viewModel.isLoadingMoreSearch.value
                        : _viewModel.isLoadingMoreFeed.value,
                    hasMore: showsSearchResults
                        ? _viewModel.hasMoreSearch.value
                        : _viewModel.hasMoreFeed.value,
                  ),
          ),
      ],
    );
  }
}
