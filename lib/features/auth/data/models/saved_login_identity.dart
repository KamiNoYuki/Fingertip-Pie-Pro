import 'package:freezed_annotation/freezed_annotation.dart';

part 'saved_login_identity.freezed.dart';
part 'saved_login_identity.g.dart';

@Freezed(toStringOverride: false)
abstract class SavedLoginIdentity with _$SavedLoginIdentity {
  const SavedLoginIdentity._();

  const factory SavedLoginIdentity({
    required String openId,
    required String littleOpenId,
    @Default('') String password,
  }) = _SavedLoginIdentity;

  factory SavedLoginIdentity.fromJson(Map<String, dynamic> json) =>
      _$SavedLoginIdentityFromJson(json);

  @override
  String toString() => 'SavedLoginIdentity([redacted])';
}
