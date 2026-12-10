// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_identity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserIdentity _$UserIdentityFromJson(Map<String, dynamic> json) =>
    _UserIdentity(
      openId: json['openId'] as String,
      littleOpenId: json['littleOpenId'] as String,
      displayName: json['displayName'] as String? ?? '校园探索者',
    );

Map<String, dynamic> _$UserIdentityToJson(_UserIdentity instance) =>
    <String, dynamic>{
      'openId': instance.openId,
      'littleOpenId': instance.littleOpenId,
      'displayName': instance.displayName,
    };
