enum ScoreBoard {
  perfection('perfection', '完满积分', 1),
  career('career', '就创积分', 2),
  classroom('classroom', '名师课堂积分', 3),
  fitness('fitness', '体测成绩', 4);

  const ScoreBoard(this.slug, this.title, this.plate);

  final String slug;
  final String title;
  final int plate;

  static ScoreBoard? fromSlug(String? slug) =>
      values.where((board) => board.slug == slug).firstOrNull;
}

class ScoreOverview {
  ScoreOverview.fromJson(Map<String, dynamic> json)
    : _values = {
        ScoreBoard.perfection: scoreNumber(json['perfectionTotal']),
        ScoreBoard.career: scoreNumber(json['createTotal']),
        ScoreBoard.classroom: scoreNumber(json['courseTotal']),
      },
      _locked = {
        if (_isUnfilled(json['perfectionVo'])) ScoreBoard.perfection,
        if (_isUnfilled(json['createVo'])) ScoreBoard.career,
      };

  final Map<ScoreBoard, num?> _values;
  final Set<ScoreBoard> _locked;

  num? scoreFor(ScoreBoard board) => isLocked(board) ? null : _values[board];
  bool isLocked(ScoreBoard board) => _locked.contains(board);
}

bool questionnaireFilled(Object? value) => value == 1 || value == '1';

bool _isUnfilled(Object? entry) =>
    entry is! Map || !questionnaireFilled(entry['isFilling']);

class PointSummary {
  PointSummary.fromJson(Map<String, dynamic> json)
    : id = scoreText(json['id']),
      total = scoreNumber(json['total']),
      groups = scoreObjects(json['list']).map(PointGroup.fromJson).toList();

  final String? id;
  final num? total;
  final List<PointGroup> groups;
}

class PointGroup {
  PointGroup.fromJson(Map<String, dynamic> json)
    : name = scoreText(json['name']),
      type = scoreText(json['type']),
      value = scoreNumber(json['value']);

  final String? name;
  final String? type;
  final num? value;
}

class PointPage {
  PointPage.fromJson(Map<String, dynamic> json)
    : total = scoreNumber(json['total'])?.toInt(),
      records = scoreObjects(json['records'])
          .map(PointRecord.fromJson)
          .toList();

  static const pageSize = 10;
  final int? total;
  final List<PointRecord> records;

  bool hasMore(int current) => total == null
      ? records.length == pageSize
      : records.isNotEmpty && current * pageSize < total!;
}

class PointRecord {
  PointRecord.fromJson(Map<String, dynamic> json)
    : id = scoreText(json['id']),
      name =
          scoreText(json['name']) ??
          scoreText(json['activityName']) ??
          scoreText(json['awardRemark']) ??
          scoreText(json['scoreReason']),
      role = scoreText(json['roleName']),
      type = scoreText(json['type']),
      typeName = scoreText(json['typeName']),
      date = DateTime.tryParse(
        (scoreNumber(json['source']) == 2
                ? null
                : scoreText(json['beginTime'])) ??
            scoreText(json['scoreTime']) ??
            '',
      ),
      score = scoreNumber(json['score']);

  final String? id;
  final String? name;
  final String? role;
  final String? type;
  final String? typeName;
  final DateTime? date;
  final num? score;
}

class FitnessYear {
  FitnessYear.fromJson(Map<String, dynamic> json)
    : year = scoreText(json['year']),
      score = scoreNumber(json['totalScore']),
      status = scoreText(json['statusName']),
      level = scoreText(json['totalLevel']),
      items = scoreObjects(json['scoreList'])
          .map(FitnessItem.fromJson)
          .where((item) => item.name != null)
          .toList();

  final String? year;
  final num? score;
  final String? status;
  final String? level;
  final List<FitnessItem> items;

  String? get badge => level ?? status;
  bool get hasResults => score != null || items.any((item) => item.hasResult);
}

class FitnessItem {
  FitnessItem.fromJson(Map<String, dynamic> json)
    : name = scoreText(json['testItemName']),
      value = scoreText(json['testItemValue']),
      unit = scoreText(json['testItemUnit']),
      score = scoreNumber(json['testItemScore']),
      level = scoreText(json['testItemLevel']);

  final String? name;
  final String? value;
  final String? unit;
  final num? score;
  final String? level;

  bool get hasResult => value != null || score != null || level != null;
}

List<Map<String, dynamic>> scoreObjects(Object? value) {
  if (value is! List) throw const FormatException();
  return value.cast<Map<String, dynamic>>();
}

String? scoreText(Object? value) {
  final text = switch (value) {
    String() => value.trim(),
    num() => value.toString(),
    _ => '',
  };
  return text.isEmpty ? null : text;
}

num? scoreNumber(Object? value) {
  final number = value is num ? value : num.tryParse(scoreText(value) ?? '');
  return number?.isFinite == true ? number : null;
}
