import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:signals/signals_flutter.dart';
import 'package:vesper_player/vesper_player.dart';
import 'package:vesper_player_ui/vesper_player_ui.dart' as vesper_ui;

import 'package:vesper_media/media/design/app_icons.dart';
import 'package:vesper_media/media/design/app_stage_skin.dart';
import 'package:vesper_media/media/design/app_visual_theme.dart';
import 'package:vesper_media/media/media.dart';
import 'package:vesper_media/media/player/media_glass_sheet.dart';

import '../diagnostics/media_diagnostics_report_share.dart';

import 'desktop_playback_chrome.dart';
import 'desktop_session_volume.dart';
import 'media_listen_mode_view.dart';
import 'media_video_content.dart';

part 'media_playback_page_actions.dart';
part 'media_playback_page_diagnostics.dart';
part 'media_playback_page_phone.dart';
part 'media_playback_page_tv.dart';
part 'media_playback_page_surfaces.dart';

enum TvPlaybackPanelType { none, quality, speed, subtitles, danmaku, pages }

enum _PlaybackInfoTab { intro, comments }

enum _MediaPlaybackDisplayMode { video, listen }

/// 通用播放页壳。
///
/// 平台差异全部经构造槽位注入：
/// - [viewModel]：播放编排（调用方构造并管理生命周期）
/// - [binding]：单次播放的互动能力与内容面板
/// - [deviceControls]：亮度/音量设备控制
/// - [presentation]：系统呈现策略
/// - [contentTabsTrailing]/[tuningCacheEntry]/[tvControlBarExtras]/[tvFallbackHome]：
///   平台扩展 UI（弹幕入口/缓存入口/稍后再看/TV 首页回退）
/// - [recoveryDialogBuilder]：播放恢复失败提示（平台视觉）
class MediaPlaybackPage extends StatefulWidget {
  const MediaPlaybackPage({
    super.key,
    required this.viewModel,
    this.presentationMode = MediaPlaybackPresentationMode.phone,
    this.binding = const MediaPlaybackBinding(),
    this.deviceControls = const MediaNoopDeviceControls(),
    this.contentTabsTrailing,
    this.danmakuComposer,
    this.danmakuSendController,
    this.onDanmakuEventSelected,
    this.tuningCacheEntry,
    this.danmakuSettingsSurface,
    this.danmakuSettingsListenable,
    this.onDanmakuSettingsChanged,
    this.tvControlBarExtras = const <Widget>[],
    this.tvFallbackHome,
    this.recoveryDialogBuilder,
    this.presentation = MediaPlaybackPresentation.noop,
    this.onPushPlayback,
  });

  /// 播放编排 view model（调用方构造并负责 dispose）。
  final MediaPlaybackViewModel viewModel;

  final MediaPlaybackPresentationMode presentationMode;

  /// 页面级动态能力；缺省不渲染互动栏与内容 tab。
  final MediaPlaybackBinding binding;

  final MediaPlayerDeviceControls deviceControls;

  /// 内容 tab 尾部扩展（如弹幕入口胶囊）。
  final Widget? contentTabsTrailing;

  /// 手机内容 tab 尾部的弹幕发送入口，优先于 [contentTabsTrailing]。
  ///
  /// 壳提供当前位置读取函数，弹出的输入栏在提交时调用，避免使用打开时
  /// 的旧位置。平台未声明发送能力时为空。
  final Widget Function(int Function() currentPositionMs)? danmakuComposer;

  /// 点击一条可见弹幕（暂停时可用）；为空表示画布不接收触摸。
  final ValueChanged<MediaDanmakuEvent>? onDanmakuEventSelected;

  /// 弹幕发送通道：壳把它绑定到当前弹幕会话，供 [danmakuComposer] 使用。
  final MediaDanmakuSendController? danmakuSendController;

  /// 调校面板的离线缓存入口（下载保持 app 级）。
  final Widget? tuningCacheEntry;

  /// 平台提供的完整弹幕设置区域；横屏播放器将它放入独立侧边抽屉。
  /// 为空时弹幕设置入口完全折叠，不保留控制栏宽度。
  final Widget? danmakuSettingsSurface;

  final ValueListenable<MediaDanmakuOverlaySettings>? danmakuSettingsListenable;
  final ValueChanged<MediaDanmakuOverlaySettings>? onDanmakuSettingsChanged;

  /// TV 控制条右侧扩展按钮（如稍后再看）。
  final List<Widget> tvControlBarExtras;

  /// TV 返回栈底时的平台首页。
  final Widget? tvFallbackHome;

  /// 播放恢复失败提示对话框（平台视觉）；缺省使用默认对话框。
  final Future<bool?> Function(
    BuildContext context,
    MediaPlaybackRecoveryNotice notice,
  )?
  recoveryDialogBuilder;

  /// 系统呈现策略。
  final MediaPlaybackPresentation presentation;

  /// 打开新播放页（相关视频跳转等），由平台实现。
  final void Function(MediaDetail detail, MediaPlaybackEntry entry)?
  onPushPlayback;

  @override
  State<MediaPlaybackPage> createState() => _MediaPlaybackPageState();
}

class _MediaPlaybackPageState extends State<MediaPlaybackPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final MediaPlaybackViewModel _viewModel;
  MediaContentSurfaces? _contentSurfaces;
  late final MediaPlaybackContentHost _contentHost;
  void Function()? _messageEffect;
  void Function()? _diagnosticsTargetEffect;
  void Function()? _controllerEffect;
  void Function()? _fullscreenPresentationEffect;
  bool? _fullscreenPortrait;
  Future<void> _presentationTail = Future<void>.value();

  /// 内容 tab 控制器；平台未声明内容面板时为 null（不渲染 tab 区）。
  /// build 中按能力同步（评论面板可用性依赖 context，initState 无法判定）。
  TabController? _infoTabController;
  int _infoTabCount = 0;

  /// 评论面板可用性缓存：按 entry 失效（nullable builder 接收当前 target，
  /// 分 P 之间评论能力可能不同），surfaces 不换。
  bool? _commentsAvailable;
  String? _commentsAvailableEntryId;
  bool _settingsSurfaceOpen = false;
  bool _danmakuSettingsSurfaceOpen = false;
  bool _performanceDiagnosticsSurfaceOpen = false;
  bool _castingSurfaceOpen = false;
  bool _dlnaPickerOpen = false;
  _PlaybackInfoTab _selectedInfoTab = _PlaybackInfoTab.intro;
  bool _commentsRepliesOpen = false;
  final ScrollController _commentsScrollController = ScrollController();
  final ScrollController _commentRepliesScrollController = ScrollController(
    keepScrollOffset: false,
  );
  final ScrollController _relatedScrollController = ScrollController();
  final TextEditingController _commentComposerController =
      TextEditingController();
  final FocusNode _commentComposerFocusNode = FocusNode(
    debugLabel: 'comment_composer',
  );
  double _mobileStageCollapseOffset = 0;
  double? _scheduledMobileStageCollapseOffset;
  bool _mobileStageCollapseFrameScheduled = false;
  int _presentationGeneration = 0;
  bool _tvControlBarVisible = false;
  bool _desktopPointerControls = false;
  TvPlaybackPanelType _tvPanel = TvPlaybackPanelType.none;
  final FocusNode _tvPlaybackFocusNode = FocusNode(debugLabel: 'tv_playback');
  final Map<TvPlaybackPanelType, FocusNode> _tvPanelButtonFocusNodes =
      <TvPlaybackPanelType, FocusNode>{};
  TvPlaybackPanelType? _lastOpenedTvPanel;
  bool _tvPlaybackInitialFocusRequested = false;
  bool _playbackRecoveryDialogVisible = false;
  bool _tvBackDispatchPending = false;
  _MediaPlaybackDisplayMode _displayMode = _MediaPlaybackDisplayMode.video;
  late final Signal<MediaDanmakuOverlaySettings> _danmakuSettingsSignal;
  final Signal<bool?> _diagnosticsDanmakuEnabledOverride = Signal<bool?>(null);
  late final MediaPlaybackPerformanceDiagnosticsController
  _performanceDiagnosticsController;
  String? _diagnosticsPlaybackTargetIdentity;

  /// 播放舞台的稳定 key。内联 / 全屏 / 小窗只是同一页面内的布局分支：
  /// 舞台连同平台视图与弹幕层必须被原地搬移，不能重建。重建会销毁
  /// Android 平台视图，弹幕层把「几何未知」当作必须隐藏，只能等新视图
  /// 重新上报；上报一旦没到，弹幕会在整个分支内消失（退出分支才恢复）。
  VesperPlayerController? _stageKeyController;
  GlobalKey _stageKey = GlobalKey(debugLabel: 'media-playback-stage');

  VesperPlayerController? _pictureInPictureController;
  StreamSubscription<VesperPlayerPictureInPictureEvent>?
  _pictureInPictureEvents;
  final Signal<bool> _pictureInPicturePresentation = Signal<bool>(false);
  bool _pictureInPictureSupported = false;
  bool _pictureInPictureAvailabilityPolled = false;
  Timer? _pictureInPictureRetry;

  bool get _isTvMode =>
      widget.presentationMode == MediaPlaybackPresentationMode.tv;

  bool get _tvPanelOpen => _tvPanel != TvPlaybackPanelType.none;

  bool get _playbackModalRouteOpen =>
      _settingsSurfaceOpen ||
      _danmakuSettingsSurfaceOpen ||
      _performanceDiagnosticsSurfaceOpen ||
      _castingSurfaceOpen ||
      _dlnaPickerOpen ||
      _playbackRecoveryDialogVisible;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel;
    _danmakuSettingsSignal = Signal<MediaDanmakuOverlaySettings>(
      widget.danmakuSettingsListenable?.value ??
          const MediaDanmakuOverlaySettings(),
    );
    _performanceDiagnosticsController =
        MediaPlaybackPerformanceDiagnosticsController(
          onDanmakuEnabledOverride: (enabled) {
            _diagnosticsDanmakuEnabledOverride.value = enabled;
          },
        );
    _contentHost = MediaPlaybackContentHost(
      surfaceHost: MediaSurfaceHost(
        pushPlayback: (detail, entry) {
          widget.onPushPlayback?.call(detail, entry);
        },
      ),
      relatedScrollController: _relatedScrollController,
      commentsScrollController: _commentsScrollController,
      commentRepliesScrollController: _commentRepliesScrollController,
      commentComposerController: _commentComposerController,
      commentComposerFocusNode: _commentComposerFocusNode,
      onContentScroll: _handleMobileContentScroll,
      onCommentRepliesVisibilityChanged: _handleCommentRepliesVisibilityChanged,
      onSeekToTime: _seekToCommentTime,
    );
    _contentSurfaces = widget.binding.buildContentSurfaces(_contentHost);
    _commentsScrollController.addListener(_handleCommentsScrollPosition);
    _commentRepliesScrollController.addListener(
      _handleCommentRepliesScrollPosition,
    );
    // One-shot messages and playback-recovery notices are surfaced through an
    // effect that tracks the VM's pending-message signals.
    _messageEffect = effect(_handleViewModelMessage);
    _diagnosticsTargetEffect = effect(_trackDiagnosticsPlaybackTarget);
    _controllerEffect = effect(_trackPlaybackController);
    _fullscreenPresentationEffect = effect(_syncFullscreenPresentation);
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_handleTvHardwareKeyEvent);
    widget.danmakuSettingsListenable?.addListener(
      _handleDanmakuSettingsChanged,
    );
    unawaited(_enterPlaybackPresentation());
  }

  @override
  void didUpdateWidget(MediaPlaybackPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.presentationMode != widget.presentationMode) {
      _tvPlaybackInitialFocusRequested = false;
    }
    if (!identical(
      oldWidget.danmakuSettingsListenable,
      widget.danmakuSettingsListenable,
    )) {
      oldWidget.danmakuSettingsListenable?.removeListener(
        _handleDanmakuSettingsChanged,
      );
      widget.danmakuSettingsListenable?.addListener(
        _handleDanmakuSettingsChanged,
      );
      final nextSettings = widget.danmakuSettingsListenable?.value;
      if (nextSettings != null) {
        _danmakuSettingsSignal.value = nextSettings;
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_handleTvHardwareKeyEvent);
    widget.danmakuSettingsListenable?.removeListener(
      _handleDanmakuSettingsChanged,
    );
    _infoTabController?.removeListener(_handleInfoTabChanged);
    _infoTabController?.dispose();
    _commentsScrollController.removeListener(_handleCommentsScrollPosition);
    _commentsScrollController.dispose();
    _commentRepliesScrollController.removeListener(
      _handleCommentRepliesScrollPosition,
    );
    _commentRepliesScrollController.dispose();
    _relatedScrollController.dispose();
    _commentComposerController.dispose();
    _commentComposerFocusNode.dispose();
    _tvPlaybackFocusNode.dispose();
    for (final node in _tvPanelButtonFocusNodes.values) {
      node.dispose();
    }
    _messageEffect?.call();
    _diagnosticsTargetEffect?.call();
    _controllerEffect?.call();
    _fullscreenPresentationEffect?.call();
    unawaited(_performanceDiagnosticsController.dispose());
    _diagnosticsDanmakuEnabledOverride.dispose();
    _danmakuSettingsSignal.dispose();
    _detachPictureInPicture();
    _pictureInPicturePresentation.dispose();
    unawaited(_restoreAppPresentation());
    super.dispose();
  }

  void _mutate(VoidCallback mutation) => setState(mutation);

  MediaDanmakuOverlaySettings get _danmakuSettings {
    final settings = _danmakuSettingsSignal.value;
    final enabledOverride = _diagnosticsDanmakuEnabledOverride.value;
    return enabledOverride == null
        ? settings
        : settings.copyWith(enabled: enabledOverride);
  }

  bool get _danmakuEnabled => _danmakuSettings.enabled;

  void _handleDanmakuSettingsChanged() {
    final nextSettings = widget.danmakuSettingsListenable?.value;
    if (nextSettings != null) {
      _danmakuSettingsSignal.value = nextSettings;
    }
  }

  void _setDanmakuSettings(MediaDanmakuOverlaySettings value) {
    final callback = widget.onDanmakuSettingsChanged;
    if (callback != null) {
      callback(value);
      return;
    }
    _danmakuSettingsSignal.value = value;
  }

  void _toggleDanmaku() {
    _performanceDiagnosticsController.cancelGuidedCollection();
    _setDanmakuSettings(
      _danmakuSettingsSignal.value.copyWith(
        enabled: !_danmakuSettingsSignal.value.enabled,
      ),
    );
  }

  void _trackDiagnosticsPlaybackTarget() {
    final targetIdentity =
        '${_viewModel.detail.mediaId}:${_viewModel.selectedEntry.entryId}';
    final previous = _diagnosticsPlaybackTargetIdentity;
    _diagnosticsPlaybackTargetIdentity = targetIdentity;
    if (previous != null && previous != targetIdentity) {
      unawaited(_performanceDiagnosticsController.interrupt());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(_viewModel.saveBackgroundProgress());
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      unawaited(_performanceDiagnosticsController.interrupt());
    }
  }

  void _trackPlaybackController() {
    final future = _viewModel.controllerFuture;
    _detachPictureInPicture();
    untracked(() => unawaited(_performanceDiagnosticsController.interrupt()));
    unawaited(
      future.then<void>((controller) {
        if (!mounted ||
            !identical(future, _viewModel.controllerFuture) ||
            !identical(controller, _viewModel.controller)) {
          return;
        }
        _performanceDiagnosticsController.attach(controller);
        _pictureInPictureController = controller;
        _pictureInPictureEvents = controller.pictureInPictureEvents.listen((
          event,
        ) {
          if (mounted && identical(_pictureInPictureController, controller)) {
            _handlePictureInPictureEvent(event);
          }
        });
        unawaited(_syncPictureInPictureConfiguration());
        _maybePollPictureInPictureAvailability(controller.snapshot);
      }, onError: (Object _) {}),
    );
  }

  void _detachPictureInPicture() {
    _pictureInPictureEvents?.cancel();
    _pictureInPictureEvents = null;
    _pictureInPictureController = null;
    _pictureInPicturePresentation.value = false;
    _pictureInPictureSupported = false;
    _pictureInPictureAvailabilityPolled = false;
    _pictureInPictureRetry?.cancel();
    _pictureInPictureRetry = null;
  }

  /// TV 没有系统 PiP；听视频模式视频面不活跃，自动小窗只会得到黑窗，
  /// 因此仅手机/平板的视频模式启用（autoEnter = 播放中按 Home 自动小窗）。
  Future<void> _syncPictureInPictureConfiguration() async {
    final controller = _pictureInPictureController;
    if (controller == null) {
      return;
    }
    final enabled =
        !_isTvMode && _displayMode == _MediaPlaybackDisplayMode.video;
    try {
      await controller.setPictureInPictureConfiguration(
        VesperPictureInPictureConfiguration(
          enabled: enabled,
          autoEnter: enabled,
        ),
      );
    } catch (_) {
      // The SDK already reports the platform error. PiP is optional.
    }
  }

  /// 顶栏小窗按钮的可见性。可用性依赖渲染面就绪，attached 时通常还未
  /// 起播，因此首次进入 playing 后查询。仅在查询抛错时补试一次。
  void _maybePollPictureInPictureAvailability(VesperPlayerSnapshot snapshot) {
    if (_pictureInPictureSupported ||
        _pictureInPictureAvailabilityPolled ||
        snapshot.playbackState != VesperPlaybackState.playing) {
      return;
    }
    final controller = _pictureInPictureController;
    if (controller == null) {
      return;
    }
    _pictureInPictureAvailabilityPolled = true;
    unawaited(_pollPictureInPictureAvailability(controller));
  }

  Future<void> _pollPictureInPictureAvailability(
    VesperPlayerController controller, {
    bool retry = true,
  }) async {
    bool isCurrent() =>
        mounted && identical(_pictureInPictureController, controller);
    final VesperPictureInPictureAvailability availability;
    try {
      availability = await controller.isPictureInPictureAvailable();
    } catch (error) {
      if (!isCurrent()) return;
      debugPrint('[PiP] availability query failed: ${error.runtimeType}');
      // Keep the per-controller guard set: stage rebuilds must not start polls.
      if (retry) {
        _pictureInPictureRetry = Timer(const Duration(milliseconds: 500), () {
          if (!isCurrent()) return;
          unawaited(
            _pollPictureInPictureAvailability(controller, retry: false),
          );
        });
      }
      return;
    }
    if (isCurrent() && availability.isAvailable) {
      _mutate(() => _pictureInPictureSupported = true);
    }
  }

  Future<void> _requestPictureInPicture() async {
    try {
      await _pictureInPictureController?.requestPictureInPicture();
    } catch (_) {
      // 系统拒绝或画面不可用时保持现状；错误详情由 SDK 事件流上报。
    }
  }

  void _handlePictureInPictureEvent(VesperPlayerPictureInPictureEvent event) {
    _pictureInPicturePresentation.value =
        event.isActive || event.state == VesperPictureInPictureStatus.entering;
    // Android 8–11 没有系统 autoEnter：宿主转发 onUserLeaveHint 后 SDK 只发
    // entering 事件，这里补一次进入请求；Android 12+ 系统已自动进入，重复
    // 请求被系统忽略。
    if (event.state == VesperPictureInPictureStatus.entering &&
        event.diagnostics['reason'] == 'userLeaveHint') {
      unawaited(_requestPictureInPicture());
    }
  }

  @override
  Widget build(BuildContext context) {
    final visualTheme = AppVisualTheme.of(context);
    return Scaffold(
      backgroundColor: visualTheme.background,
      body: SignalBuilder(
        builder: (context) {
          // VM state is read deep inside nested element builders where the
          // signals runtime cannot track reads, so the outer builder only
          // subscribes to what it directly needs (controller future and
          // fullscreen). Each layout section wraps its own reads in a leaf
          // SignalBuilder for fine-grained rebuilds.
          final isFullscreen = _viewModel.isFullscreen;
          return FutureBuilder<VesperPlayerController>(
            future: _viewModel.controllerFuture,
            builder: (context, asyncSnapshot) {
              if (asyncSnapshot.hasError) {
                return MediaPlaybackErrorState(
                  error: asyncSnapshot.error!,
                  errorFormatter: _viewModel.adapter.formatError,
                  onRetry: _reloadCurrentPage,
                );
              }
              if (asyncSnapshot.connectionState != ConnectionState.done ||
                  !asyncSnapshot.hasData) {
                return const MediaPlaybackLoadingState();
              }

              final controller = asyncSnapshot.data!;
              final overlayStyle = _isTvMode || isFullscreen
                  ? (widget.presentation.darkSurfaceStyle ??
                        const SystemUiOverlayStyle())
                  : (widget.presentation.playbackStyleForBrightness?.call(
                          Theme.of(context).brightness,
                        ) ??
                        const SystemUiOverlayStyle());
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlayStyle,
                child: ValueListenableBuilder<VesperPlayerSnapshot>(
                  valueListenable: controller.snapshotListenable,
                  builder: (context, snapshot, _) {
                    return AnimatedSwitcher(
                      duration: AppVisualTokens.motionDuration(
                        context,
                        const Duration(milliseconds: 240),
                      ),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child:
                          _displayMode == _MediaPlaybackDisplayMode.listen &&
                              !isFullscreen
                          ? PopScope(
                              key: const ValueKey<String>(
                                'listen-mode-container',
                              ),
                              canPop: false,
                              onPopInvokedWithResult: (didPop, _) {
                                if (!didPop) {
                                  unawaited(
                                    _returnToVideoMode(popOnFailure: true),
                                  );
                                }
                              },
                              child: SignalBuilder(
                                builder: (context) => MediaListenModeView(
                                  controller: controller,
                                  snapshot: snapshot,
                                  detail: _viewModel.detail,
                                  selectedEntry: _viewModel.selectedEntry,
                                  isTv: _isTvMode,
                                  onReturnToVideo: _returnToVideoMode,
                                  onSelectEntry: _switchEntry,
                                  onSeek: (ratio) {
                                    unawaited(_viewModel.seekToRatio(ratio));
                                  },
                                  onOpenSubtitleSettings: _isTvMode
                                      ? null
                                      : () => unawaited(
                                          _showSettingsSurface(
                                            controller,
                                            isPortrait: true,
                                            initialSection:
                                                MediaPlaybackTuningSection
                                                    .subtitles,
                                          ),
                                        ),
                                ),
                              ),
                            )
                          : KeyedSubtree(
                              key: const ValueKey<String>(
                                'video-mode-container',
                              ),
                              child: _buildPlaybackLayout(
                                context,
                                controller,
                                snapshot,
                                isFullscreen: isFullscreen,
                              ),
                            ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

final class _TvPlaybackToggleBarIntent extends Intent {
  const _TvPlaybackToggleBarIntent();
}

final class _TvPlaybackMenuIntent extends Intent {
  const _TvPlaybackMenuIntent();
}

final class _TvPlayPauseIntent extends Intent {
  const _TvPlayPauseIntent();
}

final class _TvPlaybackLeftIntent extends Intent {
  const _TvPlaybackLeftIntent();
}

final class _TvPlaybackRightIntent extends Intent {
  const _TvPlaybackRightIntent();
}

final class _TvPlaybackUpIntent extends Intent {
  const _TvPlaybackUpIntent();
}

final class _TvPlaybackDownIntent extends Intent {
  const _TvPlaybackDownIntent();
}

enum _ProjectionTarget { dlna }
