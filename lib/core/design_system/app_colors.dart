import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  // Porcelain Light
  static const Color lightCanvas = Color(0xFFF4F4F6);
  static const Color lightAmbientPrimary = Color(0x5CD4D9E2);
  static const Color lightAmbientSecondary = Color(0x52E8E1DA);
  static const Color lightGlassTop = Color(0xC7FFFFFF);
  static const Color lightGlassBottom = Color(0x7AFFFFFF);
  static const Color lightGlassElevatedTop = Color(0xE0FFFFFF);
  static const Color lightGlassElevatedBottom = Color(0xA6FFFFFF);
  static const Color lightSpecularHighlight = Color(0xF2FFFFFF);
  static const Color lightHairlineBorder = Color(0x14111113);
  static const Color lightTextPrimary = Color(0xFF111113);
  static const Color lightTextSecondary = Color(0xFF6E6E73);
  static const Color lightTextTertiary = Color(0xFF8E8E93);
  static const Color lightCtaBackground = Color(0xFF111113);
  static const Color lightCtaForeground = Color(0xFFF5F5F7);
  static const Color lightSubtleFill = Color(0x0D111113);
  static const Color lightDivider = Color(0x14111113);
  static const Color lightTrackNeutral = Color(0x1F111113);
  static const Color lightVermilion = Color(0xFFE03126);
  static const Color lightVermilionTint = Color(0x1AE03126);
  static const Color lightVermilionText = Color(0xFFC92A20);
  static const Color lightAmber = Color(0xFFD9820B);
  static const Color lightAmberTint = Color(0x1CD9820B);
  static const Color lightAmberText = Color(0xFFA66206);
  static const Color lightSage = Color(0xFF1E8E5A);
  static const Color lightSageTint = Color(0x1A1E8E5A);
  static const Color lightSageText = Color(0xFF187248);

  // Obsidian Dark
  static const Color darkCanvas = Color(0xFF0A0A0C);
  static const Color darkAmbientPrimary = Color(0x473E414A);
  static const Color darkAmbientSecondary = Color(0x3D342F2C);
  static const Color darkGlassTop = Color(0x18FFFFFF);
  static const Color darkGlassBottom = Color(0x08FFFFFF);
  static const Color darkGlassElevatedTop = Color(0x26FFFFFF);
  static const Color darkGlassElevatedBottom = Color(0x12FFFFFF);
  static const Color darkSpecularHighlight = Color(0x33FFFFFF);
  static const Color darkHairlineBorder = Color(0x17FFFFFF);
  static const Color darkTextPrimary = Color(0xFFF5F5F7);
  static const Color darkTextSecondary = Color(0xFF8E8E93);
  static const Color darkTextTertiary = Color(0xFF636366);
  static const Color darkCtaBackground = Color(0xFFF5F5F7);
  static const Color darkCtaForeground = Color(0xFF0A0A0C);
  static const Color darkSubtleFill = Color(0x14FFFFFF);
  static const Color darkDivider = Color(0x1AFFFFFF);
  static const Color darkTrackNeutral = Color(0x24FFFFFF);
  static const Color darkVermilion = Color(0xFFFF453A);
  static const Color darkVermilionTint = Color(0x29FF453A);
  static const Color darkVermilionText = Color(0xFFFF6961);
  static const Color darkAmber = Color(0xFFFF9F0A);
  static const Color darkAmberTint = Color(0x29FF9F0A);
  static const Color darkAmberText = Color(0xFFFFB340);
  static const Color darkSage = Color(0xFF30D158);
  static const Color darkSageTint = Color(0x2630D158);
  static const Color darkSageText = Color(0xFF4CD964);

  // Camera Confessional Viewfinder (always optical dark)
  static const Color viewfinderSurface = Color(0xFF0E0F12);
  static const Color viewfinderScrimTop = Color(0x990A0A0C);
  static const Color viewfinderScrimBottom = Color(0xCC0A0A0C);
  static const Color viewfinderGlassTop = Color(0x5216171C);
  static const Color viewfinderGlassBottom = Color(0x38111216);
  static const Color transparent = Color(0x00000000);
}

@immutable
final class AppPalette extends ThemeExtension<AppPalette> {
  final Color canvas;
  final Color ambientPrimary;
  final Color ambientSecondary;
  final Color glassTop;
  final Color glassBottom;
  final Color glassElevatedTop;
  final Color glassElevatedBottom;
  final Color specularHighlight;
  final Color hairlineBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color ctaBackground;
  final Color ctaForeground;
  final Color subtleFill;
  final Color divider;
  final Color trackNeutral;
  final Color vermilionRec;
  final Color vermilionTint;
  final Color vermilionText;
  final Color amberWarning;
  final Color amberTint;
  final Color amberText;
  final Color sageSuccess;
  final Color sageTint;
  final Color sageText;

  const AppPalette({
    required this.canvas,
    required this.ambientPrimary,
    required this.ambientSecondary,
    required this.glassTop,
    required this.glassBottom,
    required this.glassElevatedTop,
    required this.glassElevatedBottom,
    required this.specularHighlight,
    required this.hairlineBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.ctaBackground,
    required this.ctaForeground,
    required this.subtleFill,
    required this.divider,
    required this.trackNeutral,
    required this.vermilionRec,
    required this.vermilionTint,
    required this.vermilionText,
    required this.amberWarning,
    required this.amberTint,
    required this.amberText,
    required this.sageSuccess,
    required this.sageTint,
    required this.sageText,
  });

  static const AppPalette light = AppPalette(
    canvas: AppColors.lightCanvas,
    ambientPrimary: AppColors.lightAmbientPrimary,
    ambientSecondary: AppColors.lightAmbientSecondary,
    glassTop: AppColors.lightGlassTop,
    glassBottom: AppColors.lightGlassBottom,
    glassElevatedTop: AppColors.lightGlassElevatedTop,
    glassElevatedBottom: AppColors.lightGlassElevatedBottom,
    specularHighlight: AppColors.lightSpecularHighlight,
    hairlineBorder: AppColors.lightHairlineBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    ctaBackground: AppColors.lightCtaBackground,
    ctaForeground: AppColors.lightCtaForeground,
    subtleFill: AppColors.lightSubtleFill,
    divider: AppColors.lightDivider,
    trackNeutral: AppColors.lightTrackNeutral,
    vermilionRec: AppColors.lightVermilion,
    vermilionTint: AppColors.lightVermilionTint,
    vermilionText: AppColors.lightVermilionText,
    amberWarning: AppColors.lightAmber,
    amberTint: AppColors.lightAmberTint,
    amberText: AppColors.lightAmberText,
    sageSuccess: AppColors.lightSage,
    sageTint: AppColors.lightSageTint,
    sageText: AppColors.lightSageText,
  );

  static const AppPalette dark = AppPalette(
    canvas: AppColors.darkCanvas,
    ambientPrimary: AppColors.darkAmbientPrimary,
    ambientSecondary: AppColors.darkAmbientSecondary,
    glassTop: AppColors.darkGlassTop,
    glassBottom: AppColors.darkGlassBottom,
    glassElevatedTop: AppColors.darkGlassElevatedTop,
    glassElevatedBottom: AppColors.darkGlassElevatedBottom,
    specularHighlight: AppColors.darkSpecularHighlight,
    hairlineBorder: AppColors.darkHairlineBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    ctaBackground: AppColors.darkCtaBackground,
    ctaForeground: AppColors.darkCtaForeground,
    subtleFill: AppColors.darkSubtleFill,
    divider: AppColors.darkDivider,
    trackNeutral: AppColors.darkTrackNeutral,
    vermilionRec: AppColors.darkVermilion,
    vermilionTint: AppColors.darkVermilionTint,
    vermilionText: AppColors.darkVermilionText,
    amberWarning: AppColors.darkAmber,
    amberTint: AppColors.darkAmberTint,
    amberText: AppColors.darkAmberText,
    sageSuccess: AppColors.darkSage,
    sageTint: AppColors.darkSageTint,
    sageText: AppColors.darkSageText,
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? ambientPrimary,
    Color? ambientSecondary,
    Color? glassTop,
    Color? glassBottom,
    Color? glassElevatedTop,
    Color? glassElevatedBottom,
    Color? specularHighlight,
    Color? hairlineBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? ctaBackground,
    Color? ctaForeground,
    Color? subtleFill,
    Color? divider,
    Color? trackNeutral,
    Color? vermilionRec,
    Color? vermilionTint,
    Color? vermilionText,
    Color? amberWarning,
    Color? amberTint,
    Color? amberText,
    Color? sageSuccess,
    Color? sageTint,
    Color? sageText,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      ambientPrimary: ambientPrimary ?? this.ambientPrimary,
      ambientSecondary: ambientSecondary ?? this.ambientSecondary,
      glassTop: glassTop ?? this.glassTop,
      glassBottom: glassBottom ?? this.glassBottom,
      glassElevatedTop: glassElevatedTop ?? this.glassElevatedTop,
      glassElevatedBottom: glassElevatedBottom ?? this.glassElevatedBottom,
      specularHighlight: specularHighlight ?? this.specularHighlight,
      hairlineBorder: hairlineBorder ?? this.hairlineBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      ctaBackground: ctaBackground ?? this.ctaBackground,
      ctaForeground: ctaForeground ?? this.ctaForeground,
      subtleFill: subtleFill ?? this.subtleFill,
      divider: divider ?? this.divider,
      trackNeutral: trackNeutral ?? this.trackNeutral,
      vermilionRec: vermilionRec ?? this.vermilionRec,
      vermilionTint: vermilionTint ?? this.vermilionTint,
      vermilionText: vermilionText ?? this.vermilionText,
      amberWarning: amberWarning ?? this.amberWarning,
      amberTint: amberTint ?? this.amberTint,
      amberText: amberText ?? this.amberText,
      sageSuccess: sageSuccess ?? this.sageSuccess,
      sageTint: sageTint ?? this.sageTint,
      sageText: sageText ?? this.sageText,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      ambientPrimary:
          Color.lerp(ambientPrimary, other.ambientPrimary, t) ?? ambientPrimary,
      ambientSecondary:
          Color.lerp(ambientSecondary, other.ambientSecondary, t) ??
          ambientSecondary,
      glassTop: Color.lerp(glassTop, other.glassTop, t) ?? glassTop,
      glassBottom: Color.lerp(glassBottom, other.glassBottom, t) ?? glassBottom,
      glassElevatedTop:
          Color.lerp(glassElevatedTop, other.glassElevatedTop, t) ??
          glassElevatedTop,
      glassElevatedBottom:
          Color.lerp(glassElevatedBottom, other.glassElevatedBottom, t) ??
          glassElevatedBottom,
      specularHighlight:
          Color.lerp(specularHighlight, other.specularHighlight, t) ??
          specularHighlight,
      hairlineBorder:
          Color.lerp(hairlineBorder, other.hairlineBorder, t) ?? hairlineBorder,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textTertiary:
          Color.lerp(textTertiary, other.textTertiary, t) ?? textTertiary,
      ctaBackground:
          Color.lerp(ctaBackground, other.ctaBackground, t) ?? ctaBackground,
      ctaForeground:
          Color.lerp(ctaForeground, other.ctaForeground, t) ?? ctaForeground,
      subtleFill: Color.lerp(subtleFill, other.subtleFill, t) ?? subtleFill,
      divider: Color.lerp(divider, other.divider, t) ?? divider,
      trackNeutral:
          Color.lerp(trackNeutral, other.trackNeutral, t) ?? trackNeutral,
      vermilionRec:
          Color.lerp(vermilionRec, other.vermilionRec, t) ?? vermilionRec,
      vermilionTint:
          Color.lerp(vermilionTint, other.vermilionTint, t) ?? vermilionTint,
      vermilionText:
          Color.lerp(vermilionText, other.vermilionText, t) ?? vermilionText,
      amberWarning:
          Color.lerp(amberWarning, other.amberWarning, t) ?? amberWarning,
      amberTint: Color.lerp(amberTint, other.amberTint, t) ?? amberTint,
      amberText: Color.lerp(amberText, other.amberText, t) ?? amberText,
      sageSuccess: Color.lerp(sageSuccess, other.sageSuccess, t) ?? sageSuccess,
      sageTint: Color.lerp(sageTint, other.sageTint, t) ?? sageTint,
      sageText: Color.lerp(sageText, other.sageText, t) ?? sageText,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
