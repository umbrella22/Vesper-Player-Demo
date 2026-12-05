import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_media/app/desktop_window_frame.dart';
import 'package:vesper_media/app/home_page.dart';
import 'package:vesper_media/app/services/app_settings_store.dart';
import 'package:vesper_media/app/services/bili_ui_mode_controller.dart';
import 'package:vesper_media/bili/common/services/bili_client.dart';
import 'package:vesper_media/bili/common/services/bili_history_store.dart';
import 'package:vesper_media/bili/common/services/bili_session_store.dart';
import 'package:vesper_media/bili/common/services/bili_ui_mode_resolver.dart';
import 'package:vesper_media/media/playback/media_playback_tv_widgets.dart';
import 'package:vesper_media/media/tv/media_tv_focusable.dart';
import 'package:vesper_player/vesper_player.dart';
import 'package:window_manager/window_manager.dart';

// Opt in with a public BV number. This real-network test never opens the user's
// Keychain and does not mark an SDK ready just because a player was created.
const _video = String.fromEnvironment('VESPER_SMOKE_BVID');

Future<void> _until(
  WidgetTester tester,
  String label,
  bool Function() ready,
) async {
  final watch = Stopwatch()..start();
  while (!ready() && watch.elapsed < const Duration(seconds: 45)) {
    await tester.pump(const Duration(milliseconds: 120));
  }
  expect(ready(), isTrue, reason: label);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'guest TV playback in an ordinary desktop window',
    (tester) async {
      final dir = await Directory.systemTemp.createTemp('vesper-tv-guest-');
      final settings = AppSettingsStore(
        baseDirectory: dir,
        legacyDirectory: dir,
      );
      final modes = BiliUiModeController(
        resolver: BiliUiModeResolver(appSettings: settings),
      );
      final client = BiliClient();
      await configureDesktopWindow();
      expect(await windowManager.isFullScreen(), isFalse);
      expect(await modes.refresh(), BiliUiMode.tv);
      final history = BiliHistoryStore(
        baseDirectory: dir,
        legacyDirectory: dir,
      );
      final session = BiliSessionStore(
        baseDirectory: dir,
        legacyDirectory: dir,
      );
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            builder: (_, child) =>
                DesktopWindowFrame(title: 'Vesper', child: child!),
            home: HomePage(
              uiModeController: modes,
              client: client,
              historyStore: history,
              sessionStore: session,
              appSettings: settings,
            ),
          ),
        );
        final search = find.byWidgetPredicate(
          (w) => w is TvGlassSelectable && w.debugLabel == 'nav_search',
        );
        await _until(tester, 'TV home', () => search.evaluate().isNotEmpty);
        expect(client.hasAuthenticatedSession, isFalse);
        await tester.tap(search);
        final field = find.byType(EditableText);
        await _until(tester, 'TV search', () => field.evaluate().isNotEmpty);
        final edit = tester.state<EditableTextState>(field.first);
        edit.updateEditingValue(const TextEditingValue(text: _video));
        edit.performAction(TextInputAction.search);
        final view = find.byType(VesperPlayerView);
        await _until(tester, 'video route', () => view.evaluate().isNotEmpty);
        final player = tester.widget<VesperPlayerView>(view).controller;
        expect(player.capabilities.supportsSessionVolume, isTrue);
        await player.setMuted(true);
        await _until(
          tester,
          'native first frame and advancing clock',
          () =>
              player.snapshot.playbackDiagnostics?.firstFrame != null &&
              player.snapshot.timeline.positionMs > 50,
        );
        final first = player.snapshot;
        // No account data, manifest paths, or signed URLs in receipts.
        debugPrint(
          'TV_SMOKE frame=${first.playbackDiagnostics!.firstFrame!.kind.name} positionMs=${first.timeline.positionMs} tracks=${first.trackCatalog.tracks.length} picture=${first.videoPresentation?.displayWidth}x${first.videoPresentation?.displayHeight}',
        );

        final bars = find.byType(TvBarButton);
        final mouse = TestGesture(
          dispatcher: tester.sendEventToBinding,
          kind: PointerDeviceKind.mouse,
          device: 0,
          pointer: 33,
        );
        addTearDown(mouse.removePointer);
        final picturePoint = tester.getTopLeft(view) + const Offset(170, 100);
        await mouse.addPointer(location: picturePoint);
        await mouse.moveTo(picturePoint + const Offset(10, 0));
        await _until(
          tester,
          'idle hides controls',
          () => bars.evaluate().isEmpty,
        );
        await mouse.moveTo(picturePoint + const Offset(20, 0));
        await _until(
          tester,
          'pointer restores controls',
          () => bars.evaluate().isNotEmpty,
        );

        Finder transport(String label) =>
            find.byWidgetPredicate((w) => w is TvBarButton && w.label == label);
        await tester.tap(transport('暂停'));
        await _until(
          tester,
          'pause',
          () => player.snapshot.playbackState == VesperPlaybackState.paused,
        );
        final mute = find.byKey(const ValueKey('desktop-session-mute'));
        await _until(
          tester,
          'mute button visible',
          () => mute.evaluate().length == 1,
        );
        // Exercise the button, but keep playback silent and never change system volume.
        await tester.tap(mute);
        await _until(
          tester,
          'unmuted while paused',
          () => !player.snapshot.muted,
        );
        await tester.tap(mute);
        await _until(tester, 'muted again', () => player.snapshot.muted);
        final gain = find.byKey(const ValueKey('desktop-session-volume'));
        await tester.tapAt(tester.getCenter(gain));
        await _until(
          tester,
          'one-session gain',
          () => (player.snapshot.volume - .5).abs() < .15,
        );
        final pausedAt = player.snapshot.timeline.positionMs;
        await tester.tap(transport('播放'));
        await _until(
          tester,
          'resume advances',
          () => player.snapshot.timeline.positionMs > pausedAt + 200,
        );
        expect(
          tester.widget<VesperPlayerView>(view).controller.playerId,
          player.playerId,
        );
        await mouse.moveTo(picturePoint + const Offset(30, 0));
        await _until(tester, 'idle before back', () => bars.evaluate().isEmpty);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _until(
          tester,
          'return to TV home',
          () => search.evaluate().isNotEmpty && view.evaluate().isEmpty,
        );
        expect(await windowManager.isFullScreen(), isFalse);
        debugPrint(
          'TV_SMOKE passed pause/resume volume/mute back fullscreen=false',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        modes.dispose();
        await dir.delete(recursive: true);
      }
    },
    skip:
        _video.isEmpty ||
        !(Platform.isMacOS || Platform.isLinux || Platform.isWindows),
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
