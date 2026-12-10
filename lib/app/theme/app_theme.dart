import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;

import 'app_colors.dart';
import 'app_component_theme.dart';
import 'app_page_transitions.dart';
import 'app_typography.dart';
import 'proto_tokens.dart';

abstract final class AppTheme {
  static const primary = AppPalette.brandPrimary;
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final semanticColors = brightness == Brightness.light
        ? AppColors.light
        : AppColors.dark;
    final protoTokens = brightness == Brightness.light
        ? ProtoTokens.light
        : ProtoTokens.dark;
    final generatedScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    );
    final scheme = generatedScheme.copyWith(
      primary: brightness == Brightness.light
          ? AppPalette.brandPrimary
          : AppPalette.brandLight,
      onPrimary: brightness == Brightness.light
          ? AppPalette.white
          : AppPalette.neutral950,
      secondary: AppPalette.brandAccent,
      onSecondary: AppPalette.neutral950,
      surface: semanticColors.surfaceRaised,
      onSurface: semanticColors.textPrimary,
      onSurfaceVariant: semanticColors.textSecondary,
      outline: semanticColors.borderSubtle,
      outlineVariant: semanticColors.borderSubtle,
      error: brightness == Brightness.light
          ? AppPalette.error700
          : const Color(0xFFF87171),
    );
    final textTheme = AppTypography.textTheme(scheme);
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      // 批 7 定：全局字体切为原型字体 Noto Sans SC（08 唯一字体）。
      // 缺字时走 fontFamilyFallback（真机回退系统 CJK 字体可读）；
      // 282 处显式 ProtoTokens.fontFamily 保持不动（与全局一致，无冲突）。
      fontFamily: ProtoTokens.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      scaffoldBackgroundColor: semanticColors.surfaceBase,
      extensions: [semanticColors, protoTokens],
    );
    return base.copyWith(
      appBarTheme: AppComponentTheme.appBar(scheme, textTheme),
      cardTheme: AppComponentTheme.card(scheme),
      filledButtonTheme: AppComponentTheme.filledButton(textTheme),
      outlinedButtonTheme: AppComponentTheme.outlinedButton(scheme, textTheme),
      textButtonTheme: AppComponentTheme.textButton(textTheme),
      inputDecorationTheme: AppComponentTheme.input(scheme),
      chipTheme: AppComponentTheme.chip(scheme, textTheme),
      dialogTheme: AppComponentTheme.dialog(scheme, textTheme),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppPageTransitionsBuilder(),
          TargetPlatform.windows: AppPageTransitionsBuilder(),
          TargetPlatform.linux: AppPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      bottomSheetTheme: AppComponentTheme.bottomSheet(scheme),
      navigationBarTheme: AppComponentTheme.navigationBar(scheme, textTheme),
      navigationRailTheme: AppComponentTheme.navigationRail(scheme, textTheme),
      snackBarTheme: AppComponentTheme.snackBar(scheme),
      iconButtonTheme: AppComponentTheme.iconButton(),
    );
  }
}
