import 'package:fingertip_pie/app/theme/app_colors.dart';
import 'package:fingertip_pie/app/theme/app_motion.dart';
import 'package:fingertip_pie/app/theme/app_radius.dart';
import 'package:fingertip_pie/app/theme/app_shadow.dart';
import 'package:fingertip_pie/app/theme/app_spacing.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/app/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('light and dark themes build with the correct brightness', (
    tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(theme: theme, home: const Scaffold()),
      );
      expect(theme.useMaterial3, isTrue);
    }

    expect(AppTheme.light.colorScheme.brightness, Brightness.light);
    expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
  });

  test('semantic colors and core typography are available', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final colors = theme.extension<AppColors>();
      expect(colors, isNotNull);
      expect(
        theme.colorScheme.activityRegistering,
        colors!.activityRegistering,
      );
      expect(theme.colorScheme.registrationStartingSoon, isNotNull);
      expect(theme.colorScheme.fullCapacity, isNotNull);
      expect(theme.colorScheme.registered, isNotNull);
      expect(theme.colorScheme.ongoing, isNotNull);
      expect(theme.colorScheme.finished, isNotNull);
      expect(theme.colorScheme.reviewing, isNotNull);
      expect(theme.colorScheme.disabled, isNotNull);

      expect(theme.textTheme.displayLarge, isNotNull);
      expect(theme.textTheme.displayMedium, isNotNull);
      expect(theme.textTheme.displaySmall, isNotNull);
      expect(theme.textTheme.headlineLarge, isNotNull);
      expect(theme.textTheme.headlineMedium, isNotNull);
      expect(theme.textTheme.headlineSmall, isNotNull);
      expect(theme.textTheme.titleLarge, isNotNull);
      expect(theme.textTheme.titleMedium, isNotNull);
      expect(theme.textTheme.titleSmall, isNotNull);
      expect(theme.textTheme.bodyLarge, isNotNull);
      expect(theme.textTheme.bodyMedium, isNotNull);
      expect(theme.textTheme.bodySmall, isNotNull);
      expect(theme.textTheme.labelMedium, isNotNull);
      expect(theme.textTheme.labelLarge, isNotNull);
      expect(theme.textTheme.labelSmall, isNotNull);
    }
  });

  test(
    'campus type scale defines all roles and preserves compact metadata',
    () {
      final textTheme = AppTypography.textTheme(AppTheme.light.colorScheme);
      expect(textTheme.displayLarge!.fontSize, 26);
      expect(textTheme.displayLarge!.height, closeTo(34 / 26, 0.0001));
      expect(textTheme.displayMedium!.fontSize, 24);
      expect(textTheme.displaySmall!.fontSize, 22);
      expect(textTheme.headlineLarge!.fontSize, 20);
      expect(textTheme.headlineMedium!.fontSize, 18);
      expect(textTheme.headlineSmall!.fontSize, 17);
      expect(textTheme.titleLarge!.fontSize, 17);
      expect(textTheme.titleMedium!.fontSize, 15);
      expect(textTheme.titleSmall!.fontSize, 14);
      expect(textTheme.bodyLarge!.fontSize, 14);
      expect(textTheme.bodyLarge!.height, closeTo(22 / 14, 0.0001));
      expect(textTheme.bodyMedium!.fontSize, 14);
      expect(textTheme.bodyMedium!.height, closeTo(20 / 14, 0.0001));
      expect(textTheme.bodySmall!.fontSize, 13);
      expect(textTheme.labelMedium!.fontSize, 12);
      expect(textTheme.labelSmall!.fontSize, 11);
      expect(textTheme.labelLarge!.fontSize, 13);
      expect(textTheme.titleMedium!.fontWeight, FontWeight.w600);
      expect(textTheme.titleLarge!.fontWeight, FontWeight.w600);
      expect(textTheme.bodyMedium!.letterSpacing, 0);
    },
  );

  test('foundation token values match the design system', () {
    expect(
      [
        AppSpacing.space0,
        AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space3,
        AppSpacing.space4,
        AppSpacing.space5,
        AppSpacing.space6,
        AppSpacing.space8,
        AppSpacing.space10,
        AppSpacing.space12,
        AppSpacing.space16,
      ],
      [0, 4, 8, 12, 16, 20, 24, 32, 40, 48, 64],
    );
    expect(
      [
        AppRadius.small,
        AppRadius.medium,
        AppRadius.large,
        AppRadius.card,
        AppRadius.button,
        AppRadius.modal,
        AppRadius.pill,
      ],
      [8, 12, 16, 14, 10, 24, 999],
    );
    expect(AppShadow.elevationNone, 0);
    expect(AppShadow.elevationCard, 0);
    expect(AppShadow.elevationRaised, 2);
    expect(AppShadow.elevationFloating, 6);
    expect(AppShadow.elevationDialog, 12);
    expect(AppMotion.pageTransition, const Duration(milliseconds: 220));
    expect(AppMotion.pressFeedback, const Duration(milliseconds: 120));
    expect(AppMotion.stateChange, const Duration(milliseconds: 180));
    expect(AppMotion.snackBarEnter, const Duration(milliseconds: 200));
    expect(AppMotion.snackBarExit, const Duration(milliseconds: 150));
    expect(AppMotion.loadingPulse, const Duration(milliseconds: 1200));
  });
}
