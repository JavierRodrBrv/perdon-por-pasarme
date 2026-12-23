import 'package:material_ui/material_ui.dart';

abstract final class AppTextStyles {
  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextTheme buildTextTheme({
    required Color primary,
    required Color secondary,
  }) {
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 34.0,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.9,
        height: 1.12,
        color: primary,
      ),
      headlineMedium: TextStyle(
        fontSize: 24.0,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        height: 1.2,
        color: primary,
      ),
      titleLarge: TextStyle(
        fontSize: 19.0,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.26,
        color: primary,
      ),
      titleMedium: TextStyle(
        fontSize: 16.0,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.3,
        color: primary,
      ),
      bodyLarge: TextStyle(
        fontSize: 15.0,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.1,
        height: 1.45,
        color: primary,
      ),
      bodyMedium: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.0,
        height: 1.42,
        color: secondary,
      ),
      labelLarge: TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.2,
        color: primary,
      ),
      labelMedium: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        height: 1.2,
        color: secondary,
      ),
      labelSmall: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        height: 1.2,
        color: secondary,
      ),
    );
  }

  static TextStyle tabularHero(Color color) {
    return TextStyle(
      fontSize: 34.0,
      fontWeight: FontWeight.w600,
      letterSpacing: -1.0,
      height: 1.05,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle tabularCounter(Color color) {
    return TextStyle(
      fontSize: 22.0,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
      height: 1.15,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle tabularBody(Color color) {
    return TextStyle(
      fontSize: 14.0,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.25,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle tabularLabel(Color color) {
    return TextStyle(
      fontSize: 12.0,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.15,
      height: 1.2,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle recTimer(Color color) {
    return TextStyle(
      fontSize: 15.0,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      height: 1.1,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }
}
