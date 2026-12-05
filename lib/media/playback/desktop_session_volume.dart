import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

/// Session gain belongs to this video; it must never change system volume.
class DesktopSessionVolume extends StatefulWidget {
  const DesktopSessionVolume({
    super.key,
    required this.volume,
    required this.muted,
    required this.onMute,
    required this.onVolume,
    this.compact = false,
  });

  final double volume;
  final bool muted;
  final bool compact;
  final Future<void> Function(bool) onMute;
  final Future<void> Function(double) onVolume;

  @override
  State<DesktopSessionVolume> createState() => _DesktopSessionVolumeState();
}

class _DesktopSessionVolumeState extends State<DesktopSessionVolume> {
  final _draft = signal<double?>(null);
  int _edit = 0;

  Future<void> _commit(double volume) async {
    final edit = ++_edit;
    _draft.value = volume;
    try {
      await widget.onVolume(volume);
    } finally {
      if (mounted && _edit == edit) _draft.value = null;
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        key: const ValueKey('desktop-session-mute'),
        tooltip: widget.muted ? '取消静音' : '静音',
        icon: Icon(
          widget.muted ? Icons.volume_off_outlined : Icons.volume_up_outlined,
        ),
        color: Colors.white,
        iconSize: 20,
        onPressed: () => widget.onMute(!widget.muted),
      ),
      if (!widget.compact)
        SizedBox(
          width: 88,
          child: Semantics(
            label: '播放器音量',
            child: SignalBuilder(
              builder: (_) => Slider(
                key: const ValueKey('desktop-session-volume'),
                value: (_draft.value ?? widget.volume).clamp(0.0, 1.0),
                activeColor: Colors.white,
                inactiveColor: Colors.white38,
                semanticFormatterCallback: (v) => '${(100 * v).round()}%',
                onChanged: (v) {
                  _edit++;
                  _draft.value = v;
                },
                onChangeEnd: _commit,
              ),
            ),
          ),
        ),
    ],
  );
}
