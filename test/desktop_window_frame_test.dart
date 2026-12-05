import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_media/app/desktop_window_frame.dart';
import 'package:vesper_media/media/playback/desktop_playback_chrome.dart';
import 'package:vesper_media/bili/common/services/bili_ui_mode_resolver.dart';
import 'package:window_manager/window_manager.dart';

void main() {
  testWidgets(
    'desktop title bar keeps the active route and keyboard focus',
    (tester) async {
      final platform = defaultTargetPlatform;
      final commands = <MethodCall>[];
      const channel = MethodChannel('window_manager');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        commands.add(call);
        return call.method == 'isMaximized' ? false : true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await configureDesktopWindow();
      if (platform == TargetPlatform.macOS) {
        expect(commands.last.method, 'ensureInitialized');
      } else if (platform == TargetPlatform.windows) {
        expect(commands.last.method, 'setAsFrameless');
      } else {
        expect(commands.last.method, 'setTitleBarStyle');
        expect(commands.last.arguments['titleBarStyle'], 'hidden');
      }
      expect(
        await BiliUiModeResolver().resolveEffectiveUiMode(
          knownForceTvMode: false,
        ),
        BiliUiMode.tv,
      );
      final nav = GlobalKey<NavigatorState>();
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          builder: (_, child) =>
              DesktopWindowFrame(title: 'Vesper', child: child!),
          home: const SizedBox.expand(),
        ),
      );
      nav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Focus(
            focusNode: focus,
            autofocus: true,
            child: const Text('播放器'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(focus.hasPrimaryFocus, true);
      expect(find.byKey(const ValueKey('desktop-title-drag')), findsOneWidget);
      expect(
        find.bySemanticsLabel('关闭窗口'),
        platform == TargetPlatform.macOS ? findsNothing : findsOneWidget,
      );
      for (final listener in windowManager.listeners) {
        listener.onWindowMaximize();
      }
      await tester.pumpAndSettle();
      expect(find.text('播放器'), findsOneWidget);
      expect(focus.hasPrimaryFocus, true);
      for (final listener in windowManager.listeners) {
        listener.onWindowUnmaximize();
      }
      await tester.pumpAndSettle();
      expect(nav.currentState!.canPop(), true);
      expect(focus.hasPrimaryFocus, true);
      if (platform != TargetPlatform.macOS) {
        for (final pair in [
          ('最小化', 'minimize'),
          ('最大化', 'maximize'),
          ('关闭窗口', 'close'),
        ]) {
          await tester.tap(find.bySemanticsLabel(pair.$1));
          await tester.pumpAndSettle();
          expect(commands.last.method, pair.$2);
        }
      }
    },
    variant: TargetPlatformVariant(const {
      TargetPlatform.linux,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );
  testWidgets(
    'windowed playback overlays the video and restores browsing insets',
    (tester) async {
      const channel = MethodChannel('vesper.tv/window_chrome');
      final nativeCaptions = <bool>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        nativeCaptions.add(call.arguments as bool);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final nav = GlobalKey<NavigatorState>();
      final video = GlobalKey();
      final home = GlobalKey();
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          builder: (_, child) =>
              DesktopWindowFrame(title: 'Vesper', child: child!),
          home: SizedBox.expand(key: home),
        ),
      );
      expect(tester.getTopLeft(find.byKey(home)).dy, 34);
      var visible = false;
      var panel = false;
      var playing = true;
      late StateSetter update;
      nav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => StatefulBuilder(
            builder: (_, setState) {
              update = setState;
              return DesktopPlaybackChrome(
                playing: playing,
                controlsVisible: visible,
                panelOpen: panel,
                canHideControls: () => true,
                showControls: () => setState(() => visible = true),
                hideControls: () => setState(() => visible = false),
                child: Focus(
                  focusNode: focus,
                  autofocus: true,
                  child: SizedBox.expand(key: video),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final original = video.currentContext;
      final size = tester.getSize(find.byKey(video));
      expect(tester.getTopLeft(find.byKey(video)).dy, 0);
      expect(focus.hasPrimaryFocus, true);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(250, 200));
      await mouse.moveTo(const Offset(240, 170));
      await tester.pumpAndSettle();
      expect(visible, true);
      expect(tester.getSize(find.byKey(video)), size);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(visible, false);
      expect(video.currentContext, same(original));
      expect(focus.hasPrimaryFocus, true);
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        expect(nativeCaptions, containsAllInOrder([false, true, false]));
      }
      await mouse.moveTo(const Offset(260, 170));
      await tester.pumpAndSettle();
      update(() => panel = true);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      expect(visible, true);
      update(() {
        panel = false;
        playing = false;
      });
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      expect(visible, true);
      await mouse.removePointer();
      nav.currentState!.pop();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(home)).dy, 34);
    },
    variant: TargetPlatformVariant(const {
      TargetPlatform.linux,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );
}
