import 'package:freezed_annotation/freezed_annotation.dart';

part 'login_response.freezed.dart';
part 'login_response.g.dart';

@Freezed(toStringOverride: false)
abstract class LoginResponse with _$LoginResponse {
  const factory LoginResponse({
    required int code,
    @Default('') String message,
    String? data,
  }) = _LoginResponse;
  factory LoginResponse.fromJson(Map<String, dynamic> json) =>
      _$LoginResponseFromJson(json);
}
