import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/data/models/auth_session.dart';
import '../../features/auth/data/models/saved_login_identity.dart';

/// Keeps the active session and the last successful identity in separate
/// encrypted records so ending a session does not forget the account.
class TokenStorage {
  const TokenStorage(this._storage);
  final FlutterSecureStorage _storage;
  static const sessionKey = 'zhijianpai.auth.session.v1';
  static const savedIdentityKey = 'zhijianpai.auth.last_identity.v1';
  static Future<void>? _sessionMutation;

  // Login writes and conditional invalidation share the same secure record.
  static Future<T> _mutateSession<T>(Future<T> Function() action) async {
    final previous = _sessionMutation;
    final done = Completer<void>();
    _sessionMutation = done.future;
    try {
      if (previous != null) await previous;
      return await action();
    } finally {
      if (identical(_sessionMutation, done.future)) _sessionMutation = null;
      done.complete();
    }
  }

  Future<void> saveToken({
    required String jwtToken,
    required String openId,
    required String littleOpenId,
    String password = '',
    String? courseToken,
  }) => _mutateSession(() async {
    final session = AuthSession(
      jwtToken: jwtToken.trim(),
      openId: openId.trim(),
      littleOpenId: littleOpenId.trim(),
      password: password,
      courseToken: courseToken,
    );
    if (!_isValid(session)) throw const FormatException('登录凭据不能为空。');
    final previousIdentity = await _storage.read(key: savedIdentityKey);
    try {
      await _saveLoginIdentity(
        SavedLoginIdentity(
          openId: session.openId,
          littleOpenId: session.littleOpenId,
          password: session.password,
        ),
      );
      await _storage.write(
        key: sessionKey,
        value: jsonEncode(session.toJson()),
      );
    } catch (error, stackTrace) {
      // Do not replace the last successful identity when session persistence
      // fails after the server has accepted the credentials.
      try {
        if (previousIdentity == null) {
          await _storage.delete(key: savedIdentityKey);
        } else {
          await _storage.write(key: savedIdentityKey, value: previousIdentity);
        }
      } catch (_) {
        // Preserve the original storage error reported to the repository.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  });

  Future<String?> getToken() async => (await getSession())?.jwtToken;

  Future<AuthSession?> getSession() async {
    final raw = await _storage.read(key: sessionKey);
    if (raw == null) return null;
    try {
      final session = AuthSession.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      if (_isValid(session)) return session;
    } on FormatException {
      // A damaged record should return the user to login.
    } on TypeError {
      // Includes records from an incompatible older format.
    }
    await _storage.delete(key: sessionKey);
    return null;
  }

  Future<SavedLoginIdentity?> getSavedLoginIdentity() async {
    final raw = await _storage.read(key: savedIdentityKey);
    if (raw == null) return null;
    try {
      final identity = SavedLoginIdentity.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      if (_isValidIdentity(identity)) return identity;
    } on FormatException {
      // A damaged identity must not prevent manual login.
    } on TypeError {
      // Includes records from an incompatible older format.
    }
    await _storage.delete(key: savedIdentityKey);
    return null;
  }

  Future<void> clearToken() => _mutateSession(_clearToken);

  Future<bool> clearTokenIfMatches(String token) => _mutateSession(() async {
    if (await getToken() != token) return false;
    await _clearToken();
    return true;
  });

  Future<void> _clearToken() async {
    // Migrate users whose session predates the separate identity record.
    // Failure to remember an old identity must never prevent JWT removal.
    try {
      if (await getSavedLoginIdentity() == null) {
        final raw = await _storage.read(key: sessionKey);
        if (raw != null) {
          final session = AuthSession.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
          );
          if (_isValid(session)) {
            await _saveLoginIdentity(
              SavedLoginIdentity(
                openId: session.openId,
                littleOpenId: session.littleOpenId,
                password: session.password,
              ),
            );
          }
        }
      }
    } catch (_) {
      // Session security takes priority over best-effort migration.
    }
    await _storage.delete(key: sessionKey);
  }

  Future<void> _saveLoginIdentity(SavedLoginIdentity identity) async {
    if (!_isValidIdentity(identity)) {
      throw const FormatException('登录身份不能为空。');
    }
    await _storage.write(
      key: savedIdentityKey,
      value: jsonEncode(identity.toJson()),
    );
  }

  bool _isValid(AuthSession session) =>
      session.jwtToken.trim().isNotEmpty && session.openId.trim().isNotEmpty;

  bool _isValidIdentity(SavedLoginIdentity identity) =>
      identity.openId.trim().isNotEmpty;
}
