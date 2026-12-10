// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enrollment_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EnrollmentInfo _$EnrollmentInfoFromJson(Map<String, dynamic> json) =>
    _EnrollmentInfo(
      approvalReason: json['approvalReason'] as String?,
      status: json['status'],
      statusName: json['statusName'] as String?,
      canceled: json['canceled'],
      captained: json['captained'],
      isEnroll: json['isEnroll'] as bool?,
      isEnrollNotes: json['isEnrollNotes'] as String?,
      releaseDate: json['releaseDate'] as String?,
      cancelStatus: json['cancelStatus'] as String?,
      cancelReason: json['cancelReason'] as String?,
    );

Map<String, dynamic> _$EnrollmentInfoToJson(_EnrollmentInfo instance) =>
    <String, dynamic>{
      'approvalReason': instance.approvalReason,
      'status': instance.status,
      'statusName': instance.statusName,
      'canceled': instance.canceled,
      'captained': instance.captained,
      'isEnroll': instance.isEnroll,
      'isEnrollNotes': instance.isEnrollNotes,
      'releaseDate': instance.releaseDate,
      'cancelStatus': instance.cancelStatus,
      'cancelReason': instance.cancelReason,
    };
