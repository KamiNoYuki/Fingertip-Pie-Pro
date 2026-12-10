import 'package:freezed_annotation/freezed_annotation.dart';

part 'login_request.freezed.dart';
part 'login_request.g.dart';

@Freezed(toStringOverride: false)
abstract class LoginRequest with _$LoginRequest {
  const factory LoginRequest({
    required String openId,
    required String littleOpenId,
  }) = _LoginRequest;
  factory LoginRequest.fromJson(Map<String, dynamic> json) =>
      _$LoginRequestFromJson(json);
}
