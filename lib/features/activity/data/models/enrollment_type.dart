import 'package:freezed_annotation/freezed_annotation.dart';

part 'enrollment_type.freezed.dart';
part 'enrollment_type.g.dart';

@freezed
abstract class EnrollmentTypeInfo with _$EnrollmentTypeInfo {
  const factory EnrollmentTypeInfo({
    @JsonKey(fromJson: _nullableInt) int? countNumber,
    @JsonKey(fromJson: _nullableInt) int? personalNumber,
    @JsonKey(fromJson: _nullableInt) int? teamTotalNumber,
    @JsonKey(fromJson: _nullableInt) int? teamNumber,
    @JsonKey(fromJson: _nullableInt) int? teamMemberNumber,
    @JsonKey(fromJson: _nullableInt) int? attendNumber,
    @JsonKey(fromJson: _nullableInt) int? viewNumber,
    @JsonKey(fromJson: _nullableInt) int? maleNumber,
    @JsonKey(fromJson: _nullableInt) int? femaleNumber,
    @Default(<EnrollmentOption>[]) List<EnrollmentOption> ruleVoList,
    @JsonKey(fromJson: _nullableInt) int? examined,
    @JsonKey(fromJson: _nullableInt) int? plate,
  }) = _EnrollmentTypeInfo;

  factory EnrollmentTypeInfo.fromJson(Map<String, dynamic> json) =>
      _$EnrollmentTypeInfoFromJson(_validateTypeJson(json));
}

Map<String, dynamic> _validateTypeJson(Map<String, dynamic> json) {
  final rules = json['ruleVoList'];
  if (rules != null &&
      (rules is! List || rules.any((rule) => rule is! Map<String, dynamic>))) {
    throw const FormatException('Invalid enrollment rules');
  }
  return json;
}

@freezed
abstract class EnrollmentOption with _$EnrollmentOption {
  const factory EnrollmentOption({
    @JsonKey(fromJson: _nullableInt) int? activityId,
    @JsonKey(fromJson: _requiredInt) required int role,
    @JsonKey(fromJson: _requiredInt) required int type,
    @JsonKey(fromJson: _nullableInt) int? enrolled,
    @JsonKey(fromJson: _nullableInt) int? totalNumber,
    @JsonKey(fromJson: _nullableInt) int? teamSize,
  }) = _EnrollmentOption;

  factory EnrollmentOption.fromJson(Map<String, dynamic> json) =>
      _$EnrollmentOptionFromJson(json);
}

int? _nullableInt(Object? value) => switch (value) {
  null => null,
  num number when number.isFinite && number == number.truncateToDouble() =>
    number.toInt(),
  String text when text.trim().isEmpty => null,
  String text when int.tryParse(text.trim()) != null => int.parse(text.trim()),
  _ => throw const FormatException('Invalid integer'),
};

int _requiredInt(Object? value) =>
    _nullableInt(value) ?? (throw const FormatException('Invalid integer'));
