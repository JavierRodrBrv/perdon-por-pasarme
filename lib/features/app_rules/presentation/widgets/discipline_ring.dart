import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_text_styles.dart';

final class DisciplineRing extends StatelessWidget {
  final double progress;
  final String centerValue;
  final String centerCaption;
  final Color activeColor;
  final double size;

  const DisciplineRing({
    required this.progress,
    required this.centerValue,
    required this.centerCaption,
    required this.activeColor,
    this.size = 116.0,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: progress.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          builder: (context, animatedProgress, child) {
            return CustomPaint(
              painter: _DisciplineRingPainter(
                progress: animatedProgress,
                trackColor: palette.trackNeutral,
                activeColor: activeColor,
              ),
              child: child,
            );
          },
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  centerValue,
                  style: AppTextStyles.tabularCounter(palette.textPrimary),
                ),
                Text(
                  centerCaption,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _DisciplineRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color activeColor;

  const _DisciplineRingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.0;
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final radius = (size.shortestSide - strokeWidth) / 2.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    canvas.drawArc(rect, 0.0, math.pi * 2.0, false, trackPaint);

    if (progress <= 0.0) {
      return;
    }

    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = activeColor;
    canvas.drawArc(
      rect,
      -math.pi / 2.0,
      math.pi * 2.0 * progress,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(_DisciplineRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.activeColor != activeColor;
  }
}
