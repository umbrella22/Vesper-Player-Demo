part of 'media_playback_page.dart';

extension _MediaPlaybackPageTvLayout on _MediaPlaybackPageState {
  Widget _buildTvPlaybackLayout(
    BuildContext context,
    VesperPlayerController controller,
    VesperPlayerSnapshot snapshot,
  ) {
    final desktop = DesktopPlaybackChrome.isAvailable(context);
    final isPlaying = snapshot.playbackState == VesperPlaybackState.playing;
    _requestTvPlaybackFocusAfterFrame();

    final stage = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleTvBack();
        }
      },
      child: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.select, includeRepeats: false):
              _TvPlaybackToggleBarIntent(),
          SingleActivator(LogicalKeyboardKey.enter, includeRepeats: false):
              _TvPlaybackToggleBarIntent(),
          SingleActivator(
            LogicalKeyboardKey.contextMenu,
            includeRepeats: false,
          ): _TvPlaybackMenuIntent(),
          SingleActivator(
            LogicalKeyboardKey.mediaPlayPause,
            includeRepeats: false,
          ): _TvPlayPauseIntent(),
          SingleActivator(LogicalKeyboardKey.arrowLeft):
              _TvPlaybackLeftIntent(),
          SingleActivator(LogicalKeyboardKey.arrowRight):
              _TvPlaybackRightIntent(),
          SingleActivator(LogicalKeyboardKey.arrowUp): _TvPlaybackUpIntent(),
          SingleActivator(LogicalKeyboardKey.arrowDown):
              _TvPlaybackDownIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _TvPlaybackToggleBarIntent:
                CallbackAction<_TvPlaybackToggleBarIntent>(
                  onInvoke: (_) {
                    _handleTvSelect();
                    return null;
                  },
                ),
            _TvPlaybackMenuIntent: CallbackAction<_TvPlaybackMenuIntent>(
              onInvoke: (_) {
                _showTvControls();
                return null;
              },
            ),
            _TvPlayPauseIntent: CallbackAction<_TvPlayPauseIntent>(
              onInvoke: (_) {
                _toggleTvPlayback(controller, snapshot);
                return null;
              },
            ),
            _TvPlaybackLeftIntent: CallbackAction<_TvPlaybackLeftIntent>(
              onInvoke: (_) {
                _handleTvDirectionalIntent(TraversalDirection.left);
                return null;
              },
            ),
            _TvPlaybackRightIntent: CallbackAction<_TvPlaybackRightIntent>(
              onInvoke: (_) {
                _handleTvDirectionalIntent(TraversalDirection.right);
                return null;
              },
            ),
            _TvPlaybackUpIntent: CallbackAction<_TvPlaybackUpIntent>(
              onInvoke: (_) {
                _handleTvDirectionalIntent(TraversalDirection.up);
                return null;
              },
            ),
            _TvPlaybackDownIntent: CallbackAction<_TvPlaybackDownIntent>(
              onInvoke: (_) {
                _handleTvDirectionalIntent(TraversalDirection.down);
                return null;
              },
            ),
          },
          child: Focus(
            focusNode: _tvPlaybackFocusNode,
            autofocus: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _handleTvStageTap,
              child: ColoredBox(
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(
                      child: SignalBuilder(
                        builder: (context) => MediaVideoContent(
                          key: ObjectKey(controller),
                          active:
                              !_viewModel.isSourceTransitioning &&
                              !_viewModel.isAudioOnlyPlaybackActive,
                          overlayBuilder: _viewModel.adapter.danmaku == null
                              ? null
                              : (interaction, visible) => SignalBuilder(
                                  builder: (context) => MediaDanmakuLayer(
                                    provider: _viewModel.adapter.danmaku!,
                                    target: MediaPlaybackTarget(
                                      detail: _viewModel.detail,
                                      entry: _viewModel.selectedEntry,
                                    ),
                                    positionMs: snapshot.timeline.positionMs,
                                    playbackState: snapshot.playbackState,
                                    playbackRate: snapshot.playbackRate,
                                    settings: visible
                                        ? _danmakuSettings
                                        : _danmakuSettings.copyWith(
                                            enabled: false,
                                          ),
                                    onMetricsChanged:
                                        _performanceDiagnosticsController
                                            .overlayReportingActive
                                            .value
                                        ? _performanceDiagnosticsController
                                              .updateOverlayMetrics
                                        : null,
                                  ),
                                ),
                          builder: (onGeometryChanged, overlay, onContentTap) =>
                              Stack(
                                fit: StackFit.expand,
                                children: [
                                  VesperPlayerView(
                                    controller: controller,
                                    onGeometryChanged: onGeometryChanged,
                                  ),
                                  if (overlay != null)
                                    IgnorePointer(child: overlay),
                                ],
                              ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _handleTvStageTap,
                      ),
                    ),
                    if (_tvControlBarVisible || _tvPanelOpen)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: SignalBuilder(
                          builder: (context) {
                            final bar = _buildTvControlBar(
                              controller,
                              snapshot,
                              isPlaying,
                              desktop: desktop,
                            );
                            if (!desktop) return bar;
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 880,
                                  ),
                                  child: MouseRegion(
                                    onEnter: (_) =>
                                        DesktopPlaybackChrome.transportHover(
                                          context,
                                          true,
                                        ),
                                    onExit: (_) =>
                                        DesktopPlaybackChrome.transportHover(
                                          context,
                                          false,
                                        ),
                                    child: bar,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      top: desktop && _tvPanelOpen ? 34 : 0,
                      bottom: 0,
                      right: _tvPanelOpen ? 0 : -420,
                      width: 420,
                      child: IgnorePointer(
                        ignoring: !_tvPanelOpen,
                        child: _tvPanelOpen
                            ? SignalBuilder(
                                builder: (context) =>
                                    _buildTvPanel(controller, snapshot),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!desktop) return stage;
    return DesktopPlaybackChrome(
      playing: isPlaying,
      controlsVisible: _tvControlBarVisible,
      panelOpen: _tvPanelOpen || _playbackModalRouteOpen,
      canHideControls: () => !_tvPanelOpen && !_playbackModalRouteOpen,
      showControls: () => _showTvControls(pointer: true),
      hideControls: _hideTvControlsAndRestoreFocus,
      child: stage,
    );
  }

  void _handleTvStageTap() {
    _tvPlaybackFocusNode.requestFocus();
    if (_tvPanelOpen) {
      return;
    }
    if (_tvControlBarVisible) {
      _hideTvControlsAndRestoreFocus();
    } else {
      _showTvControls();
    }
  }

  void _handleTvSelect() {
    if (_tvPanelOpen) {
      return;
    }
    if (!_tvControlBarVisible) {
      return;
    }
    _hideTvControlsAndRestoreFocus();
  }

  void _showTvControls({bool pointer = false}) {
    if (_tvControlBarVisible) {
      return;
    }
    _mutate(() {
      _desktopPointerControls = pointer;
      _tvControlBarVisible = true;
    });
  }

  void _hideTvControlsAndRestoreFocus() {
    if (!_tvControlBarVisible) {
      _restoreTvPlaybackFocusAfterFrame();
      return;
    }
    _requestTvPlaybackFocus();
    _mutate(() {
      _tvControlBarVisible = false;
    });
    _restoreTvPlaybackFocusAfterFrame();
  }

  void _restoreTvPlaybackFocusAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestTvPlaybackFocus();
    });
  }

  void _requestTvPlaybackFocus() {
    if (mounted && _tvPlaybackFocusNode.canRequestFocus) {
      _tvPlaybackFocusNode.requestFocus();
    }
  }

  void _toggleTvPlayback(
    VesperPlayerController controller,
    VesperPlayerSnapshot snapshot,
  ) {
    if (snapshot.isBuffering) {
      return;
    }
    if (snapshot.playbackState == VesperPlaybackState.playing) {
      unawaited(controller.pause());
    } else {
      unawaited(controller.play());
    }
  }

  void _handleTvBack() {
    if (_tvBackDispatchPending) {
      return;
    }
    _tvBackDispatchPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tvBackDispatchPending = false;
    });
    if (_playbackModalRouteOpen) {
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) {
        unawaited(Navigator.of(context, rootNavigator: true).maybePop());
      }
      return;
    }
    if (_tvPanelOpen) {
      _closeTvPanelAndRestoreFocus();
      return;
    }
    if (_tvControlBarVisible) {
      _hideTvControlsAndRestoreFocus();
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    final fallbackHome = widget.tvFallbackHome;
    if (fallbackHome != null) {
      navigator.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => fallbackHome),
      );
    }
  }

  void _handleTvDirectionalIntent(TraversalDirection direction) {
    if (_tvPanelOpen) {
      _moveTvPanelFocus(direction);
      return;
    }
    if (_tvControlBarVisible || _tvPanelOpen) {
      if (!_moveTvFocus(direction) &&
          (direction == TraversalDirection.up ||
              direction == TraversalDirection.down)) {
        _showTvControls();
      }
      return;
    }
    if (direction == TraversalDirection.left) {
      return;
    }
    if (direction == TraversalDirection.right) {
      return;
    }
    _showTvControls();
  }

  bool _moveTvFocus(TraversalDirection direction) {
    final primaryFocus = FocusManager.instance.primaryFocus;
    final moved = primaryFocus == null
        ? false
        : moveTvFocusSpatially(primaryFocus, direction);
    if (moved) {
      revealFocusedTvControl(direction);
    }
    return moved;
  }

  bool _moveTvPanelFocus(TraversalDirection direction) {
    final primaryFocus = FocusManager.instance.primaryFocus;
    final moved = primaryFocus == null
        ? false
        : moveTvFocusSpatially(
            primaryFocus,
            direction,
            allowedAreas: {TvFocusArea.playbackPanel},
          );
    if (moved) {
      revealFocusedTvControl(direction);
    }
    return moved;
  }

  void _seekTvBy(VesperPlayerSnapshot snapshot, int deltaMs) {
    final durationMs = snapshot.timeline.durationMs ?? 0;
    if (!snapshot.timeline.isSeekable || durationMs <= 0) {
      return;
    }
    // The platform applies each relative step against its current position, even
    // when key repeats arrive before the next Dart timeline snapshot.
    unawaited(_viewModel.seekBy(deltaMs));
  }

  void _openTvPanel(TvPlaybackPanelType panel) {
    final willOpen = _tvPanel != panel;
    _mutate(() {
      _tvControlBarVisible = true;
      _tvPanel = willOpen ? panel : TvPlaybackPanelType.none;
      _lastOpenedTvPanel = willOpen ? panel : null;
    });
    if (!willOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tvPanelButtonFocusNodes[panel]?.requestFocus();
      });
    }
  }

  List<TvPanelOption> _tvSubtitlePanelOptions(VesperPlayerSnapshot snapshot) {
    final tracks = _subtitleTracks(snapshot);
    if (tracks.isEmpty ||
        !snapshot.capabilities.supportsSubtitleTrackSelection) {
      return const <TvPanelOption>[];
    }
    final selection = _subtitleSelection(snapshot);
    final selectedTrackId = selection.mode == VesperTrackSelectionMode.track
        ? selection.trackId
        : null;
    return <TvPanelOption>[
      TvPanelOption(
        label: '关闭',
        selected: selection.mode == VesperTrackSelectionMode.disabled,
        onTap: () {
          unawaited(_selectSubtitle(const VesperTrackSelection.disabled()));
        },
      ),
      TvPanelOption(
        label: '自动',
        selected: selection.mode == VesperTrackSelectionMode.auto,
        onTap: () {
          unawaited(_selectSubtitle(const VesperTrackSelection.auto()));
        },
      ),
      for (final track in tracks)
        TvPanelOption(
          label: _subtitleTrackLabel(track),
          selected: selectedTrackId == track.id,
          onTap: () {
            unawaited(_selectSubtitle(VesperTrackSelection.track(track.id)));
          },
        ),
    ];
  }

  String? _tvSubtitlePanelMessage(VesperPlayerSnapshot snapshot) {
    if (!snapshot.capabilities.supportsSubtitleTrackSelection) {
      return '当前播放内核不支持字幕切换。';
    }
    if (_subtitleTracks(snapshot).isNotEmpty) {
      return null;
    }
    final advertised =
        _resolvedPlayback?.subtitleTracks ?? const <ResolvedSubtitleTrack>[];
    final subtitleError =
        snapshot.subtitleState.catalogError?.message ??
        _resolvedPlayback?.subtitleError;
    if (subtitleError != null) {
      return subtitleError;
    }
    final isLoading =
        snapshot.subtitleState.catalogState ==
        VesperSubtitleCatalogState.loading;
    return advertised.isEmpty && !isLoading ? '当前视频没有可用字幕。' : '字幕正在准备，请稍后重试。';
  }

  Widget _buildTvPanel(
    VesperPlayerController controller,
    VesperPlayerSnapshot snapshot,
  ) {
    final qualityOptions = _viewModel.qualitySelectionOptions(snapshot);
    final currentOptionId = _viewModel.selectedQualityOptionId;
    final rates = _playbackRates(snapshot);
    final subtitleOptions = _tvSubtitlePanelOptions(snapshot);
    final subtitleMessage = _tvSubtitlePanelMessage(snapshot);
    final pages = _viewModel.detail.pages;
    final isPgc = _viewModel.detail.isEpisodic;
    final label = switch (_tvPanel) {
      TvPlaybackPanelType.quality => '清晰度',
      TvPlaybackPanelType.speed => '倍速',
      TvPlaybackPanelType.subtitles => '字幕',
      TvPlaybackPanelType.danmaku => '弹幕设置',
      TvPlaybackPanelType.pages => isPgc ? '选集' : '分P',
      TvPlaybackPanelType.none => '',
    };
    final subtitle = switch (_tvPanel) {
      TvPlaybackPanelType.quality => '确认后立即切换当前播放清晰度',
      TvPlaybackPanelType.speed => '确认后立即改变播放速度',
      TvPlaybackPanelType.subtitles => '字幕语言与显示方式',
      TvPlaybackPanelType.danmaku => '显示类型、区域与画面密度',
      TvPlaybackPanelType.pages =>
        isPgc ? '上下选择剧集，确认播放选中的一集' : '上下选择分 P，确认播放选中的分段',
      TvPlaybackPanelType.none => '',
    };
    final optionsList = switch (_tvPanel) {
      TvPlaybackPanelType.quality => <TvPanelOption>[
        TvPanelOption(
          label: '自动',
          selected: currentOptionId == null,
          onTap: () {
            unawaited(_selectQualityOption(null));
          },
        ),
        for (final option in qualityOptions)
          TvPanelOption(
            label: option.label,
            subtitle: _viewModel.qualitySelectionSupportingText(option),
            selected: currentOptionId == option.id,
            enabled: option.canSelect,
            onTap: () {
              unawaited(_selectQualityOption(option.id));
            },
          ),
      ],
      TvPlaybackPanelType.speed =>
        rates
            .map(
              (rate) => TvPanelOption(
                label: '${rate}x',
                selected: (snapshot.playbackRate - rate).abs() < 0.01,
                onTap: () {
                  unawaited(_setPlaybackRate(rate));
                },
              ),
            )
            .toList(),
      TvPlaybackPanelType.subtitles => subtitleOptions,
      TvPlaybackPanelType.danmaku => _tvDanmakuPanelOptions(),
      TvPlaybackPanelType.pages =>
        pages
            .map(
              (page) => TvPanelOption(
                label: isPgc ? '第 ${page.pageNumber} 集' : 'P${page.pageNumber}',
                subtitle: page.title,
                selected: _selectedEntry.entryId == page.entryId,
                onTap: () {
                  unawaited(_switchEntry(page));
                },
              ),
            )
            .toList(),
      TvPlaybackPanelType.none => const <TvPanelOption>[],
    };

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0x00101012), Color(0xF2101012)],
        ),
      ),
      child: Align(
        alignment: Alignment.centerRight,
        child: ClipRRect(
          borderRadius: const BorderRadius.horizontal(
            left: Radius.circular(22),
          ),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              width: 390,
              height: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              decoration: const BoxDecoration(
                color: Color(0xD91C1C1E),
                border: Border(
                  left: BorderSide(color: Color(0x22FFFFFF), width: 0.5),
                ),
              ),
              child: SafeArea(
                left: false,
                child: TvPanelDrawer(
                  key: ValueKey<TvPlaybackPanelType>(_tvPanel),
                  panelKey: _tvPanel == TvPlaybackPanelType.quality
                      ? '${_tvPanel.name}:${snapshot.trackCatalog.catalogRevision}'
                      : _tvPanel.name,
                  label: label,
                  subtitle: subtitle,
                  options: optionsList,
                  emptyMessage: _tvPanel == TvPlaybackPanelType.subtitles
                      ? subtitleMessage
                      : null,
                  onClose: _closeTvPanelAndRestoreFocus,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<TvPanelOption> _tvDanmakuPanelOptions() {
    final settings = _danmakuSettings;
    return <TvPanelOption>[
      TvPanelOption(
        label: '显示弹幕',
        selected: settings.enabled,
        onTap: _toggleDanmaku,
      ),
      TvPanelOption(
        label: '滚动弹幕',
        selected: settings.showScroll,
        onTap: () => _setDanmakuSettings(
          settings.copyWith(showScroll: !settings.showScroll),
        ),
      ),
      TvPanelOption(
        label: '顶部弹幕',
        selected: settings.showTop,
        onTap: () =>
            _setDanmakuSettings(settings.copyWith(showTop: !settings.showTop)),
      ),
      TvPanelOption(
        label: '底部弹幕',
        selected: settings.showBottom,
        onTap: () => _setDanmakuSettings(
          settings.copyWith(showBottom: !settings.showBottom),
        ),
      ),
      TvPanelOption(
        label: '字幕弹幕',
        selected: settings.showCaption,
        onTap: () => _setDanmakuSettings(
          settings.copyWith(showCaption: !settings.showCaption),
        ),
      ),
      TvPanelOption(
        label: '高级弹幕',
        selected: settings.showAdvanced,
        onTap: () => _setDanmakuSettings(
          settings.copyWith(showAdvanced: !settings.showAdvanced),
        ),
      ),
      TvPanelOption(
        label: '彩色弹幕',
        selected: settings.showColor,
        onTap: () => _setDanmakuSettings(
          settings.copyWith(showColor: !settings.showColor),
        ),
      ),
      for (final option in const <(double, String)>[
        (0.5, '区域 1/2'),
        (0.75, '区域 3/4'),
        (1.0, '区域 全屏'),
      ])
        TvPanelOption(
          label: option.$2,
          selected: settings.displayArea == option.$1,
          onTap: () =>
              _setDanmakuSettings(settings.copyWith(displayArea: option.$1)),
        ),
      for (final option in const <(double, String)>[
        (0.5, '透明度 50%'),
        (0.8, '透明度 80%'),
        (1.0, '透明度 100%'),
      ])
        TvPanelOption(
          label: option.$2,
          selected: (settings.opacity - option.$1).abs() < 0.01,
          onTap: () =>
              _setDanmakuSettings(settings.copyWith(opacity: option.$1)),
        ),
      for (final option in const <(double, String)>[
        (0.7, '字号 小'),
        (1.0, '字号 标准'),
        (1.3, '字号 大'),
      ])
        TvPanelOption(
          label: option.$2,
          selected: (settings.fontScale - option.$1).abs() < 0.01,
          onTap: () =>
              _setDanmakuSettings(settings.copyWith(fontScale: option.$1)),
        ),
      for (final option in const <(double, String)>[
        (0.4, '密度 低'),
        (0.7, '密度 标准'),
        (1.0, '密度 高'),
      ])
        TvPanelOption(
          label: option.$2,
          selected: (settings.density - option.$1).abs() < 0.01,
          onTap: () =>
              _setDanmakuSettings(settings.copyWith(density: option.$1)),
        ),
    ];
  }

  void _closeTvPanelAndRestoreFocus() {
    final panel = _lastOpenedTvPanel;
    _mutate(() {
      _tvPanel = TvPlaybackPanelType.none;
      _lastOpenedTvPanel = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final panelButton = panel == null
          ? null
          : _tvPanelButtonFocusNodes[panel];
      if (_tvControlBarVisible &&
          panelButton?.canRequestFocus == true &&
          panelButton?.context != null) {
        panelButton!.requestFocus();
        return;
      }
      _tvPlaybackFocusNode.requestFocus();
    });
  }

  Widget _buildTvControlBar(
    VesperPlayerController controller,
    VesperPlayerSnapshot snapshot,
    bool isPlaying, {
    required bool desktop,
  }) {
    final positionMs = snapshot.timeline.positionMs;
    final durationMs = snapshot.timeline.durationMs ?? 0;
    final ratio = snapshot.timeline.displayedRatio ?? 0.0;

    return ClipRRect(
      borderRadius: desktop
          ? BorderRadius.circular(20)
          : const BorderRadius.vertical(top: Radius.circular(20)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: desktop
                  ? const [Color(0xCC29292D), Color(0xE0141417)]
                  : const [Color(0x44000000), Color(0xEE000000)],
            ),
            border: const Border(
              top: BorderSide(color: Color(0x18FFFFFF), width: 0.5),
            ),
          ),
          padding: desktop
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
              : const EdgeInsets.fromLTRB(40, 20, 40, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: desktop ? 40 : 28,
                child: Row(
                  children: [
                    SizedBox(
                      width: 60,
                      child: Text(
                        _formatMilliseconds(positionMs),
                        style: const TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: const SliderThemeData(
                          trackHeight: 4,
                          thumbShape: RoundSliderThumbShape(
                            enabledThumbRadius: 7,
                          ),
                          overlayShape: RoundSliderOverlayShape(
                            overlayRadius: 14,
                          ),
                          activeTrackColor: Color(0xCCFFFFFF),
                          inactiveTrackColor: Color(0x33FFFFFF),
                          thumbColor: Color(0xFFFFFFFF),
                          overlayColor: Color(0x22FFFFFF),
                        ),
                        child: _TvSeekSlider(
                          value: ratio.clamp(0.0, 1.0),
                          onChanged:
                              snapshot.timeline.isSeekable && durationMs > 0
                              ? (value) =>
                                    unawaited(_viewModel.seekToRatio(value))
                              : null,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 60,
                      child: Text(
                        _formatMilliseconds(durationMs),
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: Color(0x99FFFFFF),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (desktop && snapshot.capabilities.supportsSessionVolume)
                      DesktopSessionVolume(
                        key: ValueKey(controller.playerId),
                        volume: snapshot.volume,
                        muted: snapshot.muted,
                        compact: MediaQuery.sizeOf(context).width < 540,
                        onMute: (muted) => _setDesktopSessionAudio(
                          () => controller.setMuted(muted),
                        ),
                        onVolume: (volume) => _setDesktopSessionAudio(
                          () => controller.setVolume(volume),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                child: Row(
                  children: [
                    TvBarButton(
                      label: isPlaying ? '暂停' : '播放',
                      icon: isPlaying ? AppIcons.pauseFill : AppIcons.playFill,
                      autofocus: !_tvPanelOpen && !_desktopPointerControls,
                      onTap: () {
                        if (isPlaying) {
                          controller.pause();
                        } else {
                          controller.play();
                        }
                      },
                    ),
                    const SizedBox(width: 14),
                    TvBarButton(
                      label: '听视频',
                      icon: AppIcons.headphoneLine,
                      onTap: _enterListenMode,
                    ),
                    const SizedBox(width: 14),
                    TvBarButton(
                      label: '快退 10s',
                      icon: AppIcons.replay10Line,
                      onTap: () => _seekTvBy(snapshot, -10000),
                    ),
                    const SizedBox(width: 14),
                    TvBarButton(
                      label: '快进 10s',
                      icon: AppIcons.forward10Line,
                      onTap: () => _seekTvBy(snapshot, 10000),
                    ),
                    const SizedBox(width: 14),
                    TvBarButton(
                      label: '清晰度',
                      icon: AppIcons.hdLine,
                      focusNode: _tvPanelButtonNode(
                        TvPlaybackPanelType.quality,
                      ),
                      onTap: () => _openTvPanel(TvPlaybackPanelType.quality),
                    ),
                    const SizedBox(width: 14),
                    TvBarButton(
                      label: '倍速',
                      icon: AppIcons.speedLine,
                      focusNode: _tvPanelButtonNode(TvPlaybackPanelType.speed),
                      onTap: () => _openTvPanel(TvPlaybackPanelType.speed),
                    ),
                    const SizedBox(width: 14),
                    TvBarButton(
                      label: '字幕',
                      icon: AppIcons.closedCaptioningLine,
                      focusNode: _tvPanelButtonNode(
                        TvPlaybackPanelType.subtitles,
                      ),
                      onTap: () => _openTvPanel(TvPlaybackPanelType.subtitles),
                    ),
                    if (_viewModel.detail.pages.length > 1) ...[
                      const SizedBox(width: 14),
                      TvBarButton(
                        label: '分P',
                        icon: AppIcons.playListLine,
                        focusNode: _tvPanelButtonNode(
                          TvPlaybackPanelType.pages,
                        ),
                        onTap: () => _openTvPanel(TvPlaybackPanelType.pages),
                      ),
                    ],
                    if (_viewModel.adapter.danmaku != null) ...[
                      const SizedBox(width: 14),
                      TvBarButton(
                        key: const ValueKey<String>('toggle-danmaku'),
                        label: _danmakuEnabled ? '弹幕已开' : '弹幕已关',
                        icon: _danmakuEnabled
                            ? AppIcons.chat3Fill
                            : AppIcons.chat3Line,
                        onTap: _toggleDanmaku,
                      ),
                      const SizedBox(width: 14),
                      TvBarButton(
                        key: const ValueKey<String>('open-danmaku-settings'),
                        label: '弹幕设置',
                        icon: AppIcons.equalizer2Line,
                        focusNode: _tvPanelButtonNode(
                          TvPlaybackPanelType.danmaku,
                        ),
                        onTap: () => _openTvPanel(TvPlaybackPanelType.danmaku),
                      ),
                    ],
                    if (mediaPerformanceDiagnosticsAvailable) ...[
                      const SizedBox(width: 14),
                      TvBarButton(
                        key: const ValueKey<String>(
                          'open-performance-diagnostics',
                        ),
                        label: '性能诊断',
                        icon: AppIcons.heartPulseLine,
                        onTap: () =>
                            unawaited(_openPerformanceDiagnosticsSurface()),
                      ),
                    ],
                    for (final extra in widget.tvControlBarExtras) ...[
                      const SizedBox(width: 14),
                      extra,
                    ],
                  ],
                ),
              ),
              SizedBox(
                height: MediaQuery.paddingOf(context).bottom > 0 ? 8 : 0,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _setDesktopSessionAudio(Future<void> Function() apply) async {
    try {
      await apply();
    } catch (_) {
      if (mounted) _showMessage('未能调整播放器音量，请重试。');
    }
  }

  FocusNode _tvPanelButtonNode(TvPlaybackPanelType panel) {
    return _tvPanelButtonFocusNodes.putIfAbsent(
      panel,
      () => FocusNode(debugLabel: 'tv_${panel.name}_button'),
    );
  }

  String _formatMilliseconds(int ms) {
    final totalSeconds = (ms / 1000).round();
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

class _TvSeekSlider extends StatefulWidget {
  const _TvSeekSlider({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double>? onChanged;

  @override
  State<_TvSeekSlider> createState() => _TvSeekSliderState();
}

class _TvSeekSliderState extends State<_TvSeekSlider> {
  final _focusNode = FocusNode(debugLabel: 'tv_seek');

  @override
  void initState() {
    super.initState();
    setTvFocusArea(_focusNode, TvFocusArea.playbackSeek);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(navigationMode: NavigationMode.directional),
    child: Slider(
      focusNode: _focusNode,
      value: widget.value,
      onChanged: widget.onChanged,
    ),
  );
}
