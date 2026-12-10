import 'package:freezed_annotation/freezed_annotation.dart';

part 'schedule_models.freezed.dart';
part 'schedule_models.g.dart';

@freezed
abstract class TermInfo with _$TermInfo {
  const factory TermInfo({
    @JsonKey(name: 'school_year_info') required String schoolYear,
    @JsonKey(name: 'school_year_term') required int term,
    @JsonKey(name: 'class_schedule_start_time') required String startDate,
  }) = _TermInfo;
  factory TermInfo.fromJson(Map<String, dynamic> json) =>
      _$TermInfoFromJson(json);
}

@freezed
abstract class SchoolCourse with _$SchoolCourse {
  const factory SchoolCourse({
    @JsonKey(name: 'course_name') required String name,
    @JsonKey(name: 'class_location') required String location,
    @JsonKey(name: 'teacher_name') required String teacher,
    @JsonKey(name: 'class_collection_name') required String classes,
    required int x,
    required int y,
    required List<int> z,
  }) = _SchoolCourse;
  factory SchoolCourse.fromJson(Map<String, dynamic> json) =>
      _$SchoolCourseFromJson(json);
}

@freezed
abstract class UserSchedule with _$UserSchedule {
  const factory UserSchedule({
    @JsonKey(name: 'schedule_id') required int id,
    required String title,
    required String location,
    required String details,
    required int x,
    required int y,
    required List<int> z,
  }) = _UserSchedule;
  factory UserSchedule.fromJson(Map<String, dynamic> json) =>
      _$UserScheduleFromJson(json);
}
