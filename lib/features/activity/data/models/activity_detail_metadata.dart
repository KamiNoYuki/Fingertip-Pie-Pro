class ActivityContact {
  const ActivityContact({
    required this.name,
    this.phoneNumber,
    this.phoneHidden = false,
  });

  final String name;
  final String? phoneNumber;
  final bool phoneHidden;

  factory ActivityContact.fromJson(Map<String, dynamic> json) =>
      ActivityContact(
        name: '${json['name'] ?? ''}'.trim(),
        phoneNumber: _text(json['phoneNumber']),
        phoneHidden: !const [null, false, 0, ''].contains(json['hided']),
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'phoneNumber': phoneNumber,
    'hided': phoneHidden ? 1 : 0,
  };
}

class ActivityRoleRule {
  const ActivityRoleRule({
    this.role,
    this.roleName,
    this.score,
    this.type,
    this.typeName,
    this.totalNumber,
  });

  final int? role;
  final String? roleName;
  final num? score;
  final int? type;
  final String? typeName;
  final int? totalNumber;

  factory ActivityRoleRule.fromJson(Map<String, dynamic> json) =>
      ActivityRoleRule(
        role: _integer(json['role']),
        roleName: _text(json['roleName']),
        score: json['score'] is num ? json['score'] as num : null,
        type: _integer(json['type']),
        typeName: _text(json['typeName']),
        totalNumber: _integer(json['totalNumber']),
      );

  Map<String, dynamic> toJson() => {
    'role': role,
    'roleName': roleName,
    'score': score,
    'type': type,
    'typeName': typeName,
    'totalNumber': totalNumber,
  };
}

String? _text(dynamic value) {
  final text = '${value ?? ''}'.trim();
  return text.isEmpty ? null : text;
}

int? _integer(dynamic value) => switch (value) {
  int number => number,
  num number when number.isFinite && number == number.truncateToDouble() =>
    number.toInt(),
  String text => int.tryParse(text),
  _ => null,
};
