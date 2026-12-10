import 'package:freezed_annotation/freezed_annotation.dart';

import 'activity_detail_metadata.dart';

part 'activity.freezed.dart';
part 'activity.g.dart';

@freezed
abstract class Activity with _$Activity {
  const factory Activity({
    required String id,
    required String title,
    required String location,
    DateTime? startsAt,
    String? coverUrl,
    @Default('校园活动') String category,
    DateTime? endsAt,
    DateTime? enrollBeginAt,
    DateTime? enrollEndAt,
    int? status,
    String? statusName,
    String? description,
    String? organizer,
    String? levelName,
    String? smallTypeName,
    String? activityCode,
    String? bigTypeCode,
    int? plate,
    int? scope,
    String? coOrganizer,
    String? underOrganizer,
    String? channel,
    @Default(<String>[]) List<String> mainOrganizers,
    @Default(<ActivityContact>[]) List<ActivityContact> organizers,
    @Default(<String>[]) List<String> teachers,
    @Default(<String>[]) List<String> enrollmentScopes,
    @Default(<ActivityRoleRule>[]) List<ActivityRoleRule> enrollmentRules,
    @Default(<ActivityRoleRule>[]) List<ActivityRoleRule> scoreRules,
    @Default(<ActivityCourse>[]) List<ActivityCourse> courses,
    int? totalNumber,
    int? applicantsNumber,
    int? siteRegistrationEnabled,
    int? signInCount,
    int? checkInScoreTimes,
    int? checkOutType,
    int? qrCodeType,
    int? signInHidden,
    int? signOuted,
    int? locationDistance,
    int? cancellationEnabled,
    int? cancellationReviewRequired,
    int? cancellationTimeLimitHours,
    int? habitEducation,
    int? participationType,
    @Default(<String>[]) List<String> labels,
    bool? canEnroll,
    bool? participates,
  }) = _Activity;
  factory Activity.fromJson(Map<String, dynamic> json) =>
      _$ActivityFromJson(json);
}

@freezed
abstract class ActivityCourse with _$ActivityCourse {
  const factory ActivityCourse({
    @Default('') String name,
    DateTime? startsAt,
    DateTime? endsAt,
    @Default('') String location,
  }) = _ActivityCourse;

  factory ActivityCourse.fromJson(Map<String, dynamic> json) =>
      _$ActivityCourseFromJson(json);
}
