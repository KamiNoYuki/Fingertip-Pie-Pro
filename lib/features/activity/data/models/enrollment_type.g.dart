// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enrollment_type.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EnrollmentTypeInfo _$EnrollmentTypeInfoFromJson(Map<String, dynamic> json) =>
    _EnrollmentTypeInfo(
      countNumber: _nullableInt(json['countNumber']),
      personalNumber: _nullableInt(json['personalNumber']),
      teamTotalNumber: _nullableInt(json['teamTotalNumber']),
      teamNumber: _nullableInt(json['teamNumber']),
      teamMemberNumber: _nullableInt(json['teamMemberNumber']),
      attendNumber: _nullableInt(json['attendNumber']),
      viewNumber: _nullableInt(json['viewNumber']),
      maleNumber: _nullableInt(json['maleNumber']),
      femaleNumber: _nullableInt(json['femaleNumber']),
      ruleVoList:
          (json['ruleVoList'] as List<dynamic>?)
              ?.map((e) => EnrollmentOption.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <EnrollmentOption>[],
      examined: _nullableInt(json['examined']),
      plate: _nullableInt(json['plate']),
    );

Map<String, dynamic> _$EnrollmentTypeInfoToJson(_EnrollmentTypeInfo instance) =>
    <String, dynamic>{
      'countNumber': instance.countNumber,
      'personalNumber': instance.personalNumber,
      'teamTotalNumber': instance.teamTotalNumber,
      'teamNumber': instance.teamNumber,
      'teamMemberNumber': instance.teamMemberNumber,
      'attendNumber': instance.attendNumber,
      'viewNumber': instance.viewNumber,
      'maleNumber': instance.maleNumber,
      'femaleNumber': instance.femaleNumber,
      'ruleVoList': instance.ruleVoList,
      'examined': instance.examined,
      'plate': instance.plate,
    };

_EnrollmentOption _$EnrollmentOptionFromJson(Map<String, dynamic> json) =>
    _EnrollmentOption(
      activityId: _nullableInt(json['activityId']),
      role: _requiredInt(json['role']),
      type: _requiredInt(json['type']),
      enrolled: _nullableInt(json['enrolled']),
      totalNumber: _nullableInt(json['totalNumber']),
      teamSize: _nullableInt(json['teamSize']),
    );

Map<String, dynamic> _$EnrollmentOptionToJson(_EnrollmentOption instance) =>
    <String, dynamic>{
      'activityId': instance.activityId,
      'role': instance.role,
      'type': instance.type,
      'enrolled': instance.enrolled,
      'totalNumber': instance.totalNumber,
      'teamSize': instance.teamSize,
    };
