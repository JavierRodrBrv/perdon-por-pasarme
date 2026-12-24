import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_text_styles.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/app_brand_logo.dart';

/// Branded 3-act animated splash screen for Perdón por pasarme (Kesta choreography):
/// 1. Unified Obsidian `#0A0A0C` canvas + subtle Vermilion optical radial glow +
///    stroke-draw of the Obturador Sellado ring & central REC dot pop-in.
/// 2. Smooth upward lift of the logo + `PERDÓN POR PASARME` wordmark reveal in
///    Plus Jakarta Sans with tightening letter-spacing.
/// 3. Cinematic zoom-out & fade-through directly onto the already-hydrated app.
final class PerdonAnimatedSplashOverlay extends StatefulWidget {
  final VoidCallback onFinished;

  const PerdonAnimatedSplashOverlay({
    required this.onFinished,
    super.key,
  });

  @override
  State<PerdonAnimatedSplashOverlay> createState() =>
      _PerdonAnimatedSplashOverlayState();
}

final class _PerdonAnimatedSplashOverlayState
    extends State<PerdonAnimatedSplashOverlay>
    with SingleTickerProviderStateMixin {
  static const Duration _totalDuration = Duration(milliseconds: 2050);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _totalDuration,
    );
    _controller.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        widget.onFinished();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _interval(double t, double start, double end) {
    if (t <= start) {
      return 0.0;
    }
    if (t >= end) {
      return 1.0;
    }
    return Curves.easeOutCubic.transform((t - start) / (end - start));
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final double t = _controller.value;

          // Act 1: Ambient optical glow + Obturador Sellado vector draw
          final double glowIn = _interval(t, 0.0, 0.36);
          final double ringProgress = _interval(t, 0.04, 0.40);
          final double recIn = _interval(t, 0.24, 0.46);
          final double recScale = recIn == 0.0
              ? 0.0
              : (recIn < 0.7
                    ? (recIn / 0.7) * 1.12
                    : 1.12 - ((recIn - 0.7) / 0.3) * 0.12);

          // Act 2: Lift logo & reveal wordmark with tightening letter-spacing
          final double lift = _interval(t, 0.40, 0.64);
          final double wordIn = _interval(t, 0.42, 0.66);

          // Act 3: Cinematic fade-through & subtle zoom-out
          final double exit = _interval(t, 0.78, 1.0);
          final double bgOpacity = (1.0 - exit).clamp(0.0, 1.0);
          final double contentOpacity = (1.0 - exit).clamp(0.0, 1.0);
          final double logoScale =
              0.92 +
              (0.08 * _interval(t, 0.0, 0.36)) -
              (0.05 * lift) +
              (0.16 * exit);
          final double logoOffsetY = 14.0 - (24.0 * lift) - (8.0 * exit);
          final double wordSpacing = 9.0 - (5.4 * wordIn) + (1.6 * exit);
          final double wordOffsetY = 12.0 * (1.0 - wordIn) - (6.0 * exit);
          final double glowOpacity = (glowIn * (1.0 - exit) * 0.85).clamp(
            0.0,
            1.0,
          );

          return IgnorePointer(
            ignoring: exit > 0.5,
            child: Opacity(
              opacity: bgOpacity,
              child: ColoredBox(
                color: AppColors.darkCanvas,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      // Ambient Vermilion / Optical radial glow
                      Opacity(
                        opacity: glowOpacity,
                        child: Transform.scale(
                          scale: 0.65 + (0.45 * glowIn) + (0.25 * exit),
                          child: Container(
                            width: 240.0,
                            height: 240.0,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: <Color>[
                                  Color(0x3DFF453A),
                                  Color(0x14E03126),
                                  Color(0x000A0A0C),
                                ],
                                stops: <double>[0.0, 0.46, 0.76],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Logo + Wordmark column
                      Opacity(
                        opacity: contentOpacity,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Transform.translate(
                              offset: Offset(0.0, logoOffsetY),
                              child: Transform.scale(
                                scale: logoScale,
                                child: AppBrandLogo(
                                  size: 108.0,
                                  forceDark: true,
                                  ringProgress: ringProgress,
                                  recScale: recScale,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10.0),
                            Opacity(
                              opacity: wordIn,
                              child: Transform.translate(
                                offset: Offset(0.0, wordOffsetY),
                                child: Text(
                                  'PERDÓN POR PASARME',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    color: AppColors.darkTextPrimary,
                                    fontSize: 16.0,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: wordSpacing,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
