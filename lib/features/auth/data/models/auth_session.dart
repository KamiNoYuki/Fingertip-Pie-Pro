import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_session.freezed.dart';
part 'auth_session.g.dart';

@Freezed(toStringOverride: false)
abstract class AuthSession with _$AuthSession {
  const AuthSession._();
  const factory AuthSession({
    required String openId,
    required String littleOpenId,
    required String jwtToken,
    @Default('') String password,
    String? courseToken,
  }) = _AuthSession;
  factory AuthSession.fromJson(Map<String, dynamic> json) =>
      _$AuthSessionFromJson(json);
  @override
  String toString() => 'AuthSession([redacted])';
}
