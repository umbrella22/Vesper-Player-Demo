import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_media/media/playback/desktop_session_volume.dart';

void main() {
  testWidgets('session slider previews a drag and only commits on release', (
    tester,
  ) async {
    final commits = <double>[];
    final release = Completer<void>();
    final mute = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: DesktopSessionVolume(
              volume: 0.2,
              muted: false,
              onMute: (v) async {
                mute.add(v);
              },
              onVolume: (v) async {
                commits.add(v);
                await release.future;
              },
            ),
          ),
        ),
      ),
    );
    final slider = find.byType(Slider);
    final center = tester.getCenter(slider);
    final drag = await tester.startGesture(center);
    await drag.moveTo(center + const Offset(9, 0));
    await tester.pump();
    final draft = tester.widget<Slider>(slider).value;
    expect(draft, greaterThan(0.2));
    expect(commits, isEmpty);
    await drag.up();
    await tester.pump();
    expect(commits.single, closeTo(draft, .01));
    expect(tester.widget<Slider>(slider).value, closeTo(draft, .01));
    release.complete();
    await tester.pump();
    await tester.tap(find.byTooltip('静音'));
    expect(mute, [true]);
  });

  testWidgets('compact windows keep a labelled mute control', (tester) async {
    final mute = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DesktopSessionVolume(
            volume: .42,
            muted: true,
            compact: true,
            onMute: (v) async {
              mute.add(v);
            },
            onVolume: (_) async {},
          ),
        ),
      ),
    );
    expect(find.byType(Slider), findsNothing);
    await tester.tap(find.byTooltip('取消静音'));
    expect(mute, [false]);
  });
}
