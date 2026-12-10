// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_login_identity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SavedLoginIdentity _$SavedLoginIdentityFromJson(Map<String, dynamic> json) =>
    _SavedLoginIdentity(
      openId: json['openId'] as String,
      littleOpenId: json['littleOpenId'] as String,
      password: json['password'] as String? ?? '',
    );

Map<String, dynamic> _$SavedLoginIdentityToJson(_SavedLoginIdentity instance) =>
    <String, dynamic>{
      'openId': instance.openId,
      'littleOpenId': instance.littleOpenId,
      'password': instance.password,
    };
