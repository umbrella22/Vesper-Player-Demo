import 'dart:io';

import 'package:vesper_media/app/design/app_glass_controls.dart';
import 'package:vesper_media/app/design/app_visual_previews.dart';
import 'package:vesper_media/media/design/app_visual_theme.dart';
import 'package:vesper_media/app/services/app_settings_store.dart';
import 'package:vesper_media/media/player/media_glass_sheet.dart';
import 'package:vesper_media/bili/tv_mode/widgets/tv_glass_dialog.dart';
import 'package:vesper_media/bili/tv_mode/widgets/tv_directional_focus_scope.dart';
import 'package:vesper_media/media/tv/media_tv_focusable.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_media/media/design/app_icons.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('visual theme uses blue primary and a single source pink token', () {
    final theme = AppVisualTokens.lightTheme();

    expect(theme.colorScheme.primary, AppVisualTokens.primaryActionBlue);
    expect(theme.colorScheme.onPrimary, Colors.white);
    expect(AppVisualTokens.primaryBlue, const Color(0xFF409EFF));
    expect(AppVisualTokens.biliSourcePink, const Color(0xFFFB7299));
    expect(theme.colorScheme.primary, isNot(AppVisualTokens.biliSourcePink));
    expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
  });

  testWidgets('mobile playback previews render in light and dark themes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(appMobilePlaybackLightPreview());
    await tester.pump();
    expect(find.text('在城市的夜色里，重新发现熟悉的声音'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(appMobilePlaybackDarkPreview());
    await tester.pump();
    expect(find.text('在城市的夜色里，重新发现熟悉的声音'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'app settings persists quality and serializes concurrent writes',
    () async {
      final root = Directory(
        '${Directory.systemTemp.path}/bili-visual-settings-${DateTime.now().microsecondsSinceEpoch}',
      );
      final first = AppSettingsStore(baseDirectory: root);
      final second = AppSettingsStore(baseDirectory: root);
      addTearDown(() async {
        if (await root.exists()) {
          await root.delete(recursive: true);
        }
      });

      await Future.wait<void>([
        first.setForceTvMode(true),
        second.setGlassQuality(GlassQuality.minimal),
      ]);

      expect(await first.getForceTvMode(), isTrue);
      expect(await second.getGlassQuality(), GlassQuality.minimal);

      final file = File('${root.path}/vesper-app-settings.json');
      await file.writeAsString('{"glassQuality":"unknown"}');
      expect(await first.getGlassQuality(), isNull);
    },
  );

  testWidgets('glass dialog returns its typed action value', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.lightTheme(),
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () async {
              result = await showMediaGlassDialog<bool>(
                context: context,
                title: '确认',
                message: '继续操作？',
                appearance: MediaGlassDialogAppearance.translucent,
                actions: const [
                  MediaGlassDialogAction(label: '取消', value: false),
                  MediaGlassDialogAction(
                    label: '继续',
                    value: true,
                    isPrimary: true,
                  ),
                ],
              );
            },
            child: const Text('打开'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pump(const Duration(milliseconds: 240));
    expect(find.byType(GlassDialog), findsOneWidget);

    await tester.tap(
      find.descendant(of: find.byType(GlassDialog), matching: find.text('继续')),
    );
    await tester.pump(const Duration(milliseconds: 240));

    expect(result, isTrue);
  });

  testWidgets('readable glass dialog uses an opaque themed surface', (
    tester,
  ) async {
    bool? result;
    const message = '分区内容需要登录后才能观看，请先登录 Bilibili 账号。';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.mobileLightTheme(),
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () async {
              result = await showMediaGlassDialog<bool>(
                context: context,
                title: '需要登录',
                message: message,
                appearance: MediaGlassDialogAppearance.readable,
                actions: const [
                  MediaGlassDialogAction(label: '取消', value: false),
                  MediaGlassDialogAction(
                    label: '登录',
                    value: true,
                    isPrimary: true,
                  ),
                ],
              );
            },
            child: const Text('打开'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pump(const Duration(milliseconds: 240));

    final dialog = find.byKey(
      const ValueKey<String>('media-readable-glass-dialog'),
    );
    expect(dialog, findsOneWidget);
    expect(find.byType(GlassDialog), findsNothing);
    expect(
      tester.widget<Material>(dialog).color,
      AppVisualTokens.mobileSurface,
    );
    expect(
      tester.widget<Text>(find.text(message)).style?.color,
      AppVisualTokens.mobileTextSecondary,
    );
    expect(find.widgetWithText(FilledButton, '登录'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pump(const Duration(milliseconds: 240));
    expect(result, isTrue);
  });

  testWidgets('TV dialog defaults focus to the safe action', (tester) async {
    bool? result;
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.darkTheme(),
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () async {
              result = await showBiliTvGlassDialog<bool>(
                context: context,
                title: '确认操作',
                message: '请选择接下来要执行的操作。',
                icon: AppIcons.alertLine,
                actions: const [
                  BiliTvDialogAction(
                    label: '删除',
                    value: true,
                    icon: AppIcons.deleteBinLine,
                    isDestructive: true,
                  ),
                  BiliTvDialogAction(
                    label: '保留',
                    value: false,
                    icon: AppIcons.closeFill,
                  ),
                ],
              );
            },
            child: const Text('打开 TV 弹窗'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开 TV 弹窗'));
    await tester.pump(const Duration(milliseconds: 240));

    expect(
      find.byKey(const ValueKey<String>('bili-tv-dialog-surface')),
      findsOneWidget,
    );
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'tv_dialog_保留');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump(const Duration(milliseconds: 200));
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'tv_dialog_删除');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 240));

    expect(result, isTrue);
  });

  testWidgets('glass sheet constrains tall content and returns a value', (
    tester,
  ) async {
    String? result;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.lightTheme(),
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () async {
              result = await showMediaGlassSheet<String>(
                context: context,
                maxContentHeightFactor: 0.5,
                appearance: MediaGlassSheetAppearance.translucent,
                builder: (sheetContext) => SizedBox(
                  height: 1000,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop('done'),
                      child: const Text('完成'),
                    ),
                  ),
                ),
              );
            },
            child: const Text('打开'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassModalSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(GlassModalSheet)).height,
      closeTo(320, 1),
    );

    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(result, 'done');
  });

  testWidgets('readable sheet uses an opaque themed surface', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.mobileDarkTheme(),
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () => showMediaGlassSheet<void>(
              context: context,
              appearance: MediaGlassSheetAppearance.readable,
              builder: (sheetContext) => TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('完成'),
              ),
            ),
            child: const Text('打开'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pump(const Duration(milliseconds: 240));

    final sheet = find.byKey(
      const ValueKey<String>('media-readable-glass-sheet'),
    );
    expect(sheet, findsOneWidget);
    expect(find.byType(GlassModalSheet), findsNothing);
    expect(tester.widget<Material>(sheet).color, AppVisualTokens.darkSurface);
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass dialogs and sheets default to readable surfaces and inset cleanly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.mobileDarkTheme(),
        home: Builder(
          builder: (context) => Column(
            children: [
              FilledButton(
                onPressed: () => showMediaGlassDialog<bool>(
                  context: context,
                  title: '删除确认',
                  message: '确认删除该内容？',
                  actions: const [
                    MediaGlassDialogAction(label: '取消', value: false),
                    MediaGlassDialogAction(
                      label: '确认删除',
                      value: true,
                      isDestructive: true,
                    ),
                  ],
                ),
                child: const Text('打开弹窗'),
              ),
              FilledButton(
                onPressed: () => showMediaGlassSheet<void>(
                  context: context,
                  builder: (_) => const Text('默认弹层内容'),
                ),
                child: const Text('打开弹层'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开弹窗'));
    await tester.pump(const Duration(milliseconds: 240));
    final dialogFinder = find.byKey(
      const ValueKey<String>('media-readable-glass-dialog'),
    );
    expect(dialogFinder, findsOneWidget);
    expect(find.byType(GlassDialog), findsNothing);
    expect(tester.getRect(dialogFinder).left, greaterThanOrEqualTo(24));
    expect(tester.getRect(dialogFinder).right, lessThanOrEqualTo(336));
    expect(find.widgetWithText(FilledButton, '确认删除'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('打开弹层'));
    await tester.pump(const Duration(milliseconds: 240));
    expect(
      find.byKey(const ValueKey<String>('media-readable-glass-sheet')),
      findsOneWidget,
    );
    expect(find.byType(GlassModalSheet), findsNothing);
  });

  testWidgets('explicit translucent modals upgrade to readable in minimal glass or high contrast', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.mobileLightHighContrastTheme(),
        home: MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: GlassAdaptiveScope(
            minQuality: GlassQuality.minimal,
            maxQuality: GlassQuality.minimal,
            initialQuality: GlassQuality.minimal,
            allowStepUp: false,
            child: Builder(
              builder: (context) => FilledButton(
                onPressed: () => showMediaGlassDialog<bool>(
                  context: context,
                  title: '高对比验证',
                  appearance: MediaGlassDialogAppearance.translucent,
                  actions: const [
                    MediaGlassDialogAction(label: '关闭', value: false),
                  ],
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pump(const Duration(milliseconds: 240));
    expect(
      find.byKey(const ValueKey<String>('media-readable-glass-dialog')),
      findsOneWidget,
    );
    expect(find.byType(GlassDialog), findsNothing);
  });

  testWidgets('glass scaffold bridges split Material descendants', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: AppGlassScaffold(
          backgroundColor: AppVisualTokens.mobileBackground,
          body: Center(
            child: Builder(
              builder: (context) => InkWell(
                key: const ValueKey<String>('split-material-ink-well'),
                onTap: () {
                  tapped = true;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('完成')));
                },
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('打开'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('split-material-ink-well')),
    );
    await tester.pump();

    expect(tapped, isTrue);
    expect(find.text('完成'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass scaffold passes the resolved split Material background', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.mobileDarkTheme(),
        home: const AppGlassScaffold(body: SizedBox.expand()),
      ),
    );

    final scaffold = tester.widget<GlassScaffold>(find.byType(GlassScaffold));
    expect(scaffold.background, isNull);
    expect(scaffold.backgroundColor, AppVisualTokens.darkBackground);
    expect(scaffold.enableBackgroundSampling, isFalse);
  });

  testWidgets('reduced motion resolves shared transitions to zero', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) => Text(
              '${AppVisualTokens.motionDuration(context, AppVisualTokens.overlayDuration).inMilliseconds}',
            ),
          ),
        ),
      ),
    );

    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('section tabs use the home glass selection and remain tappable', (
    tester,
  ) async {
    var selectedIndex = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.lightTheme(),
        home: Scaffold(
          body: AppGlassSectionTabs(
            selectedIndex: selectedIndex,
            onSelected: (index) => selectedIndex = index,
            items: const [
              AppGlassNavigationItem(label: '关注', icon: AppIcons.groupLine),
              AppGlassNavigationItem(label: '历史播放', icon: AppIcons.historyLine),
              AppGlassNavigationItem(label: '稍后再看', icon: AppIcons.timeLine),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    final tabs = tester.widget<GlassTabBar>(find.byType(GlassTabBar));
    // ignore: experimental_member_use
    expect(find.byType(GlassAdaptiveScope), findsNothing);
    expect(tabs.quality, isNull);
    expect(tabs.indicatorColor, const Color(0x14000000));
    expect(tabs.selectedIconColor, const Color(0xFF0060C7));
    expect(tabs.selectedLabelColor, const Color(0xFF0060C7));
    expect(tabs.magnification, 1.12);
    expect(tabs.innerBlur, 0.5);
    expect(tabs.glowOpacity, 0.38);
    expect(tabs.pressScale, AppVisualTokens.pressedScale);

    await tester.tap(find.text('历史播放').first);
    await tester.pump();
    expect(selectedIndex, 1);
  });

  testWidgets('TV selectable keeps focus and selection as separate states', (
    tester,
  ) async {
    final firstNode = FocusNode(debugLabel: 'first');
    final secondNode = FocusNode(debugLabel: 'second');
    var activations = 0;
    addTearDown(firstNode.dispose);
    addTearDown(secondNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.darkTheme(),
        home: TvDirectionalFocusScope(
          child: Row(
            children: [
              TvGlassSelectable(
                focusNode: firstNode,
                autofocus: true,
                debugLabel: 'first',
                onTap: () => activations += 1,
                builder: (context, state) => Text(state.name),
              ),
              const SizedBox(width: 24),
              TvGlassSelectable(
                focusNode: secondNode,
                selected: true,
                debugLabel: 'second',
                onTap: () => activations += 1,
                builder: (context, state) => Text(state.name),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(firstNode.hasFocus, isTrue);
    expect(find.text('focused'), findsOneWidget);
    expect(find.text('selected'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('tv-glass-focus-first')),
      findsOneWidget,
    );
    final focusedSurface = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey<String>('tv-glass-selectable-state-first')),
    );
    final selectedSurface = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey<String>('tv-glass-selectable-state-second')),
    );
    expect((focusedSurface.decoration! as BoxDecoration).color!.a, 0);
    expect((selectedSurface.decoration! as BoxDecoration).color!.a, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 200));
    expect(secondNode.hasFocus, isTrue);
    expect(find.text('focused'), findsOneWidget);
    expect(find.text('idle'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(activations, 1);
  });

  testWidgets('TV focus reveal scrolls toward both ends of a list', (
    tester,
  ) async {
    final controller = ScrollController();
    final nodes = List<FocusNode>.generate(
      8,
      (index) => FocusNode(debugLabel: 'scroll-item-$index'),
    );
    addTearDown(controller.dispose);
    addTearDown(() {
      for (final node in nodes) {
        node.dispose();
      }
    });
    await tester.binding.setSurfaceSize(const Size(320, 220));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.darkTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              height: 180,
              child: TvDirectionalFocusScope(
                child: SingleChildScrollView(
                  controller: controller,
                  child: Column(
                    children: [
                      for (var index = 0; index < nodes.length; index++)
                        TvFocusable(
                          focusNode: nodes[index],
                          autofocus: index == 0,
                          scale: 1,
                          showGlow: false,
                          onTap: () {},
                          child: SizedBox(
                            height: 72,
                            child: Center(child: Text('item $index')),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    Future<void> move(LogicalKeyboardKey key, int count) async {
      for (var index = 0; index < count; index++) {
        await tester.sendKeyEvent(key);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 180));
        await tester.pump(const Duration(milliseconds: 180));
      }
    }

    await move(LogicalKeyboardKey.arrowDown, 5);
    final downwardOffset = controller.offset;
    expect(nodes[5].hasFocus, isTrue);
    expect(downwardOffset, greaterThan(0));

    await move(LogicalKeyboardKey.arrowUp, 5);
    expect(nodes.first.hasFocus, isTrue);
    expect(controller.offset, lessThan(downwardOffset));
    expect(controller.offset, closeTo(0, 0.1));
  });

  testWidgets('top bar frosts the whole surface after scrolling', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.lightTheme(),
        home: Scaffold(
          body: Stack(
            children: [
              ListView.builder(
                controller: controller,
                itemExtent: 60,
                itemCount: 30,
                itemBuilder: (context, index) => Text('row $index'),
              ),
              AppFrostedScrollAppBar(
                scrollController: controller,
                child: const GlassAppBar(
                  surfaceStyle: GlassAppBarSurfaceStyle.transparent,
                  title: Text('Vesper'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    BoxDecoration surfaceDecoration() {
      final surface = tester.widget<DecoratedBox>(
        find.byKey(AppFrostedScrollAppBar.surfaceKey),
      );
      return surface.decoration as BoxDecoration;
    }

    expect(surfaceDecoration().color!.a, 0);

    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await tester.pump();

    expect(surfaceDecoration().color!.a, greaterThan(0.8));
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('only one focused content glass overlay is mounted', (
    tester,
  ) async {
    final firstNode = FocusNode(debugLabel: 'content-first');
    final secondNode = FocusNode(debugLabel: 'content-second');
    addTearDown(firstNode.dispose);
    addTearDown(secondNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppVisualTokens.darkTheme(),
        home: TvDirectionalFocusScope(
          child: Overlay.wrap(
            child: Row(
              children: [
                SizedBox(
                  width: 180,
                  height: 120,
                  child: TvFocusableSurface(
                    focusNode: firstNode,
                    autofocus: true,
                    onTap: _noop,
                    builder: (context, focused) => const Text('first'),
                  ),
                ),
                const SizedBox(width: 24),
                SizedBox(
                  width: 180,
                  height: 120,
                  child: TvFocusableSurface(
                    focusNode: secondNode,
                    onTap: _noop,
                    builder: (context, focused) => const Text('second'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.byKey(const ValueKey<String>('tv-content-glass-overlay')),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 200));
    expect(secondNode.hasFocus, isTrue);
    expect(
      find.byKey(const ValueKey<String>('tv-content-glass-overlay')),
      findsOneWidget,
    );
  });

  testWidgets('shared controls fit all target viewport constraints', (
    tester,
  ) async {
    const sizes = <Size>[
      Size(360, 640),
      Size(390, 844),
      Size(1024, 1366),
      Size(1280, 720),
      Size(1920, 1080),
      Size(3840, 2160),
    ];
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final size in sizes) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppVisualTokens.lightTheme(),
          home: const Scaffold(
            body: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: AppGlassButton(
                    label: '下载到本地',
                    icon: AppIcons.downloadLine,
                    onPressed: _noop,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'viewport: $size');
      expect(find.text('下载到本地'), findsOneWidget);
    }
  });
}

void _noop() {}
