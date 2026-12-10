import 'package:freezed_annotation/freezed_annotation.dart';

part 'activity_team.freezed.dart';
part 'activity_team.g.dart';

@freezed
abstract class ActivityTeam with _$ActivityTeam {
  const factory ActivityTeam({
    required int teamId,
    required String name,
    int? memberNum,
    int? boysNum,
    int? girlsNum,
    int? captainId,
    String? captainName,
    String? pictureUrl,
  }) = _ActivityTeam;

  factory ActivityTeam.fromJson(Map<String, dynamic> json) =>
      _$ActivityTeamFromJson(json);
}
