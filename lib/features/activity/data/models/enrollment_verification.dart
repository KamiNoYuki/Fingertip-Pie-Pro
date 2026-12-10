import 'package:freezed_annotation/freezed_annotation.dart';

part 'enrollment_verification.freezed.dart';
part 'enrollment_verification.g.dart';

@freezed
abstract class EnrollmentVerification with _$EnrollmentVerification {
  const factory EnrollmentVerification({
    num? expectedScore,
    num? expectedReduceScore,
    num? standardScore,
    String? roleName,
    @Default(<dynamic>[]) List<dynamic> userRuleVoList,
  }) = _EnrollmentVerification;

  factory EnrollmentVerification.fromJson(Map<String, dynamic> json) =>
      _$EnrollmentVerificationFromJson(json);
}
