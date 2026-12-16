import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// 全局统一动效时长与缓动曲线规范
final class MeloaMotion {
  const MeloaMotion._();

  /// 悬停高亮, 按钮按压等瞬时微反馈
  static const Duration fast = Duration(milliseconds: 120);

  /// 主题切换, 面板展开, 标签切换等常规过渡
  static const Duration normal = Duration(milliseconds: 220);

  /// 页面/卡片入场, 抽屉滑出等强调过渡
  static const Duration slow = Duration(milliseconds: 320);

  /// 标准减速曲线, 干净利落无拖沓
  static const Curve easeOut = Curves.easeOutCubic;

  /// Material 3 强调缓动曲线, 适合面板伸缩与弹窗浮现
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);

  /// 退出收敛曲线
  static const Curve easeIn = Curves.easeInCubic;

  /// 类原生桌面弹性减速曲线, 适合浮层展开与侧栏过渡
  static const Curve spring = Cubic(0.16, 1.0, 0.3, 1.0);
}

/// 全局统一圆角阶梯规范
final class MeloaRadius {
  const MeloaRadius._();

  static const double xs = 6;
  static const double sm = 8;
  static const double island = 10;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double full = 999;

  static final BorderRadius card = BorderRadius.circular(md);
  static final BorderRadius canvasIsland = BorderRadius.circular(island);
  static final BorderRadius dialog = BorderRadius.circular(lg);
  static final BorderRadius control = BorderRadius.circular(sm);
  static final BorderRadius chip = BorderRadius.circular(xs);
}
