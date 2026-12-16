import 'package:flutter/material.dart';
import 'package:meloa/app/theme/meloa_motion.dart';
import 'package:meloa/app/theme/meloa_theme_tokens.dart';

/// 侧栏方位枚举, 供开关图标与可拖拽面板复用
enum SidePanelSide { left, right }

/// 标题栏左右侧栏切换按钮, 展开态实心填充对应侧栏区域, 收起态空心线框
class SidebarToggleButton extends StatefulWidget {
  const SidebarToggleButton({
    super.key,
    required this.side,
    required this.isOpen,
    required this.tooltip,
    required this.onPressed,
  });

  final SidePanelSide side;
  final bool isOpen;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<SidebarToggleButton> createState() => _SidebarToggleButtonState();
}

class _SidebarToggleButtonState extends State<SidebarToggleButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.meloaTokens;
    final strokeColor = widget.isOpen || _hovered
        ? tokens.textPrimary
        : tokens.textSecondary;

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: MeloaMotion.fast,
            curve: MeloaMotion.easeOut,
            width: 28,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hovered
                  ? tokens.surfaceHover
                  : widget.isOpen
                  ? tokens.surfaceHover.withValues(alpha: 0.45)
                  : Colors.transparent,
              borderRadius: MeloaRadius.chip,
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: widget.isOpen ? 1.0 : 0.0),
              duration: MeloaMotion.fast,
              curve: MeloaMotion.easeOut,
              builder: (_, fillProgress, _) => CustomPaint(
                size: const Size(16, 13.5),
                painter: _SidebarIconPainter(
                  side: widget.side,
                  color: strokeColor,
                  fillProgress: fillProgress,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarIconPainter extends CustomPainter {
  const _SidebarIconPainter({
    required this.side,
    required this.color,
    required this.fillProgress,
  });

  final SidePanelSide side;
  final Color color;
  final double fillProgress;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(3.2);
    final rect = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(rect.deflate(0.75), radius);
    final dividerX = side == SidePanelSide.left
        ? size.width * 0.37
        : size.width * 0.63;

    if (fillProgress > 0.01) {
      canvas.save();
      canvas.clipRRect(outer);
      final paneRect = side == SidePanelSide.left
          ? Rect.fromLTWH(0, 0, dividerX, size.height)
          : Rect.fromLTWH(dividerX, 0, size.width - dividerX, size.height);
      final fillPaint = Paint()
        ..color = color.withValues(alpha: 0.85 * fillProgress)
        ..style = PaintingStyle.fill;
      canvas.drawRect(paneRect, fillPaint);
      canvas.restore();
    }

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35;

    canvas.drawRRect(outer, strokePaint);
    canvas.drawLine(
      Offset(dividerX, 0.75),
      Offset(dividerX, size.height - 0.75),
      strokePaint,
    );
  }

  @override
  bool shouldRepaint(_SidebarIconPainter oldDelegate) {
    return oldDelegate.side != side ||
        oldDelegate.color != color ||
        oldDelegate.fillProgress != fillProgress;
  }
}
