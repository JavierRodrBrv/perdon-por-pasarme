import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';

/// Vector brand mark ("Obturador Sellado") for Perdón por pasarme:
/// an open optical shutter/chronometer ring with a central Vermilion REC dot.
final class AppBrandLogo extends StatelessWidget {
  final double size;
  final bool? forceDark;
  final double ringProgress;
  final double recScale;

  const AppBrandLogo({
    super.key,
    this.size = 64.0,
    this.forceDark,
    this.ringProgress = 1.0,
    this.recScale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        forceDark ?? (Theme.of(context).brightness == Brightness.dark);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ObturadorSelladoPainter(
          strokeColor: isDark
              ? AppColors.darkTextPrimary
              : AppColors.lightTextPrimary,
          glassFillColor: isDark
              ? AppColors.darkSubtleFill
              : AppColors.lightSubtleFill,
          recColor: isDark ? AppColors.darkVermilion : AppColors.lightVermilion,
          ringProgress: ringProgress.clamp(0.0, 1.0),
          recScale: recScale.clamp(0.0, 1.2),
        ),
      ),
    );
  }
}

final class _ObturadorSelladoPainter extends CustomPainter {
  final Color strokeColor;
  final Color glassFillColor;
  final Color recColor;
  final double ringProgress;
  final double recScale;

  const _ObturadorSelladoPainter({
    required this.strokeColor,
    required this.glassFillColor,
    required this.recColor,
    required this.ringProgress,
    required this.recScale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final minSide = math.min(size.width, size.height);
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final scale = minSide / 64.0;

    // Subtle optical inner lens fill
    final fillPaint = Paint()
      ..color = glassFillColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 22.0 * scale, fillPaint);

    // Open optical shutter/chronometer ring (300 deg sweep starting at 12 o'clock)
    if (ringProgress > 0.0) {
      const startAngle = -math.pi / 2.0;
      const fullSweep = (5.0 * math.pi) / 3.0; // 300 degrees
      final radius = 21.0 * scale;
      final arcRect = Rect.fromCircle(center: center, radius: radius);

      final ringPaint = Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2 * scale
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        arcRect,
        startAngle,
        fullSweep * ringProgress,
        false,
        ringPaint,
      );

      // Top 12 o'clock precision tick
      final tickPaint = Paint()
        ..color = strokeColor.withValues(alpha: ringProgress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6 * scale
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(center.dx, center.dy - 21.0 * scale),
        Offset(center.dx, center.dy - 15.0 * scale),
        tickPaint,
      );
    }

    // Surgical Vermilion REC dot
    if (recScale > 0.0) {
      final recPaint = Paint()
        ..color = recColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, 6.8 * scale * recScale, recPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ObturadorSelladoPainter oldDelegate) {
    return oldDelegate.strokeColor != strokeColor ||
        oldDelegate.glassFillColor != glassFillColor ||
        oldDelegate.recColor != recColor ||
        oldDelegate.ringProgress != ringProgress ||
        oldDelegate.recScale != recScale;
  }
}
