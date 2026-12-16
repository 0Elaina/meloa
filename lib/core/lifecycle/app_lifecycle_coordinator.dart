import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:meloa/core/db/app_database.dart';
import 'package:meloa/core/logging/app_logger.dart';
import 'package:meloa/core/server/local_asset_server.dart';
import 'package:meloa/core/webview/webview_environment_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:window_manager/window_manager.dart';

part 'app_lifecycle_coordinator.g.dart';

/// 窗口关闭前的异步确认钩子, 返回 false 表示取消本次关闭
typedef BeforeCloseHook = Future<bool> Function();

/// 应用切后台或退出前的刷盘钩子 (如防抖自动保存立即落盘)
typedef BackgroundFlushHook = Future<void> Function();

/// 统一协调 Windows 关窗拦截释放与 Android 切后台刷盘
final class AppLifecycleCoordinator {
  AppLifecycleCoordinator(this._ref);

  final Ref _ref;
  final List<BeforeCloseHook> _beforeCloseHooks = [];
  final List<BackgroundFlushHook> _backgroundFlushHooks = [];
  bool _isClosing = false;

  /// 注册关闭前拦截钩子, 返回对应的注销回调
  VoidCallback registerBeforeCloseHook(BeforeCloseHook hook) {
    _beforeCloseHooks.add(hook);
    return () => _beforeCloseHooks.remove(hook);
  }

  /// 注册切后台/退出前刷盘钩子, 返回对应的注销回调
  VoidCallback registerBackgroundFlushHook(BackgroundFlushHook hook) {
    _backgroundFlushHooks.add(hook);
    return () => _backgroundFlushHooks.remove(hook);
  }

  /// 处理 Windows 窗口关闭请求: 依次校验钩子 -> 刷盘 -> 释放底层资源 -> 销毁窗口
  Future<void> handleWindowsCloseRequested() async {
    if (!Platform.isWindows || _isClosing) {
      return;
    }
    _isClosing = true;

    final logger = _ref.read(appLoggerProvider);
    try {
      for (final hook in List<BeforeCloseHook>.of(_beforeCloseHooks)) {
        final allowed = await hook();
        if (!allowed) {
          _isClosing = false;
          return;
        }
      }

      await _runBackgroundFlushHooks(logger);
      await windowManager.hide();
      await _disposeRuntimeServices(logger);
      await windowManager.setPreventClose(false);
      await windowManager.destroy();
    } catch (error, stackTrace) {
      logger.error('窗口关闭收尾异常', error: error, stackTrace: stackTrace);
      await windowManager.setPreventClose(false);
      await windowManager.destroy();
    }
  }

  /// 处理 Android 切入后台事件: 触发刷盘防丢稿, 保持回环服务存活避免切回白屏
  Future<void> handleEnterBackground() async {
    final logger = _ref.read(appLoggerProvider);
    await _runBackgroundFlushHooks(logger);
  }

  Future<void> _runBackgroundFlushHooks(AppLogger logger) async {
    for (final hook in List<BackgroundFlushHook>.of(_backgroundFlushHooks)) {
      try {
        await hook();
      } catch (error, stackTrace) {
        logger.error('生命周期刷盘钩子执行失败', error: error, stackTrace: stackTrace);
      }
    }
  }

  Future<void> _disposeRuntimeServices(AppLogger logger) async {
    const stepTimeout = Duration(seconds: 2);
    try {
      await _ref.read(localAssetServerProvider).close().timeout(stepTimeout);
    } catch (error, stackTrace) {
      logger.error('关闭本地回环服务失败', error: error, stackTrace: stackTrace);
    }

    if (_ref.exists(appDatabaseProvider)) {
      try {
        await _ref.read(appDatabaseProvider).close().timeout(stepTimeout);
      } catch (error, stackTrace) {
        logger.error('关闭本地数据库失败', error: error, stackTrace: stackTrace);
      }
    }

    final webViewEnv = _ref.read(webViewEnvironmentProvider);
    if (webViewEnv != null) {
      try {
        await webViewEnv.dispose().timeout(stepTimeout);
      } catch (error, stackTrace) {
        logger.error('释放 WebView2 环境失败', error: error, stackTrace: stackTrace);
      }
    }

    logger.info('Meloa 优雅退出完成');
    await logger.close().timeout(stepTimeout, onTimeout: () {});
  }
}

/// 全局应用生命周期协调器
@Riverpod(keepAlive: true)
AppLifecycleCoordinator appLifecycleCoordinator(Ref ref) {
  return AppLifecycleCoordinator(ref);
}
