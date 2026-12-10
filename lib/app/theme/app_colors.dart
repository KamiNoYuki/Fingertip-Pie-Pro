import 'package:flutter/material.dart';

abstract final class AppPalette {
  static const brandDeep = Color(0xFF155E75);
  // 品牌主色：原型金（08 `gold` #F39A00 系、`.u-primary` #C77A19；
  // 2026-11-20 之前这里是旧主题的青色 0xFF0891B2，导致默认水波纹、
  // 环状加载条、FilledButton 等全是旧主题色，见用户反馈）。
  static const brandPrimary = Color(0xFFC77A19);
  // 深色主题的主色：原型深色 accent #E9B06B（旧值是浅青 0xFF67E8F9）。
  static const brandLight = Color(0xFFE9B06B);
  // 品牌辅色：原型 accent #D98B22（旧值是柠檬绿 0xFF84CC16）。
  static const brandAccent = Color(0xFFD98B22);

  static const neutral950 = Color(0xFF15202B);
  static const neutral800 = Color(0xFF273746);
  static const neutral700 = Color(0xFF435160);
  static const neutral500 = Color(0xFF718096);
  static const neutral300 = Color(0xFFCBD5DE);
  static const neutral200 = Color(0xFFDCE5EC);
  static const neutral100 = Color(0xFFEFF4F8);
  static const neutral50 = Color(0xFFF7F9FC);
  static const white = Color(0xFFFFFFFF);

  static const success700 = Color(0xFF15803D);
  static const success500 = Color(0xFF22C55E);
  static const success100 = Color(0xFFDCFCE7);
  static const warning700 = Color(0xFFB45309);
  static const warning500 = Color(0xFFF59E0B);
  static const warning100 = Color(0xFFFEF3C7);
  static const error700 = Color(0xFFB91C1C);
  static const error500 = Color(0xFFEF4444);
  static const error100 = Color(0xFFFEE2E2);
  static const info700 = Color(0xFF0369A1);
  static const info500 = Color(0xFF0EA5E9);
  static const info100 = Color(0xFFE0F2FE);
  static const violet700 = Color(0xFF6D28D9);
  static const violet500 = Color(0xFF8B5CF6);
  static const violet100 = Color(0xFFEDE9FE);
  static const orange700 = Color(0xFFC2410C);
  static const orange500 = Color(0xFFF97316);
  static const orange100 = Color(0xFFFFEDD5);
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.surfaceBase,
    required this.surfaceRaised,
    required this.surfaceSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.borderSubtle,
    required this.focus,
    required this.disabledSurface,
    required this.disabledContent,
    required this.activityRegistering,
    required this.registrationStartingSoon,
    required this.fullCapacity,
    required this.registered,
    required this.ongoing,
    required this.finished,
    required this.reviewing,
    required this.disabled,
  });

  static const light = AppColors(
    surfaceBase: AppPalette.neutral50,
    surfaceRaised: AppPalette.white,
    surfaceSubtle: AppPalette.neutral100,
    textPrimary: AppPalette.neutral950,
    textSecondary: AppPalette.neutral700,
    textMuted: AppPalette.neutral500,
    borderSubtle: AppPalette.neutral200,
    focus: AppPalette.brandPrimary,
    disabledSurface: AppPalette.neutral100,
    disabledContent: AppPalette.neutral500,
    activityRegistering: AppPalette.info700,
    registrationStartingSoon: AppPalette.warning700,
    fullCapacity: AppPalette.error700,
    registered: AppPalette.success700,
    ongoing: AppPalette.orange700,
    finished: AppPalette.neutral700,
    reviewing: AppPalette.violet700,
    disabled: AppPalette.neutral500,
  );

  static const dark = AppColors(
    surfaceBase: Color(0xFF101820),
    surfaceRaised: Color(0xFF18232D),
    surfaceSubtle: Color(0xFF22313D),
    textPrimary: Color(0xFFF3F7FA),
    textSecondary: Color(0xFFB6C3CE),
    textMuted: Color(0xFF8796A3),
    borderSubtle: Color(0xFF344552),
    focus: AppPalette.brandLight,
    disabledSurface: Color(0xFF26343F),
    disabledContent: Color(0xFF6B7A86),
    activityRegistering: Color(0xFF7DD3FC),
    registrationStartingSoon: Color(0xFFFBBF24),
    fullCapacity: Color(0xFFF87171),
    registered: Color(0xFF4ADE80),
    ongoing: Color(0xFFFB923C),
    finished: Color(0xFFB6C3CE),
    reviewing: Color(0xFFC4B5FD),
    disabled: Color(0xFF6B7A86),
  );

  final Color surfaceBase;
  final Color surfaceRaised;
  final Color surfaceSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color borderSubtle;
  final Color focus;
  final Color disabledSurface;
  final Color disabledContent;
  final Color activityRegistering;
  final Color registrationStartingSoon;
  final Color fullCapacity;
  final Color registered;
  final Color ongoing;
  final Color finished;
  final Color reviewing;
  final Color disabled;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      surfaceBase: Color.lerp(surfaceBase, other.surfaceBase, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      disabledSurface: Color.lerp(disabledSurface, other.disabledSurface, t)!,
      disabledContent: Color.lerp(disabledContent, other.disabledContent, t)!,
      activityRegistering: Color.lerp(
        activityRegistering,
        other.activityRegistering,
        t,
      )!,
      registrationStartingSoon: Color.lerp(
        registrationStartingSoon,
        other.registrationStartingSoon,
        t,
      )!,
      fullCapacity: Color.lerp(fullCapacity, other.fullCapacity, t)!,
      registered: Color.lerp(registered, other.registered, t)!,
      ongoing: Color.lerp(ongoing, other.ongoing, t)!,
      finished: Color.lerp(finished, other.finished, t)!,
      reviewing: Color.lerp(reviewing, other.reviewing, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
    );
  }
}

extension AppColorScheme on ColorScheme {
  AppColors get app =>
      brightness == Brightness.light ? AppColors.light : AppColors.dark;

  Color get surfaceBase => app.surfaceBase;
  Color get surfaceRaised => app.surfaceRaised;
  Color get surfaceSubtle => app.surfaceSubtle;
  Color get textPrimary => app.textPrimary;
  Color get textSecondary => app.textSecondary;
  Color get textMuted => app.textMuted;
  Color get borderSubtle => app.borderSubtle;
  Color get focus => app.focus;
  Color get disabledSurface => app.disabledSurface;
  Color get disabledContent => app.disabledContent;
  Color get activityRegistering => app.activityRegistering;
  Color get registrationStartingSoon => app.registrationStartingSoon;
  Color get fullCapacity => app.fullCapacity;
  Color get registered => app.registered;
  Color get ongoing => app.ongoing;
  Color get finished => app.finished;
  Color get reviewing => app.reviewing;
  Color get disabled => app.disabled;
}
