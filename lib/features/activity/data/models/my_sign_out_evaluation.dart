/// Read-only fields observed in the captured getMyEvaluate response.
class MySignOutEvaluation {
  MySignOutEvaluation.fromJson(Map<String, dynamic> json)
    : createTime = json['createTime'] is String
          ? json['createTime'] as String
          : null,
      totalStar = json['totalStar'] is String || json['totalStar'] is num
          ? '${json['totalStar']}'
          : null,
      workName = json['signOutWorkName'] is String
          ? json['signOutWorkName'] as String
          : null,
      items = _items(json['starList']);
  final String? createTime, totalStar, workName;
  final List<MyEvaluationItem>? items;

  static List<MyEvaluationItem>? _items(Object? value) {
    if (value == null) return null;
    if (value is! List || value.any((item) => item is! Map<String, dynamic>)) {
      throw const FormatException('starList');
    }
    return List.unmodifiable(
      value.map(
        (item) => MyEvaluationItem.fromJson(item as Map<String, dynamic>),
      ),
    );
  }
}

class MyEvaluationItem {
  MyEvaluationItem.fromJson(Map<String, dynamic> json)
    : name = json['itemName'] is String ? json['itemName'] as String : '',
      type = json['type'] is int ? json['type'] as int : null,
      star = json['star'] is num
          ? '${json['star']}'
          : json['star'] is String
          ? json['star'] as String
          : null,
      content = json['content'] is String ? json['content'] as String : null;
  final String name;
  final int? type;
  final String? star, content;
}
