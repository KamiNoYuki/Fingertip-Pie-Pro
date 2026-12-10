/// One item returned by the nearby sign-in activity list endpoint.
class NearbySignActivity {
  const NearbySignActivity({
    required this.activityId,
    required this.signId,
    required this.buttonType,
    required this.name,
    required this.buttonName,
    required this.beginTime,
  });

  factory NearbySignActivity.fromJson(Map<String, dynamic> json) {
    int? integer(Object? value) => value is int
        ? value
        : value is String
        ? int.tryParse(value.trim())
        : null;
    final activityId = integer(json['id']);
    final signId = integer(json['signId']);
    if (activityId == null ||
        activityId <= 0 ||
        signId == null ||
        signId <= 0) {
      throw const FormatException('nearby sign activity ids');
    }
    String text(Object? value) => value is String ? value.trim() : '';
    return NearbySignActivity(
      activityId: activityId,
      signId: signId,
      buttonType: integer(json['buttonType']),
      name: text(json['name']),
      buttonName: text(json['buttonName']),
      beginTime: text(json['beginTime']),
    );
  }

  final int activityId, signId;
  final int? buttonType;
  final String name, buttonName, beginTime;
}
