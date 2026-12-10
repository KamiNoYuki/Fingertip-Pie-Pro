// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_team.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ActivityTeam _$ActivityTeamFromJson(Map<String, dynamic> json) =>
    _ActivityTeam(
      teamId: (json['teamId'] as num).toInt(),
      name: json['name'] as String,
      memberNum: (json['memberNum'] as num?)?.toInt(),
      boysNum: (json['boysNum'] as num?)?.toInt(),
      girlsNum: (json['girlsNum'] as num?)?.toInt(),
      captainId: (json['captainId'] as num?)?.toInt(),
      captainName: json['captainName'] as String?,
      pictureUrl: json['pictureUrl'] as String?,
    );

Map<String, dynamic> _$ActivityTeamToJson(_ActivityTeam instance) =>
    <String, dynamic>{
      'teamId': instance.teamId,
      'name': instance.name,
      'memberNum': instance.memberNum,
      'boysNum': instance.boysNum,
      'girlsNum': instance.girlsNum,
      'captainId': instance.captainId,
      'captainName': instance.captainName,
      'pictureUrl': instance.pictureUrl,
    };
