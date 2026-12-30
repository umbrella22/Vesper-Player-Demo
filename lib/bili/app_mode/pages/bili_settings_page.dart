import 'dart:async';

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_media/media/design/app_icons.dart';
import 'package:flutter/services.dart';
import 'package:signals/signals_flutter.dart';

import 'package:vesper_media/media/design/app_visual_theme.dart';
import 'package:vesper_media/app/design/app_glass_controls.dart';
import 'package:vesper_media/app/design/app_theme_controller.dart';
import 'package:vesper_media/app/app_version.dart';
import 'package:vesper_media/app/updates/app_update_controller.dart';
import 'package:vesper_media/app/updates/app_update_widgets.dart';
import 'package:vesper_media/app/services/app_settings_store.dart';
import 'package:vesper_media/app/services/bili_ui_mode_controller.dart';
import 'package:vesper_media/app/system_presentation.dart';
import 'package:vesper_media/bili/common/services/bili_api_core.dart';
import 'package:vesper_media/bili/common/services/bili_client.dart';
import 'package:vesper_media/bili/common/services/bili_history_store.dart';
import 'package:vesper_media/bili/common/services/bili_logout_service.dart';
import 'package:vesper_media/bili/common/services/bili_session_store.dart';
import 'package:vesper_media/bili/common/services/bili_ui_mode_resolver.dart';
import 'package:vesper_media/media/player/media_glass_sheet.dart';
import 'package:vesper_media/download/download.dart';
import 'package:vesper_media/app/home_page.dart';

class BiliSettingsPage extends StatefulWidget {
  const BiliSettingsPage({
    super.key,
    this.appSettings,
    this.client,
    this.historyStore,
    this.sessionStore,
    this.offlineController,
    this.uiModeController,
  });

  final AppSettingsStore? appSettings;
  final BiliClient? client;
  final BiliHistoryStore? historyStore;
  final BiliSessionStore? sessionStore;
  final BiliOfflineDownloadController? offlineController;
  final BiliUiModeController? uiModeController;

  @override
  State<BiliSettingsPage> createState() => _BiliSettingsPageState();
}

class _BiliSettingsPageState extends State<BiliSettingsPage> {
  late final AppSettingsStore _appSettings;
  late final BiliClient _client;
  late final BiliHistoryStore _historyStore;
  late final BiliSessionStore _sessionStore;
  late final BiliOfflineDownloadController _offlineController;
  late final BiliUiModeController _uiModeController;
  bool _uiModeControllerTransferred = false;
  bool _initialForceTvMode = false;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _forceTvMode = signal(false);
  final _hasAuthenticatedSession = signal(false);
  final _loading = signal(true);
  final _loggingOut = signal(false);
  final _version = signal('');

  @override
  void initState() {
    super.initState();
    _appSettings = widget.appSettings ?? const AppSettingsStore();
    _client = widget.client ?? BiliClient.instance;
    _historyStore = widget.historyStore ?? const BiliHistoryStore();
    _sessionStore = widget.sessionStore ?? const BiliSessionStore();
    _offlineController =
        widget.offlineController ?? BiliOfflineDownloadController.instance;
    _uiModeController =
        widget.uiModeController ??
        BiliUiModeController(
          resolver: BiliUiModeResolver(appSettings: _appSettings),
        );
    unawaited(_load());
  }

  @override
  void dispose() {
    _forceTvMode.dispose();
    _hasAuthenticatedSession.dispose();
    _loading.dispose();
    _loggingOut.dispose();
    _version.dispose();
    if (widget.uiModeController == null && !_uiModeControllerTransferred) {
      _uiModeController.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final sessionRevision = _client.sessionRevision;
    final shouldRestore =
        sessionRevision == 0 && !_client.hasAuthenticatedSession;
    final (forceTvMode, cookies) = await (
      _appSettings.getForceTvMode().onError<Exception>((error, _) {
        debugPrint('[Settings] mode read failed: ${error.runtimeType}');
        return AppSettingsSnapshot.defaults.forceTvMode;
      }),
      shouldRestore
          ? _sessionStore.loadCookies()
          : Future.value(const <String, String>{}),
    ).wait;
    if (!mounted) return;
    if (cookies.isNotEmpty && _client.sessionRevision == sessionRevision) {
      _client.restoreCookies(cookies);
    }
    _initialForceTvMode = forceTvMode;
    _forceTvMode.value = forceTvMode;
    _hasAuthenticatedSession.value = _client.hasAuthenticatedSession;
    _loading.value = false;
    unawaited(_loadVersion());
  }

  Future<void> _loadVersion() async {
    final version = await AppVersion.load();
    if (mounted) {
      _version.value = version;
    }
  }

  Future<void> _toggleForceTvMode(bool value) async {
    try {
      await _appSettings.setForceTvMode(value);
    } catch (error) {
      if (mounted) {
        _showMessage('保存界面模式失败：${biliErrorMessage(error)}');
      }
      return;
    }
    if (!mounted) {
      return;
    }
    _forceTvMode.value = value;
    _clearMessages();
    if (value == _initialForceTvMode) {
      return;
    }
    _messengerKey.currentState!.showSnackBar(
      SnackBar(
        content: Text(value ? 'TV 模式已开启' : 'TV 模式已关闭'),
        action: SnackBarAction(label: '返回首页切换', onPressed: () => _switchHome()),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  Future<void> _switchHome() async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    _clearMessages();
    final nextMode = await _uiModeController.refresh();
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    await _applyPresentationFor(nextMode);
    if (!mounted) {
      return;
    }
    final navigator = Navigator.of(context);
    if (widget.uiModeController != null) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }

    _uiModeControllerTransferred = true;
    navigator.pushAndRemoveUntil(
      PageRouteBuilder<void>(
        pageBuilder: (_, a, b) => HomePage.owningUiModeController(
          uiModeController: _uiModeController,
          client: _client,
          historyStore: _historyStore,
          sessionStore: _sessionStore,
          offlineController: _offlineController,
          appSettings: _appSettings,
        ),
        transitionsBuilder: (_, animation, c, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
          );
          return FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
        transitionDuration: AppVisualTokens.motionDuration(
          context,
          AppVisualTokens.overlayDuration,
        ),
      ),
      (_) => false,
    );
  }

  Future<void> _confirmLogout() async {
    if (_loggingOut.value || !_hasAuthenticatedSession.value) {
      return;
    }
    final confirmed = await showMediaGlassDialog<bool>(
      context: context,
      title: '退出登录',
      message: '将清除本机保存的登录状态，并暂停当前离线缓存任务。',
      actions: const [
        MediaGlassDialogAction(label: '取消', value: false),
        MediaGlassDialogAction(label: '退出', value: true, isDestructive: true),
      ],
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await _logout();
  }

  Future<void> _logout() async {
    _loggingOut.value = true;
    try {
      final result = await clearBiliAuthenticatedSession(
        client: _client,
        sessionStore: _sessionStore,
        offlineController: _offlineController,
      );
      if (!mounted) return;
      _hasAuthenticatedSession.value = false;
      _messengerKey.currentState!
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.pausedDownloadsSuccessfully
                  ? '已退出登录，离线缓存任务已暂停'
                  : '已退出登录，但暂停离线缓存时遇到问题',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) {
        return;
      }
      _messengerKey.currentState!
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('退出登录失败：${biliErrorMessage(error)}')),
        );
    } finally {
      if (mounted) {
        _loggingOut.value = false;
      }
    }
  }

  Future<void> _applyPresentationFor(BiliUiMode mode) async {
    final style = mode == BiliUiMode.tv
        ? biliTvSystemUiStyle
        : appSystemUiStyleForBrightness(_preferredAppBrightness());
    if (mode == BiliUiMode.tv) {
      await setBiliPreferredOrientations(biliLandscapeOrientations);
    } else {
      await setBiliAppPreferredOrientations();
    }
    await setBiliSystemUiMode(
      mode == BiliUiMode.tv
          ? SystemUiMode.immersiveSticky
          : SystemUiMode.edgeToEdge,
    );
    setBiliSystemUiOverlayStyle(style);
  }

  Brightness _preferredAppBrightness() {
    return switch (AppThemeScope.of(context).preference) {
      AppThemePreference.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
      AppThemePreference.light => Brightness.light,
      AppThemePreference.dark => Brightness.dark,
    };
  }

  Future<void> _showThemePicker() async {
    final controller = AppThemeScope.of(context);
    await showMediaGlassSheet<void>(
      context: context,
      appearance: MediaGlassSheetAppearance.readable,
      maxContentHeightFactor: 0.62,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 14),
              child: Text(
                '外观',
                style: Theme.of(sheetContext).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            AppGroupedSurface(
              children: [
                for (final preference in AppThemePreference.values)
                  AppSettingsRow(
                    icon: _themePreferenceIcon(preference),
                    title: _themePreferenceLabel(preference),
                    subtitle: _themePreferenceDescription(preference),
                    trailing: controller.preference == preference
                        ? const Icon(
                            AppIcons.checkFill,
                            color: AppVisualTokens.primaryBlue,
                          )
                        : const SizedBox(width: 24),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(_setThemePreference(preference));
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  Future<void> _setThemePreference(AppThemePreference preference) async {
    try {
      await AppThemeScope.of(context).setPreference(preference);
    } catch (error) {
      if (mounted) {
        _showMessage('保存主题失败：${biliErrorMessage(error)}');
      }
    }
  }

  Future<void> _openOfflineCache() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OfflineCachePage(
          controller: _offlineController,
          client: _client,
          historyStore: _historyStore,
        ),
      ),
    );
  }

  void _showMessage(String message) {
    _messengerKey.currentState!
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _clearMessages() {
    final messenger = _messengerKey.currentState;
    messenger?.clearSnackBars();
    messenger?.removeCurrentSnackBar();
  }

  @override
  Widget build(BuildContext context) {
    final visualTheme = AppVisualTheme.of(context);
    return ScaffoldMessenger(
      key: _messengerKey,
      child: AppGlassScaffold(
        backgroundColor: visualTheme.background,
        statusBarStyle: GlassStatusBarStyle.auto,
        extendBody: false,
        appBar: GlassAppBar(
          centerTitle: false,
          title: Text(
            '设置',
            style: TextStyle(
              color: visualTheme.textPrimary,
              fontWeight: FontWeight.w900,
              fontSize: 22,
            ),
          ),
        ),
        body: SignalBuilder(builder: _buildBody),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading.value) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        const AppSectionLabel('外观与显示'),
        AppGroupedSurface(
          children: [
            AppSettingsRow(
              icon: _themePreferenceIcon(AppThemeScope.of(context).preference),
              title: '外观',
              subtitle: _themePreferenceLabel(
                AppThemeScope.of(context).preference,
              ),
              onTap: _showThemePicker,
            ),
            SignalBuilder(builder: _buildDisplayModeRow),
          ],
        ),
        SignalBuilder(builder: _buildReturnHomeAction),
        const AppSectionLabel('Bilibili 账号'),
        AppGroupedSurface(children: [SignalBuilder(builder: _buildAccountRow)]),
        const AppSectionLabel('离线数据'),
        AppGroupedSurface(
          children: [
            AppSettingsRow(
              icon: AppIcons.checkboxCircleLine,
              title: '离线缓存',
              subtitle: '管理下载、存储占用和导出内容',
              onTap: () => unawaited(_openOfflineCache()),
            ),
          ],
        ),
        const AppSectionLabel('关于'),
        SignalBuilder(
          builder: (context) {
            final updateController = AppUpdateScope.maybeOf(context);
            final showUpdateRow =
                updateController != null &&
                updateController.state.value.phase !=
                    AppUpdatePhase.unsupported;
            return AppGroupedSurface(
              children: [
                AppSettingsRow(
                  icon: AppIcons.playCircleLine,
                  title: 'Vesper',
                  subtitle: '版本 ${_version.value.isEmpty ? '--' : _version.value}',
                  trailing: const SizedBox(width: 24),
                ),
                if (showUpdateRow) const AppUpdateSettingsRow(),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildAccountRow(BuildContext context) {
    final loggedIn = _hasAuthenticatedSession.value;
    final loggingOut = _loggingOut.value;
    return AppSettingsRow(
      icon: loggedIn ? AppIcons.accountCircleFill : AppIcons.accountCircleLine,
      iconColor: AppVisualTokens.biliSourcePink,
      title: loggedIn ? '已登录' : '未登录',
      subtitle: loggedIn ? '登录信息仅保存在本机' : '可在“我的”页面扫码登录',
      trailing: loggedIn
          ? TextButton(
              onPressed: loggingOut ? null : _confirmLogout,
              child: loggingOut
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('退出'),
            )
          : const SizedBox(width: 24),
    );
  }

  Widget _buildDisplayModeRow(BuildContext context) {
    final forceTvMode = _forceTvMode.value;
    return AppSettingsRow(
      icon: AppIcons.tvLine,
      title: '强制 TV 模式',
      subtitle: forceTvMode ? '始终使用 TV 界面' : '根据设备自动选择界面',
      onTap: () => unawaited(_toggleForceTvMode(!forceTvMode)),
      trailing: Switch(value: forceTvMode, onChanged: _toggleForceTvMode),
    );
  }

  Widget _buildReturnHomeAction(BuildContext context) {
    if (_forceTvMode.value == _initialForceTvMode &&
        !(_forceTvMode.value &&
            _uiModeController.currentMode != BiliUiMode.tv)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        width: double.infinity,
        child: AppGlassButton(
          onPressed: _switchHome,
          icon: AppIcons.home5Fill,
          label: '返回首页并切换',
        ),
      ),
    );
  }
}

String _themePreferenceLabel(AppThemePreference preference) {
  return switch (preference) {
    AppThemePreference.system => '跟随系统',
    AppThemePreference.light => '浅色',
    AppThemePreference.dark => '深色',
  };
}

String _themePreferenceDescription(AppThemePreference preference) {
  return switch (preference) {
    AppThemePreference.system => '随设备的外观设置自动切换',
    AppThemePreference.light => '始终使用银雾浅色界面',
    AppThemePreference.dark => '始终使用石墨深色界面',
  };
}

IconData _themePreferenceIcon(AppThemePreference preference) {
  return switch (preference) {
    AppThemePreference.system => AppIcons.contrastLine,
    AppThemePreference.light => AppIcons.sunLine,
    AppThemePreference.dark => AppIcons.moonLine,
  };
}
