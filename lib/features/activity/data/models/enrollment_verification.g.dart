// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enrollment_verification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EnrollmentVerification _$EnrollmentVerificationFromJson(
  Map<String, dynamic> json,
) => _EnrollmentVerification(
  expectedScore: json['expectedScore'] as num?,
  expectedReduceScore: json['expectedReduceScore'] as num?,
  standardScore: json['standardScore'] as num?,
  roleName: json['roleName'] as String?,
  userRuleVoList: json['userRuleVoList'] as List<dynamic>? ?? const <dynamic>[],
);

Map<String, dynamic> _$EnrollmentVerificationToJson(
  _EnrollmentVerification instance,
) => <String, dynamic>{
  'expectedScore': instance.expectedScore,
  'expectedReduceScore': instance.expectedReduceScore,
  'standardScore': instance.standardScore,
  'roleName': instance.roleName,
  'userRuleVoList': instance.userRuleVoList,
};
