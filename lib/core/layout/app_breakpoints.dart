import 'dart:io';

import 'package:flutter/widgets.dart';

/// 响应式视口宽度档位
enum AppLayoutSize {
  /// 窄屏移动或极窄桌面窗 (< 640px, 侧边栏采用抽屉模式)
  compact,

  /// 平板或中等桌面窗 (640px ~ 1024px)
  medium,

  /// 标准宽屏桌面 (>= 1024px)
  expanded,
}

/// 全局响应式断点与平台能力判断常量
final class AppBreakpoints {
  const AppBreakpoints._();

  static const double compactMaxWidth = 640;
  static const double mediumMaxWidth = 1024;

  static bool get isDesktop => Platform.isWindows;
  static bool get isMobile => Platform.isAndroid;

  static AppLayoutSize resolve(double width) {
    if (width < compactMaxWidth) {
      return AppLayoutSize.compact;
    }
    if (width < mediumMaxWidth) {
      return AppLayoutSize.medium;
    }
    return AppLayoutSize.expanded;
  }
}

/// 便捷在 Widget 树中读取当前视口档位
extension AppLayoutContextX on BuildContext {
  AppLayoutSize get layoutSize =>
      AppBreakpoints.resolve(MediaQuery.sizeOf(this).width);

  bool get isCompactLayout => layoutSize == AppLayoutSize.compact;
}
