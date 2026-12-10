// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Activity _$ActivityFromJson(Map<String, dynamic> json) => _Activity(
  id: json['id'] as String,
  title: json['title'] as String,
  location: json['location'] as String,
  startsAt: json['startsAt'] == null
      ? null
      : DateTime.parse(json['startsAt'] as String),
  coverUrl: json['coverUrl'] as String?,
  category: json['category'] as String? ?? '校园活动',
  endsAt: json['endsAt'] == null
      ? null
      : DateTime.parse(json['endsAt'] as String),
  enrollBeginAt: json['enrollBeginAt'] == null
      ? null
      : DateTime.parse(json['enrollBeginAt'] as String),
  enrollEndAt: json['enrollEndAt'] == null
      ? null
      : DateTime.parse(json['enrollEndAt'] as String),
  status: (json['status'] as num?)?.toInt(),
  statusName: json['statusName'] as String?,
  description: json['description'] as String?,
  organizer: json['organizer'] as String?,
  levelName: json['levelName'] as String?,
  smallTypeName: json['smallTypeName'] as String?,
  activityCode: json['activityCode'] as String?,
  bigTypeCode: json['bigTypeCode'] as String?,
  plate: (json['plate'] as num?)?.toInt(),
  scope: (json['scope'] as num?)?.toInt(),
  coOrganizer: json['coOrganizer'] as String?,
  underOrganizer: json['underOrganizer'] as String?,
  channel: json['channel'] as String?,
  mainOrganizers:
      (json['mainOrganizers'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  organizers:
      (json['organizers'] as List<dynamic>?)
          ?.map((e) => ActivityContact.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ActivityContact>[],
  teachers:
      (json['teachers'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  enrollmentScopes:
      (json['enrollmentScopes'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  enrollmentRules:
      (json['enrollmentRules'] as List<dynamic>?)
          ?.map((e) => ActivityRoleRule.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ActivityRoleRule>[],
  scoreRules:
      (json['scoreRules'] as List<dynamic>?)
          ?.map((e) => ActivityRoleRule.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ActivityRoleRule>[],
  courses:
      (json['courses'] as List<dynamic>?)
          ?.map((e) => ActivityCourse.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ActivityCourse>[],
  totalNumber: (json['totalNumber'] as num?)?.toInt(),
  applicantsNumber: (json['applicantsNumber'] as num?)?.toInt(),
  siteRegistrationEnabled: (json['siteRegistrationEnabled'] as num?)?.toInt(),
  signInCount: (json['signInCount'] as num?)?.toInt(),
  checkInScoreTimes: (json['checkInScoreTimes'] as num?)?.toInt(),
  checkOutType: (json['checkOutType'] as num?)?.toInt(),
  qrCodeType: (json['qrCodeType'] as num?)?.toInt(),
  signInHidden: (json['signInHidden'] as num?)?.toInt(),
  signOuted: (json['signOuted'] as num?)?.toInt(),
  locationDistance: (json['locationDistance'] as num?)?.toInt(),
  cancellationEnabled: (json['cancellationEnabled'] as num?)?.toInt(),
  cancellationReviewRequired: (json['cancellationReviewRequired'] as num?)
      ?.toInt(),
  cancellationTimeLimitHours: (json['cancellationTimeLimitHours'] as num?)
      ?.toInt(),
  habitEducation: (json['habitEducation'] as num?)?.toInt(),
  participationType: (json['participationType'] as num?)?.toInt(),
  labels:
      (json['labels'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  canEnroll: json['canEnroll'] as bool?,
  participates: json['participates'] as bool?,
);

Map<String, dynamic> _$ActivityToJson(_Activity instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'location': instance.location,
  'startsAt': instance.startsAt?.toIso8601String(),
  'coverUrl': instance.coverUrl,
  'category': instance.category,
  'endsAt': instance.endsAt?.toIso8601String(),
  'enrollBeginAt': instance.enrollBeginAt?.toIso8601String(),
  'enrollEndAt': instance.enrollEndAt?.toIso8601String(),
  'status': instance.status,
  'statusName': instance.statusName,
  'description': instance.description,
  'organizer': instance.organizer,
  'levelName': instance.levelName,
  'smallTypeName': instance.smallTypeName,
  'activityCode': instance.activityCode,
  'bigTypeCode': instance.bigTypeCode,
  'plate': instance.plate,
  'scope': instance.scope,
  'coOrganizer': instance.coOrganizer,
  'underOrganizer': instance.underOrganizer,
  'channel': instance.channel,
  'mainOrganizers': instance.mainOrganizers,
  'organizers': instance.organizers,
  'teachers': instance.teachers,
  'enrollmentScopes': instance.enrollmentScopes,
  'enrollmentRules': instance.enrollmentRules,
  'scoreRules': instance.scoreRules,
  'courses': instance.courses,
  'totalNumber': instance.totalNumber,
  'applicantsNumber': instance.applicantsNumber,
  'siteRegistrationEnabled': instance.siteRegistrationEnabled,
  'signInCount': instance.signInCount,
  'checkInScoreTimes': instance.checkInScoreTimes,
  'checkOutType': instance.checkOutType,
  'qrCodeType': instance.qrCodeType,
  'signInHidden': instance.signInHidden,
  'signOuted': instance.signOuted,
  'locationDistance': instance.locationDistance,
  'cancellationEnabled': instance.cancellationEnabled,
  'cancellationReviewRequired': instance.cancellationReviewRequired,
  'cancellationTimeLimitHours': instance.cancellationTimeLimitHours,
  'habitEducation': instance.habitEducation,
  'participationType': instance.participationType,
  'labels': instance.labels,
  'canEnroll': instance.canEnroll,
  'participates': instance.participates,
};

_ActivityCourse _$ActivityCourseFromJson(Map<String, dynamic> json) =>
    _ActivityCourse(
      name: json['name'] as String? ?? '',
      startsAt: json['startsAt'] == null
          ? null
          : DateTime.parse(json['startsAt'] as String),
      endsAt: json['endsAt'] == null
          ? null
          : DateTime.parse(json['endsAt'] as String),
      location: json['location'] as String? ?? '',
    );

Map<String, dynamic> _$ActivityCourseToJson(_ActivityCourse instance) =>
    <String, dynamic>{
      'name': instance.name,
      'startsAt': instance.startsAt?.toIso8601String(),
      'endsAt': instance.endsAt?.toIso8601String(),
      'location': instance.location,
    };
