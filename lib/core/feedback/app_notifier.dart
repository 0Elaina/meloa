import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/error/app_exception.dart';
import 'package:meloa/core/layout/app_breakpoints.dart';

/// 全局轻提示通道, 绑定至根 [MaterialApp.scaffoldMessengerKey]
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// 轻提示语义级别
enum AppNoticeLevel { info, success, warning, error }

/// 全局轻提示样式与时长常量
final class _AppNotifierConfig {
  const _AppNotifierConfig._();

  static const Duration normalDuration = Duration(milliseconds: 2400);
  static const Duration errorDuration = Duration(milliseconds: 3800);
  static const double desktopWidth = 420;
  static const double iconSize = 16;
  static const double iconGap = 10;
}

/// 零外部依赖的全局主题化轻提示工具
final class AppNotifier {
  const AppNotifier._();

  static void showInfo(String message) =>
      _show(message, level: AppNoticeLevel.info);

  static void showSuccess(String message) =>
      _show(message, level: AppNoticeLevel.success);

  static void showWarning(String message) =>
      _show(message, level: AppNoticeLevel.warning);

  static void showError(String message) =>
      _show(message, level: AppNoticeLevel.error);

  static void showException(Object error) =>
      showError(AppExceptionMapper.toUserMessage(error));

  static void _show(String message, {required AppNoticeLevel level}) {
    final messenger = rootScaffoldMessengerKey.currentState;
    final context = rootScaffoldMessengerKey.currentContext;
    if (messenger == null || context == null) {
      return;
    }

    final tokens = context.meloaTokens;
    final (icon, accentColor) = _resolveVisual(level, tokens);
    final duration = level == AppNoticeLevel.error
        ? _AppNotifierConfig.errorDuration
        : _AppNotifierConfig.normalDuration;
    final double? snackBarWidth = context.isCompactLayout
        ? null
        : _AppNotifierConfig.desktopWidth;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          width: snackBarWidth,
          content: Row(
            children: [
              Icon(icon, size: _AppNotifierConfig.iconSize, color: accentColor),
              const SizedBox(width: _AppNotifierConfig.iconGap),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  static (IconData, Color) _resolveVisual(
    AppNoticeLevel level,
    MeloaThemeTokens tokens,
  ) {
    return switch (level) {
      AppNoticeLevel.info => (LucideIcons.info, tokens.accent),
      AppNoticeLevel.success => (LucideIcons.circleCheck, tokens.success),
      AppNoticeLevel.warning => (LucideIcons.triangleAlert, tokens.warning),
      AppNoticeLevel.error => (LucideIcons.circleX, tokens.danger),
    };
  }
}
