import 'package:freezed_annotation/freezed_annotation.dart';

import 'activity.dart';

part 'activity_page.freezed.dart';

@freezed
abstract class ActivityPageResult with _$ActivityPageResult {
  const factory ActivityPageResult({
    @Default(<Activity>[]) List<Activity> records,
    @Default(1) int current,
    @Default(0) int pages,
    @Default(0) int total,
  }) = _ActivityPageResult;
}

@freezed
abstract class ActivityQuery with _$ActivityQuery {
  const factory ActivityQuery({
    @Default('') String keyword,
    @Default('') String startDate,
    @Default('') String actLevel,
    @Default('') String actSmallClassName,
    @Default('') String actBigType,
    int? status,
    @Default(1) int orderBy,
    @Default(100) int size,
    @Default(1) int plate,
  }) = _ActivityQuery;
}
