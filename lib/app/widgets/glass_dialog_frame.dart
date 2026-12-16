import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';
import 'package:motor/motor.dart';

/// 通用毛玻璃物理弹簧弹窗入口: 模糊层静态隔离在背景层, 弹窗主体纯 GPU 弹簧入场避免缩放掉帧
Future<T?> showMeloaGlassDialog<T>(
  BuildContext context, {
  required String barrierLabel,
  required double maxWidth,
  double? maxHeight,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: barrierLabel,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    transitionDuration: MeloaMotion.normal,
    pageBuilder: (dialogContext, _, _) {
      final tokens = dialogContext.meloaTokens;
      final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
      final surfaceColor = tokens.surfaceElevated.withValues(
        alpha: isDark ? 0.94 : 0.96,
      );

      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleMotionBuilder(
                from: 0.0,
                value: 1.0,
                motion: MeloaMotion.dialogSpring,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: maxWidth,
                    maxHeight: maxHeight ?? double.infinity,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: MeloaRadius.dialog,
                      boxShadow: tokens.shadowPopover,
                      border: Border.all(color: tokens.glassBorder),
                    ),
                    child: ClipRRect(
                      borderRadius: MeloaRadius.dialog,
                      child: Material(
                        color: surfaceColor,
                        child: builder(dialogContext),
                      ),
                    ),
                  ),
                ),
                builder: (_, progress, child) {
                  final scale = 0.955 + 0.045 * progress;
                  final dy = 10.0 * (1.0 - progress);
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
              ),
            ),
          ),
        ],
      );
    },
    transitionBuilder: (_, animation, _, child) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: MeloaMotion.easeOut,
          reverseCurve: MeloaMotion.easeIn,
        ),
        child: child,
      );
    },
  );
}
