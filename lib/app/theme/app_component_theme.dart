import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_shadow.dart';
import 'app_spacing.dart';

abstract final class AppComponentTheme {
  static AppBarTheme appBar(ColorScheme colors, TextTheme textTheme) =>
      AppBarTheme(
        elevation: AppShadow.elevationNone,
        scrolledUnderElevation: AppShadow.elevationNone,
        backgroundColor: colors.app.surfaceBase,
        foregroundColor: colors.app.textPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      );

  static CardThemeData card(ColorScheme colors) => CardThemeData(
    elevation: AppShadow.elevationCard,
    color: colors.app.surfaceRaised,
    surfaceTintColor: Colors.transparent,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card),
      side: BorderSide(color: colors.app.borderSubtle),
    ),
  );

  static FilledButtonThemeData filledButton(TextTheme textTheme) =>
      FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      );

  static OutlinedButtonThemeData outlinedButton(
    ColorScheme colors,
    TextTheme textTheme,
  ) => OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space5),
      side: BorderSide(color: colors.app.borderSubtle),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      textStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  static TextButtonThemeData textButton(TextTheme textTheme) =>
      TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  static InputDecorationTheme input(ColorScheme colors) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.medium),
      borderSide: BorderSide(color: colors.app.borderSubtle),
    );
    return InputDecorationTheme(
      filled: true,
      fillColor: colors.app.surfaceRaised,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: 18,
      ),
      border: border,
      enabledBorder: border,
      disabledBorder: border.copyWith(
        borderSide: BorderSide(color: colors.app.disabledSurface),
      ),
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: colors.app.focus, width: 2),
      ),
      errorBorder: border.copyWith(borderSide: BorderSide(color: colors.error)),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: colors.error, width: 2),
      ),
    );
  }

  static ChipThemeData chip(ColorScheme colors, TextTheme textTheme) =>
      ChipThemeData(
        backgroundColor: colors.app.surfaceSubtle,
        selectedColor: colors.primaryContainer,
        disabledColor: colors.app.disabledSurface,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium,
      );

  static DialogThemeData dialog(ColorScheme colors, TextTheme textTheme) =>
      DialogThemeData(
        elevation: AppShadow.elevationDialog,
        backgroundColor: colors.app.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
      );

  static BottomSheetThemeData bottomSheet(ColorScheme colors) =>
      BottomSheetThemeData(
        elevation: AppShadow.elevationFloating,
        modalElevation: AppShadow.elevationDialog,
        backgroundColor: colors.app.surfaceRaised,
        modalBackgroundColor: colors.app.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.modal),
          ),
        ),
      );

  static NavigationBarThemeData navigationBar(
    ColorScheme colors,
    TextTheme textTheme,
  ) => NavigationBarThemeData(
    elevation: AppShadow.elevationFloating,
    backgroundColor: colors.app.surfaceRaised,
    surfaceTintColor: Colors.transparent,
    indicatorColor: colors.primaryContainer,
    height: 72,
    labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
  );

  static NavigationRailThemeData navigationRail(
    ColorScheme colors,
    TextTheme textTheme,
  ) => NavigationRailThemeData(
    elevation: AppShadow.elevationNone,
    backgroundColor: colors.app.surfaceRaised,
    indicatorColor: colors.primaryContainer,
    selectedLabelTextStyle: textTheme.labelMedium,
    unselectedLabelTextStyle: textTheme.labelMedium,
  );

  static SnackBarThemeData snackBar(ColorScheme colors) => SnackBarThemeData(
    elevation: AppShadow.elevationFloating,
    behavior: SnackBarBehavior.floating,
    backgroundColor: colors.inverseSurface,
    contentTextStyle: TextStyle(color: colors.onInverseSurface),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.medium),
    ),
  );

  static IconButtonThemeData iconButton() => IconButtonThemeData(
    style: IconButton.styleFrom(
      minimumSize: const Size.square(48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
    ),
  );
}
