import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../data/models/auth_session.dart';
import '../../data/models/saved_login_identity.dart';
import '../../data/repositories/auth_repository.dart';
import '../../../privacy/data/privacy_repository.dart';
import '../../../profile/data/models/user_model.dart';
import '../../../schedule/presentation/providers/schedule_provider.dart';

part 'auth_provider.g.dart';

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => AuthRepository(
  ref.watch(dioClientProvider).dio,
  ref.watch(tokenStorageProvider),
  scheduleRepository: ref.watch(scheduleRepositoryProvider),
);

@Riverpod(keepAlive: true)
Future<SavedLoginIdentity?> savedLoginIdentity(Ref ref) async {
  try {
    final identity = await ref
        .watch(authRepositoryProvider)
        .restoreSavedLoginIdentity();
    appLogger.d(
      identity == null
          ? 'auth.identity.restore.empty'
          : 'auth.identity.restore.success',
    );
    return identity;
  } catch (_) {
    // Remembered identity is an enhancement; manual login must remain usable.
    appLogger.w('auth.identity.restore.failure');
    return null;
  }
}

@Riverpod(keepAlive: true)
class Auth extends _$Auth {
  VerifiedLogin? _verifiedLogin;

  @override
  Future<AuthSession?> build() async {
    _verifiedLogin = null;
    try {
      // Restore sessions only after reading the same consent store as login.
      if (!await _hasPolicyConsent() || !ref.mounted) return null;
      return await ref.watch(authRepositoryProvider).restoreSession();
    } catch (_) {
      throw const ApiException('无法读取本地登录信息，请重试登录。');
    }
  }

  Future<bool> _hasPolicyConsent() async {
    try {
      return await ref.watch(privacyRepositoryProvider).hasPolicyConsent();
    } catch (_) {
      return false;
    }
  }

  Future<bool> login({
    required String openId,
    String littleOpenId = '',
    String password = '',
  }) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final result = await ref
        .read(authRepositoryProvider)
        .login(openId: openId, littleOpenId: littleOpenId, password: password);
    if (!ref.mounted) return false;
    switch (result) {
      case Success(:final data):
        _verifiedLogin = data;
        ref.invalidate(savedLoginIdentityProvider);
        state = AsyncData(data.session);
        return true;
      case Failure(:final exception):
        state = AsyncError(exception, StackTrace.current);
        return false;
    }
  }

  UserModel? takeVerifiedUser(AuthSession session) {
    final login = _verifiedLogin;
    if (login == null || !identical(login.session, session)) return null;
    _verifiedLogin = null;
    // The profile cache requires an exact identity match.
    return login.user.openId == session.openId ? login.user : null;
  }

  void invalidateSession(String? rejectedToken) {
    // The interceptor already removed only the rejected token from storage.
    if (rejectedToken == null ||
        state.asData?.value?.jwtToken != rejectedToken) {
      return;
    }
    _verifiedLogin = null;
    state = const AsyncData(null);
    ref.invalidate(savedLoginIdentityProvider);
  }

  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
      if (!ref.mounted) return;
      _verifiedLogin = null;
      state = const AsyncData(null);
      ref.invalidate(savedLoginIdentityProvider);
    } catch (_) {
      throw const ApiException('退出失败，请重试以清除本地登录信息。');
    }
  }
}
