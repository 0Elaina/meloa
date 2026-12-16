import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';

/// VS Code / Zed 风格的几何折带 "M" 矢量品牌标识, 自动适配当前主题配色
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
          accent: tokens.accent,
          secondary: tokens.secondaryAccent,
        ),
      ),
    );
  }
}

class _MeloaBrandPainter extends CustomPainter {
  const _MeloaBrandPainter({required this.accent, required this.secondary});

  final Color accent;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 24;

    // 左立柱与右下折带 (底层)
    final backPath = Path()
      ..moveTo(3.5 * sx, 19.5 * sy)
      ..lineTo(3.5 * sx, 4.5 * sy)
      ..lineTo(7.4 * sx, 4.5 * sy)
      ..lineTo(14.0 * sx, 14.2 * sy)
      ..lineTo(12.0 * sx, 17.2 * sy)
      ..lineTo(7.2 * sx, 10.2 * sy)
      ..lineTo(7.2 * sx, 19.5 * sy)
      ..close();

    final backPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [secondary, accent.withValues(alpha: 0.82)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(backPath, backPaint);

    // 右立柱与交叠折面 (前景高对比层)
    final frontPath = Path()
      ..moveTo(20.5 * sx, 19.5 * sy)
      ..lineTo(16.8 * sx, 19.5 * sy)
      ..lineTo(16.8 * sx, 10.2 * sy)
      ..lineTo(12.0 * sx, 17.2 * sy)
      ..lineTo(10.0 * sx, 14.2 * sy)
      ..lineTo(16.6 * sx, 4.5 * sy)
      ..lineTo(20.5 * sx, 4.5 * sy)
      ..close();

    final frontPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [accent, secondary],
      ).createShader(Offset.zero & size);
    canvas.drawPath(frontPath, frontPaint);
  }

  @override
  bool shouldRepaint(_MeloaBrandPainter oldDelegate) {
    return oldDelegate.accent != accent || oldDelegate.secondary != secondary;
  }
}
