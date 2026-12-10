import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// This in-memory test consent does not change the user's saved choices.
// ignore: must_be_immutable
class _TestPreferences implements SharedPreferencesAsync {
  final data = <String, String>{
    PrivacyRepository.policyKey: privacyPolicyVersion,
    PrivacyRepository.locationKey: locationConsentVersion,
  };
  @override
  Future<String?> getString(String key) async => data[key];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android SDK obtains one GCJ-02 position without submitting sign-in',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          privacyRepositoryProvider.overrideWithValue(
            PrivacyRepository(preferences: _TestPreferences()),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: Text('定位测试进行中'))),
        ),
      );
      await container.read(privacyChoicesProvider.future);
      final service = container.read(androidLocationServiceProvider);
      expect(service.supported, isTrue);
      final status = await service.status();
      expect(
        status.fine && status.enabled,
        isTrue,
        reason: '设备必须开启系统定位并授权精确位置',
      );
      final location = await service.current();
      expect(location.latitude.isFinite && location.longitude.isFinite, isTrue);
      await service.withdraw();
    },
  );
}
