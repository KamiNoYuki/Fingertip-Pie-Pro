import 'package:freezed_annotation/freezed_annotation.dart';

part 'cancellation_check.freezed.dart';
part 'cancellation_check.g.dart';

@freezed
abstract class CancellationCheck with _$CancellationCheck {
  const factory CancellationCheck({
    @Default(<dynamic>[]) List<dynamic> messageList,
    @Default(false) bool canCancel,
  }) = _CancellationCheck;

  factory CancellationCheck.fromJson(Map<String, dynamic> json) =>
      _$CancellationCheckFromJson(json);
}
