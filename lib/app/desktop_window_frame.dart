import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../media/playback/desktop_playback_chrome.dart';
import 'desktop_platform.dart';

Future<void> configureDesktopWindow() async {
  if (!isDesktopApp) return;
  await windowManager.ensureInitialized();
  if (defaultTargetPlatform == TargetPlatform.windows) {
    await windowManager.setAsFrameless();
  } else if (defaultTargetPlatform == TargetPlatform.linux) {
    await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
  }
}

class DesktopWindowFrame extends StatefulWidget {
  const DesktopWindowFrame({
    super.key,
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  State<DesktopWindowFrame> createState() => _DesktopWindowFrameState();
}

class _DesktopWindowFrameState
    extends DesktopPlaybackWindowState<DesktopWindowFrame>
    with WindowListener {
  bool _maximized = false;
  bool _fullscreen = false;

  State<DesktopPlaybackChrome>? _playback;
  bool _controls = false;
  bool _playing = false;
  bool _panel = false;
  bool _overCaption = false;
  bool _overTransport = false;
  Timer? _idle;
  bool _nativeCaption = true;
  bool get _visible =>
      !_fullscreen && (_playback == null || _controls || _panel || !_playing);

  void _syncCaption() {
    if (defaultTargetPlatform != TargetPlatform.macOS ||
        _nativeCaption == _visible) {
      return;
    }
    _nativeCaption = _visible;
    unawaited(_setMacCaption(_nativeCaption));
  }

  @override
  void attachPlayback(State<DesktopPlaybackChrome> owner) {
    if (!mounted || !owner.mounted) return;
    final w = owner.widget;
    if (identical(owner, _playback) &&
        _controls == w.controlsVisible &&
        _playing == w.playing &&
        _panel == w.panelOpen) {
      return;
    }
    final paused = !w.playing && (!identical(owner, _playback) || _playing);
    setState(() {
      _playback = owner;
      _controls = w.controlsVisible;
      if (!_controls) _overTransport = false;
      _playing = w.playing;
      _panel = w.panelOpen;
    });
    if (paused && !_controls) w.showControls();
    _syncCaption();
    _armIdle();
  }

  @override
  void detachPlayback(State<DesktopPlaybackChrome> owner) {
    if (!mounted || !identical(owner, _playback)) return;
    _idle?.cancel();
    setState(() {
      _playback = null;
      _overCaption = false;
      _overTransport = false;
    });
    _syncCaption();
  }

  @override
  void keyboardActivity() => _armIdle();

  void _armIdle() {
    _idle?.cancel();
    if (MediaQuery.maybeOf(context)?.accessibleNavigation == true ||
        _playback == null ||
        !_playing ||
        !_controls ||
        _panel ||
        _overCaption ||
        _overTransport) {
      return;
    }
    _idle = Timer(const Duration(seconds: 3), () {
      final owner = _playback;
      if (owner != null && owner.mounted && owner.widget.canHideControls()) {
        owner.widget.hideControls();
      }
    });
  }

  void _pointerMoved() {
    final owner = _playback;
    if (owner == null || !owner.mounted) return;
    if (!_controls) owner.widget.showControls();
    _armIdle();
  }

  @override
  void setTransportHovered(bool value) {
    _overTransport = value;
    _armIdle();
  }

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    _idle?.cancel();
    if (!_nativeCaption) unawaited(_setMacCaption(true));
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);
  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);
  @override
  void onWindowEnterFullScreen() {
    setState(() => _fullscreen = true);
    _syncCaption();
  }

  @override
  void onWindowLeaveFullScreen() {
    setState(() => _fullscreen = false);
    _syncCaption();
  }

  Future<void> _toggleMaximize() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
  }

  @override
  Widget build(BuildContext context) {
    final apple = defaultTargetPlatform == TargetPlatform.macOS;
    final colors = Theme.of(context).colorScheme;
    final immersive = _playback != null;
    final caption = Material(
      color: immersive
          ? const Color(0xb319191b)
          : Theme.of(context).scaffoldBackgroundColor,
      child: SizedBox(
        height: 34,
        child: Row(
          children: [
            Expanded(
              child: DragToMoveArea(
                key: const ValueKey('desktop-title-drag'),
                child: Padding(
                  padding: EdgeInsets.only(left: apple ? 78 : 16, right: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: immersive
                            ? Colors.white70
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!apple) ...[
              _CaptionButton(
                label: '最小化',
                icon: Icons.remove,
                onPressed: windowManager.minimize,
              ),
              _CaptionButton(
                label: _maximized ? '还原' : '最大化',
                icon: _maximized ? Icons.filter_none : Icons.crop_square,
                onPressed: _toggleMaximize,
              ),
              _CaptionButton(
                label: '关闭窗口',
                icon: Icons.close,
                onPressed: windowManager.close,
              ),
            ],
          ],
        ),
      ),
    );
    final content = MouseRegion(
      cursor: immersive && _playing && !_controls && !_panel
          ? SystemMouseCursors.none
          : MouseCursor.defer,
      onHover: immersive ? (_) => _pointerMoved() : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            top: immersive || _fullscreen ? 0 : 34,
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              child: widget.child,
            ),
          ),
          if (!_fullscreen)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: IgnorePointer(
                ignoring: !_visible,
                child: ExcludeFocus(
                  excluding: !_visible,
                  child: ExcludeSemantics(
                    excluding: !_visible,
                    child: AnimatedOpacity(
                      opacity: _visible ? 1 : 0,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      child: MouseRegion(
                        onEnter: (_) {
                          _overCaption = true;
                          _armIdle();
                        },
                        onExit: (_) {
                          _overCaption = false;
                          _armIdle();
                        },
                        child: caption,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (apple) return content;
    return DragToResizeArea(
      resizeEdgeSize: 5,
      enableResizeEdges: _maximized || _fullscreen ? const [] : null,
      child: content,
    );
  }
}

class _CaptionButton extends StatelessWidget {
  const _CaptionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: SizedBox(
      width: 46,
      height: double.infinity,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
          shape: const RoundedRectangleBorder(),
        ),
      ),
    ),
  );
}

const _captionChannel = MethodChannel('vesper.tv/window_chrome');
Future<void> _setMacCaption(bool visible) =>
    _captionChannel.invokeMethod<void>('setCaptionVisible', visible);
