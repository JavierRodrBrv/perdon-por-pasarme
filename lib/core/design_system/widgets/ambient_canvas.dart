import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';

final class AmbientCanvas extends StatelessWidget {
  final Widget child;

  const AmbientCanvas({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ColoredBox(
      color: palette.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _AmbientLightPainter(
                  primary: palette.ambientPrimary,
                  secondary: palette.ambientSecondary,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

final class _AmbientLightPainter extends CustomPainter {
  final Color primary;
  final Color secondary;

  const _AmbientLightPainter({
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final topRightCenter = Offset(size.width * 0.86, size.height * 0.08);
    final topRightRadius = size.shortestSide * 0.72;
    final topPaint = Paint()
      ..shader = RadialGradient(
        colors: [primary, AppColors.transparent],
      ).createShader(
        Rect.fromCircle(center: topRightCenter, radius: topRightRadius),
      );
    canvas.drawCircle(topRightCenter, topRightRadius, topPaint);

    final bottomLeftCenter = Offset(size.width * 0.14, size.height * 0.86);
    final bottomLeftRadius = size.shortestSide * 0.68;
    final bottomPaint = Paint()
      ..shader = RadialGradient(
        colors: [secondary, AppColors.transparent],
      ).createShader(
        Rect.fromCircle(center: bottomLeftCenter, radius: bottomLeftRadius),
      );
    canvas.drawCircle(bottomLeftCenter, bottomLeftRadius, bottomPaint);
  }

  @override
  bool shouldRepaint(_AmbientLightPainter oldDelegate) {
    return oldDelegate.primary != primary || oldDelegate.secondary != secondary;
  }
}
