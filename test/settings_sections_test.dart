import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/settings_page.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_registration_preferences.dart';

class _NoUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

class _Theme extends Settings {
  @override
  Future<ThemeMode> build() async => ThemeMode.light;
}

void main() {
  testWidgets('settings sections follow the requested order', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 2000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith(_NoUser.new),
          settingsProvider.overrideWith(_Theme.new),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: MemoryRegistrationPreferences()),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();

    final sections = ['偏好设置', '设备信息模拟', '开发者功能', '关于', '账号'];
    final positions = sections
        .map((title) => tester.getTopLeft(find.text(title)).dy)
        .toList();
    for (var i = 1; i < positions.length; i++) {
      expect(positions[i], greaterThan(positions[i - 1]));
    }
    expect(find.text('自定义参与请求的微信版本'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('about describes the open source licenses entry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const AboutPage()),
    );
    expect(find.text('查看第三方开源许可'), findsOneWidget);
  });

  testWidgets('logout confirmation remains usable while resizing', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith(_NoUser.new),
          settingsProvider.overrideWith(_Theme.new),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: MemoryRegistrationPreferences()),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
    final logout = find.byKey(const Key('logoutSettingsItem'));
    await tester.scrollUntilVisible(logout, 200);
    await tester.ensureVisible(logout);
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();
    for (var width = 320; width <= 1280; width += 40) {
      tester.view.physicalSize = Size(width.toDouble(), 700);
      await tester.pump();
      expect(find.text('确认退出'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('确认退出'), findsNothing);
  });
}
