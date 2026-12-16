import 'package:flutter/material.dart';
import 'package:meloa/app/widgets/glass_dialog_frame.dart';
import 'package:meloa/core/layout/app_breakpoints.dart';
import 'package:meloa/features/settings/presentation/settings_shell.dart';

/// 通用设置中心统一打开入口: 桌面端毛玻璃弹簧模态窗口, 移动端全屏二级页
Future<void> showMeloaSettings(
  BuildContext context, {
  SettingsCategory initialCategory = SettingsCategory.appearance,
}) {
  if (AppBreakpoints.isDesktop && !context.isCompactLayout) {
    return showMeloaGlassDialog<void>(
      context,
      barrierLabel: '关闭设置',
      maxWidth: 840,
      maxHeight: 600,
      builder: (_) =>
          SettingsShell(initialCategory: initialCategory, isDialog: true),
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
