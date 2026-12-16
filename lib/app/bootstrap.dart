import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/meloa_app.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/core/paths/app_paths.dart';
import 'package:meloa/core/server/local_asset_server.dart';
import 'package:meloa/core/storage/app_settings.dart';
import 'package:meloa/core/storage/settings_store.dart';
import 'package:meloa/core/webview/webview_environment_provider.dart';
import 'package:window_manager/window_manager.dart';

/// 应用统一启动引导
Future<void> bootstrap() async {
  LucideIcons.forceCompileTimeTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();

  final AppPaths paths;
  try {
    paths = await AppPaths.initialize();
  } on PortablePathException catch (error) {
    runApp(
      _StartupErrorApp(message: error.userMessage, detail: error.targetPath),
    );
    return;
  }

  final logger = await AppLogger.initialize(paths);
  logger.installGlobalErrorHandlers();
  logger.info('Meloa 启动初始化完成, 数据目录: ${paths.dataDir.path}');

  final settingsStore = SettingsStore(file: paths.settingsFile, logger: logger);
  final initialSettings = await settingsStore.load();
  final assetServer = await LocalAssetServer.start(
    logger: logger,
    imageAssetsDir: initialSettings.imageAssetsDir,
    allowedLocalRootDir: Platform.isAndroid ? paths.dataDir.path : null,
  );

  WebViewEnvironment? webViewEnv;
  if (Platform.isWindows) {
    await _initWindowsWindow(initialSettings, logger);
    webViewEnv = await _initWindowsWebViewEnvironment(paths, logger);
  }

  runApp(
    ProviderScope(
      overrides: [
        appPathsProvider.overrideWithValue(paths),
        appLoggerProvider.overrideWithValue(logger),
        initialAppSettingsProvider.overrideWithValue(initialSettings),
        localAssetServerProvider.overrideWithValue(assetServer),
        webViewEnvironmentProvider.overrideWithValue(webViewEnv),
      ],
      child: const MeloaApp(),
    ),
  );
}

Future<void> _initWindowsWindow(AppSettings settings, AppLogger logger) async {
  try {
    await windowManager.ensureInitialized();
    final windowOptions = WindowOptions(
      size: Size(settings.windowWidth, settings.windowHeight),
      minimumSize: const Size(760, 520),
      center: true,
      backgroundColor: Colors.transparent,
      titleBarStyle: TitleBarStyle.hidden,
      title: 'Meloa',
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setPreventClose(true);
      if (settings.windowMaximized) {
        await windowManager.maximize();
      }
      await windowManager.show();
      await windowManager.focus();
    });
  } catch (error, stackTrace) {
    logger.error('初始化 Windows 窗口失败', error: error, stackTrace: stackTrace);
  }
}

Future<WebViewEnvironment?> _initWindowsWebViewEnvironment(
  AppPaths paths,
  AppLogger logger,
) async {
  try {
    final availableVersion = await WebViewEnvironment.getAvailableVersion();
    if (availableVersion == null) {
      logger.warning('未检测到系统 WebView2 Runtime, 编辑器暂不可用');
      return null;
    }

    final env = await WebViewEnvironment.create(
      settings: WebViewEnvironmentSettings(
        userDataFolder: paths.webview2Dir.path,
      ),
    );
    logger.info('Windows WebView2 环境初始化成功 (版本 $availableVersion)');
    return env;
  } catch (error, stackTrace) {
    logger.error('创建 WebView2 便携环境失败', error: error, stackTrace: stackTrace);
    return null;
  }
}

/// 便携目录不可写时的极简致命错误提示页
class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.message, required this.detail});

  final String message;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meloa',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Meloa 无法启动',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Text(message, style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 8),
                  SelectableText(
                    '目标路径: $detail',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
