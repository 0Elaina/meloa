import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:meloa/core/layout/app_breakpoints.dart';
import 'package:meloa/features/settings/presentation/settings_shell.dart';

/// 通用设置中心统一打开入口: 桌面端毛玻璃居中模态窗口, 移动端全屏二级页
Future<void> showMeloaSettings(
  BuildContext context, {
  SettingsCategory initialCategory = SettingsCategory.appearance,
}) {
  if (AppBreakpoints.isDesktop && !context.isCompactLayout) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭设置',
      barrierColor: Colors.black.withValues(alpha: 0.34),
      transitionDuration: MeloaMotion.normal,
      pageBuilder: (dialogContext, _, _) {
        final tokens = dialogContext.meloaTokens;
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840, maxHeight: 600),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: MeloaRadius.dialog,
                  boxShadow: tokens.shadowPopover,
                  border: Border.all(color: tokens.glassBorder),
                ),
                child: ClipRRect(
                  borderRadius: MeloaRadius.dialog,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: Material(
                      color: tokens.surfaceGlass,
                      child: SettingsShell(
                        initialCategory: initialCategory,
                        isDialog: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: MeloaMotion.spring,
          reverseCurve: MeloaMotion.easeIn,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('设置')),
        body: SettingsShell(initialCategory: initialCategory),
      ),
    ),
  );
}
