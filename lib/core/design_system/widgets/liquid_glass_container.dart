import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';

final class LiquidGlassContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final double blurSigma;
  final bool elevated;
  final bool forceDarkOptical;
  final VoidCallback? onTap;

  const LiquidGlassContainer({
    required this.child,
    this.padding,
    this.borderRadius = AppTokens.radiusLg,
    this.blurSigma = AppTokens.blurSigma,
    this.elevated = false,
    this.forceDarkOptical = false,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final palette = forceDarkOptical ? AppPalette.dark : context.palette;
    final topColor = forceDarkOptical
        ? AppColors.viewfinderGlassTop
        : (elevated ? palette.glassElevatedTop : palette.glassTop);
    final bottomColor = forceDarkOptical
        ? AppColors.viewfinderGlassBottom
        : (elevated ? palette.glassElevatedBottom : palette.glassBottom);
    final radius = BorderRadius.circular(borderRadius);

    final content = Padding(
      padding: padding ?? const EdgeInsets.all(AppTokens.space16),
      child: child,
    );

    final interactiveContent = onTap == null
        ? content
        : Material(
            color: AppColors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              splashColor: palette.subtleFill,
              highlightColor: palette.subtleFill,
              child: content,
            ),
          );

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: CustomPaint(
            foregroundPainter: _SpecularRimPainter(
              radius: borderRadius,
              specularColor: palette.specularHighlight,
              hairlineColor: palette.hairlineBorder,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [topColor, bottomColor],
                ),
              ),
              child: interactiveContent,
            ),
          ),
        ),
      ),
    );
  }
}

final class _SpecularRimPainter extends CustomPainter {
  final double radius;
  final Color specularColor;
  final Color hairlineColor;

  const _SpecularRimPainter({
    required this.radius,
    required this.specularColor,
    required this.hairlineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(AppTokens.specularBorderWidth * 0.5),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppTokens.specularBorderWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [specularColor, hairlineColor, hairlineColor],
        stops: const [0.0, 0.35, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_SpecularRimPainter oldDelegate) {
    return oldDelegate.radius != radius ||
        oldDelegate.specularColor != specularColor ||
        oldDelegate.hairlineColor != hairlineColor;
  }
}
