import 'package:freezed_annotation/freezed_annotation.dart';

part 'enrollment_info.freezed.dart';
part 'enrollment_info.g.dart';

@freezed
abstract class EnrollmentInfo with _$EnrollmentInfo {
  const factory EnrollmentInfo({
    String? approvalReason,
    dynamic status,
    String? statusName,
    dynamic canceled,
    dynamic captained,
    bool? isEnroll,
    String? isEnrollNotes,
    String? releaseDate,
    String? cancelStatus,
    String? cancelReason,
  }) = _EnrollmentInfo;

  factory EnrollmentInfo.fromJson(Map<String, dynamic> json) =>
      _$EnrollmentInfoFromJson(json);
}
