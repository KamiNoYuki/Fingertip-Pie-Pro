// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cancellation_check.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CancellationCheck _$CancellationCheckFromJson(Map<String, dynamic> json) =>
    _CancellationCheck(
      messageList: json['messageList'] as List<dynamic>? ?? const <dynamic>[],
      canCancel: json['canCancel'] as bool? ?? false,
    );

Map<String, dynamic> _$CancellationCheckToJson(_CancellationCheck instance) =>
    <String, dynamic>{
      'messageList': instance.messageList,
      'canCancel': instance.canCancel,
    };
