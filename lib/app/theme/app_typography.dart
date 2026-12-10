import 'package:flutter/material.dart';

abstract final class AppTypography {
  static const fontFamilyFallback = [
    'Microsoft YaHei',
    'PingFang SC',
    'sans-serif',
  ];

  // Compact campus utility: prioritize scanning titles, dates and actions.
  // Define every Material role so native controls share the same hierarchy.
  static TextTheme textTheme(ColorScheme colors) => TextTheme(
    displayLarge: _style(26, 34, FontWeight.w700, colors.onSurface),
    displayMedium: _style(24, 32, FontWeight.w600, colors.onSurface),
    displaySmall: _style(22, 30, FontWeight.w600, colors.onSurface),
    headlineLarge: _style(20, 28, FontWeight.w600, colors.onSurface),
    headlineMedium: _style(18, 26, FontWeight.w600, colors.onSurface),
    headlineSmall: _style(17, 24, FontWeight.w600, colors.onSurface),
    titleLarge: _style(17, 24, FontWeight.w600, colors.onSurface),
    titleMedium: _style(15, 21, FontWeight.w600, colors.onSurface),
    titleSmall: _style(14, 20, FontWeight.w500, colors.onSurface),
    bodyLarge: _style(14, 22, FontWeight.w400, colors.onSurface),
    bodyMedium: _style(14, 20, FontWeight.w400, colors.onSurface),
    bodySmall: _style(13, 18, FontWeight.w400, colors.onSurfaceVariant),
    labelLarge: _style(13, 18, FontWeight.w500, colors.onSurface),
    labelMedium: _style(12, 16, FontWeight.w500, colors.onSurface),
    labelSmall: _style(11, 15, FontWeight.w500, colors.onSurfaceVariant),
  );

  static TextStyle _style(
    double size,
    double lineHeight,
    FontWeight weight,
    Color color,
  ) => TextStyle(
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    letterSpacing: 0,
    color: color,
  );
}
