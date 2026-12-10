import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void seedPrivacyPreferences({bool consented = false}) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({
        if (consented) PrivacyRepository.policyKey: privacyPolicyVersion,
      });
}
