import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:motor/motor.dart';

/// 全局统一动效物理弹簧预设, 时长与缓动曲线规范
final class MeloaMotion {
  const MeloaMotion._();

  /// 悬停高亮, 图标微反馈等瞬时过渡
  static const Duration fast = Duration(milliseconds: 140);

  /// 面板切换, 选项卡切换等常规过渡
  static const Duration normal = Duration(milliseconds: 240);

  /// 页面/卡片入场等舒缓过渡
  static const Duration slow = Duration(milliseconds: 340);

  /// 标准减速曲线
  static const Curve easeOut = Curves.easeOutCubic;

  /// Material 3 强调缓动曲线
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);

  /// 退出收敛曲线
  static const Curve easeIn = Curves.easeInCubic;

  /// 平滑减速曲线, 供原生曲线动画组件使用
  static const Curve spring = Cubic(0.22, 1.0, 0.36, 1.0);

  /// 类 Apple 物理弹簧预设: 侧栏滑入与大区域过渡 (丝滑无回弹)
  static const Motion panelSpring = Motion.smoothSpring(
    duration: Duration(milliseconds: 320),
  );

  /// 类 Apple 物理弹簧预设: 弹窗与浮层显现 (轻微触感回弹)
  static const Motion dialogSpring = Motion.cupertino(
    duration: Duration(milliseconds: 300),
    bounce: 0.08,
  );

  /// 类 Apple 物理弹簧预设: 卡片悬停微抬, 侧栏关闭与按钮交互 (干脆跟手)
  static const Motion interactiveSpring = Motion.snappySpring(
    duration: Duration(milliseconds: 200),
  );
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
