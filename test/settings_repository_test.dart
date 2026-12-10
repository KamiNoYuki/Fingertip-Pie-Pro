import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_registration_preferences.dart';

void main() {
  test(
    'guide version marker persists per account without raw identity keys',
    () async {
      final preferences = MemoryRegistrationPreferences();
      final settings = SettingsRepository(preferences: preferences);
      expect(await settings.hasReadRegistrationGuide('raw-open-id'), isFalse);
      await settings.markRegistrationGuideRead('raw-open-id');
      final restored = SettingsRepository(preferences: preferences);
      expect(await restored.hasReadRegistrationGuide('raw-open-id'), isTrue);
      expect(
        await restored.hasReadRegistrationGuide('another-account'),
        isFalse,
      );
      expect(
        preferences.values.keys.single,
        matches(RegExp(r'^settings\.registration_guide\.v1\.[0-9a-f]{64}$')),
      );
      expect(preferences.values.keys.single, isNot(contains('raw-open-id')));
    },
  );

  test(
    'preference failure does not block configuration or repeat this session',
    () async {
      final preferences = MemoryRegistrationPreferences()
        ..failReads = true
        ..failWrites = true;
      final settings = SettingsRepository(preferences: preferences);
      expect(await settings.hasReadRegistrationGuide('a'), isFalse);
      await settings.markRegistrationGuideRead('a');
      expect(await settings.hasReadRegistrationGuide('a'), isTrue);
      expect(await settings.hasReadRegistrationGuide('b'), isFalse);
      expect(preferences.values, isEmpty);
      expect(
        await SettingsRepository(preferences: preferences)
            .hasReadRegistrationGuide('a'),
        isFalse,
      );
    },
  );
}
