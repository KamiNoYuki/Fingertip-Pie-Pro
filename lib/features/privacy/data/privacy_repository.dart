import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const privacyPolicyVersion = '2026-11-07-v1';
const locationConsentVersion = '2026-11-06-v1';

class PrivacyChoices {
  const PrivacyChoices({required this.policy, required this.location});
  final bool policy;
  final bool location;
}

class PrivacyRepository {
  PrivacyRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _preferences;
  static const policyKey = 'privacy.policy.accepted_version';
  static const locationKey = 'privacy.location.accepted_version';

  Future<bool> hasPolicyConsent() async =>
      await _preferences.getString(policyKey) == privacyPolicyVersion;

  Future<PrivacyChoices> read() async {
    final policy = await hasPolicyConsent();
    final location = await _preferences.getString(locationKey);
    return PrivacyChoices(
      policy: policy,
      location: location == locationConsentVersion,
    );
  }

  Future<void> acceptPolicy() =>
      _preferences.setString(policyKey, privacyPolicyVersion);
  Future<void> acceptLocation() =>
      _preferences.setString(locationKey, locationConsentVersion);
  Future<void> withdrawPolicy() async {
    // Invalidate location first so a partial write cannot retain SDK permission.
    await _preferences.remove(locationKey);
    await _preferences.remove(policyKey);
  }

  Future<void> withdrawLocation() => _preferences.remove(locationKey);
}

final privacyRepositoryProvider = Provider<PrivacyRepository>(
  (ref) => PrivacyRepository(),
);
final privacyChoicesProvider =
    AsyncNotifierProvider<PrivacyChoicesController, PrivacyChoices>(
      PrivacyChoicesController.new,
      retry: (_, _) => null,
    );

class PrivacyChoicesController extends AsyncNotifier<PrivacyChoices> {
  @override
  Future<PrivacyChoices> build() => ref.read(privacyRepositoryProvider).read();

  Future<void> acceptPolicy() async {
    await ref.read(privacyRepositoryProvider).acceptPolicy();
    state = AsyncData(await ref.read(privacyRepositoryProvider).read());
  }

  Future<void> acceptLocation() async {
    final choices = state.asData?.value;
    if (choices?.policy != true) throw StateError('请先阅读并同意隐私政策。');
    await ref.read(privacyRepositoryProvider).acceptLocation();
    state = AsyncData(await ref.read(privacyRepositoryProvider).read());
  }

  Future<void> withdrawLocation() async {
    // Disable future use synchronously even if persistent storage fails.
    final old = state.asData?.value;
    state = AsyncData(
      PrivacyChoices(policy: old?.policy ?? false, location: false),
    );
    await ref.read(privacyRepositoryProvider).withdrawLocation();
  }

  Future<void> withdrawPolicy() async {
    state = const AsyncData(PrivacyChoices(policy: false, location: false));
    await ref.read(privacyRepositoryProvider).withdrawPolicy();
  }
}
