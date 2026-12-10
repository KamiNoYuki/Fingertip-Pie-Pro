import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_identity.freezed.dart';
part 'user_identity.g.dart';

@Freezed(toStringOverride: false)
abstract class UserIdentity with _$UserIdentity {
  const factory UserIdentity({
    required String openId,
    required String littleOpenId,
    @Default('校园探索者') String displayName,
  }) = _UserIdentity;
  factory UserIdentity.fromJson(Map<String, dynamic> json) =>
      _$UserIdentityFromJson(json);
}
