// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schedule_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TermInfo _$TermInfoFromJson(Map<String, dynamic> json) => _TermInfo(
  schoolYear: json['school_year_info'] as String,
  term: (json['school_year_term'] as num).toInt(),
  startDate: json['class_schedule_start_time'] as String,
);

Map<String, dynamic> _$TermInfoToJson(_TermInfo instance) => <String, dynamic>{
  'school_year_info': instance.schoolYear,
  'school_year_term': instance.term,
  'class_schedule_start_time': instance.startDate,
};

_SchoolCourse _$SchoolCourseFromJson(Map<String, dynamic> json) =>
    _SchoolCourse(
      name: json['course_name'] as String,
      location: json['class_location'] as String,
      teacher: json['teacher_name'] as String,
      classes: json['class_collection_name'] as String,
      x: (json['x'] as num).toInt(),
      y: (json['y'] as num).toInt(),
      z: (json['z'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
    );

Map<String, dynamic> _$SchoolCourseToJson(_SchoolCourse instance) =>
    <String, dynamic>{
      'course_name': instance.name,
      'class_location': instance.location,
      'teacher_name': instance.teacher,
      'class_collection_name': instance.classes,
      'x': instance.x,
      'y': instance.y,
      'z': instance.z,
    };

_UserSchedule _$UserScheduleFromJson(Map<String, dynamic> json) =>
    _UserSchedule(
      id: (json['schedule_id'] as num).toInt(),
      title: json['title'] as String,
      location: json['location'] as String,
      details: json['details'] as String,
      x: (json['x'] as num).toInt(),
      y: (json['y'] as num).toInt(),
      z: (json['z'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
    );

Map<String, dynamic> _$UserScheduleToJson(_UserSchedule instance) =>
    <String, dynamic>{
      'schedule_id': instance.id,
      'title': instance.title,
      'location': instance.location,
      'details': instance.details,
      'x': instance.x,
      'y': instance.y,
      'z': instance.z,
    };
