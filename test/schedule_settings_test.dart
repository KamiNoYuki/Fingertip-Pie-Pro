import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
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
  Future<ProviderContainer> mount(
    WidgetTester tester,
    MemoryRegistrationPreferences preferences, {
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: preferences),
          ),
          settingsProvider.overrideWith(_Theme.new),
          currentUserProvider.overrideWith(_NoUser.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light.copyWith(platform: platform),
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
      listen: false,
    );
  }

  for (final platform in [
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.windows,
  ]) {
    testWidgets('legacy layout preference has no control on $platform', (
      tester,
    ) async {
      final preferences = MemoryRegistrationPreferences();
      await preferences.setBool('settings.schedule_compact', false);
      await mount(tester, preferences, platform: platform);
      expect(find.byKey(const Key('scheduleLayoutSettingsItem')), findsNothing);
      expect(find.byKey(const Key('appearanceSettingsItem')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
