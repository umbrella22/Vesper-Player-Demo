import 'package:flutter/widgets.dart';

/// A window host can overlay its caption while the active video route fills the window.
abstract class DesktopPlaybackWindowState<T extends StatefulWidget>
    extends State<T> {
  void attachPlayback(State<DesktopPlaybackChrome> route);
  void detachPlayback(State<DesktopPlaybackChrome> route);
  void setTransportHovered(bool hovered);
  void keyboardActivity();
}

/// Connects the active TV video route to the surrounding desktop window.
class DesktopPlaybackChrome extends StatefulWidget {
  const DesktopPlaybackChrome({
    super.key,
    required this.child,
    required this.playing,
    required this.controlsVisible,
    required this.panelOpen,
    required this.canHideControls,
    required this.showControls,
    required this.hideControls,
  });
  final Widget child;
  final bool playing, controlsVisible, panelOpen;
  final VoidCallback showControls, hideControls;
  final bool Function() canHideControls;

  static bool isAvailable(BuildContext context) =>
      context.findAncestorStateOfType<DesktopPlaybackWindowState>() != null;
  static void keyboardActivity(BuildContext context) => context
      .findAncestorStateOfType<DesktopPlaybackWindowState>()
      ?.keyboardActivity();
  static void transportHover(BuildContext context, bool hovered) => context
      .findAncestorStateOfType<DesktopPlaybackWindowState>()
      ?.setTransportHovered(hovered);
  @override
  State<DesktopPlaybackChrome> createState() => _DesktopPlaybackChromeState();
}

class _DesktopPlaybackChromeState extends State<DesktopPlaybackChrome> {
  DesktopPlaybackWindowState? _frame;
  bool _current = false;
  bool _scheduled = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _frame = context.findAncestorStateOfType<DesktopPlaybackWindowState>();
    _current = ModalRoute.isCurrentOf(context) ?? true;
    _sync();
  }

  @override
  void didUpdateWidget(DesktopPlaybackChrome oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (_scheduled || _frame == null) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      if (_current || widget.panelOpen) {
        _frame?.attachPlayback(this);
      } else {
        _frame?.detachPlayback(this);
      }
    });
  }

  @override
  void dispose() {
    final frame = _frame;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => frame?.detachPlayback(this),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
