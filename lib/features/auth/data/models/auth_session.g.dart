// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AuthSession _$AuthSessionFromJson(Map<String, dynamic> json) => _AuthSession(
  openId: json['openId'] as String,
  littleOpenId: json['littleOpenId'] as String,
  jwtToken: json['jwtToken'] as String,
  password: json['password'] as String? ?? '',
  courseToken: json['courseToken'] as String?,
);

Map<String, dynamic> _$AuthSessionToJson(_AuthSession instance) =>
    <String, dynamic>{
      'openId': instance.openId,
      'littleOpenId': instance.littleOpenId,
      'jwtToken': instance.jwtToken,
      'password': instance.password,
      'courseToken': instance.courseToken,
    };
