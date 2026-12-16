import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';

/// Zed / Linear 风格的极简纯色双阶折带 "M" 矢量品牌标识, 随明暗模式自适应高对比前景色
class MeloaBrandMark extends StatelessWidget {
  const MeloaBrandMark({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MeloaBrandPainter(
          primary: tokens.textPrimary,
          secondary: tokens.textPrimary.withValues(alpha: 0.42),
        ),
      ),
    );
  }
}

class _MeloaBrandPainter extends CustomPainter {
  const _MeloaBrandPainter({required this.primary, required this.secondary});

  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 24;

    // 左立柱与右下折带 (银灰次阶层)
    final backPath = Path()
      ..moveTo(3.5 * sx, 19.5 * sy)
      ..lineTo(3.5 * sx, 4.5 * sy)
      ..lineTo(7.4 * sx, 4.5 * sy)
      ..lineTo(14.0 * sx, 14.2 * sy)
      ..lineTo(12.0 * sx, 17.2 * sy)
      ..lineTo(7.2 * sx, 10.2 * sy)
      ..lineTo(7.2 * sx, 19.5 * sy)
      ..close();

    canvas.drawPath(backPath, Paint()..color = secondary);

    // 右立柱与交叠折面 (高对比前景层)
    final frontPath = Path()
      ..moveTo(20.5 * sx, 19.5 * sy)
      ..lineTo(16.8 * sx, 19.5 * sy)
      ..lineTo(16.8 * sx, 10.2 * sy)
      ..lineTo(12.0 * sx, 17.2 * sy)
      ..lineTo(10.0 * sx, 14.2 * sy)
      ..lineTo(16.6 * sx, 4.5 * sy)
      ..lineTo(20.5 * sx, 4.5 * sy)
      ..close();

    canvas.drawPath(frontPath, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(_MeloaBrandPainter oldDelegate) {
    return oldDelegate.primary != primary || oldDelegate.secondary != secondary;
  }
}
