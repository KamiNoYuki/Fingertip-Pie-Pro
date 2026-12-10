import '../../domain/sign_json_truthiness.dart';

/// A preview, a checked entry awaiting activity fields, or a complete query.
class SignOutEvaluationRuleQuery {
  SignOutEvaluationRuleQuery({
    required this.activityId,
    required this.signId,
    required this.latitude,
    required this.longitude,
    required this.isEnrolled,
    required this.fileUrl,
    required this.fileName,
    required this.type,
    required this.isSignOuted,
    required this.checkOutType,
  }) : initialType = null {
    if (activityId <= 0 || signId <= 0) {
      throw ArgumentError('活动或签退批次无效');
    }
  }

  SignOutEvaluationRuleQuery.preview({
    required int activityId,
    required int signId,
  }) : this._entry(activityId, signId, null);

  SignOutEvaluationRuleQuery.checked({
    required int activityId,
    required int signId,
    int initialType = 2,
  }) : this._entry(activityId, signId, initialType);

  SignOutEvaluationRuleQuery._entry(
    this.activityId,
    this.signId,
    this.initialType,
  ) : latitude = null,
      longitude = null,
      isEnrolled = null,
      fileUrl = null,
      fileName = null,
      type = null,
      isSignOuted = null,
      checkOutType = null {
    if (activityId <= 0 || signId <= 0) {
      throw ArgumentError('活动或签退批次无效');
    }
  }

  final int activityId, signId;
  final int? initialType;
  final String? latitude, longitude, fileUrl, fileName;
  final int? isEnrolled, type, isSignOuted, checkOutType;

  SignOutEvaluationRuleQuery withWork(SignOutWork work) =>
      SignOutEvaluationRuleQuery(
        activityId: activityId,
        signId: signId,
        latitude: latitude,
        longitude: longitude,
        isEnrolled: isEnrolled,
        fileUrl: work.url,
        fileName: work.name,
        type: type,
        isSignOuted: isSignOuted,
        checkOutType: checkOutType,
      );

  Map<String, Object> toQueryParameters() => {
    'activityId': activityId,
    'signId': signId,
    'latitude': ?latitude,
    'longitude': ?longitude,
    'isEnrolled': ?isEnrolled,
    'fileUrl': ?fileUrl,
    'fileName': ?fileName,
    'type': ?type,
    'isSignOuted': ?isSignOuted,
    'checkOutType': ?checkOutType,
  };
}

class SignOutWork {
  const SignOutWork({required this.url, required this.name});

  final String url, name;
}

/// A rule read from the server.
class SignOutEvaluationRule {
  SignOutEvaluationRule._(this.fields);

  factory SignOutEvaluationRule.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! int ||
        (json['id'] as int) <= 0 ||
        json['itemName'] is! String ||
        json['type'] is! int) {
      throw const FormatException('evaluation rule');
    }
    return SignOutEvaluationRule._(_freezeMap(json));
  }

  /// Server fields are preserved as read-only data, not a ready submission.
  final Map<String, Object?> fields;
  int get id => fields['id'] as int;
  String get itemName => fields['itemName'] as String;
  int get type => fields['type'] as int;
}

/// Fields from the activity partial-fields endpoint.
class SignOutActivityFields {
  SignOutActivityFields.fromJson(Map<String, dynamic> json)
    : fields = _freezeMap(json);

  final Map<String, Object?> fields;

  /// Mirrors the 85-series mini program's activity-evaluate.loadActivity.
  SignOutEvaluationRuleQuery? prepareSubmission(
    SignOutEvaluationRuleQuery input,
  ) {
    final initialType = input.initialType;
    if (initialType == null) return null;
    final checkOutType = _integer(fields['checkOutType']);
    final signOuted = _integer(fields['signOuted']);
    final role = _integer(fields['participantRole']);
    final rules = fields['ruleList'];
    if (checkOutType == null ||
        !{0, 1, 2}.contains(checkOutType) ||
        signOuted == null ||
        !{0, 1}.contains(signOuted) ||
        role == null ||
        rules is! List ||
        rules.any((rule) => rule is! Map || _integer(rule['role']) == null)) {
      throw const FormatException('sign-out activity fields');
    }
    Map? roleRule;
    for (final rule in rules.cast<Map>()) {
      if (_integer(rule['role']) == role) {
        roleRule = rule;
        break;
      }
    }
    var requiresWork = 0;
    if (signJsonTruthy(roleRule?['signOut'])) {
      final isCaptain = _integer(fields['isCaptain']);
      if (isCaptain == null || !{0, 1}.contains(isCaptain)) {
        throw const FormatException('sign-out captain');
      }
      requiresWork = isCaptain;
    }
    return SignOutEvaluationRuleQuery(
      activityId: input.activityId,
      signId: input.signId,
      latitude: '',
      longitude: '',
      isEnrolled: requiresWork,
      fileUrl: '',
      fileName: '',
      type: signOuted == 0 ? 1 : (checkOutType == 2 ? 2 : initialType),
      isSignOuted: signOuted,
      checkOutType: checkOutType,
    );
  }

  static int? _integer(Object? value) => switch (value) {
    int number => number,
    String text => int.tryParse(text),
    bool flag => flag ? 1 : 0,
    _ => null,
  };
}

class SignOutEvaluationPreparation {
  const SignOutEvaluationPreparation({
    required this.activityFields,
    required this.rules,
    this.submissionQuery,
  });
  final SignOutActivityFields activityFields;
  final List<SignOutEvaluationRule> rules;
  final SignOutEvaluationRuleQuery? submissionQuery;
}

Map<String, Object?> _freezeMap(Map<String, dynamic> source) =>
    Map.unmodifiable(source.map((key, value) => MapEntry(key, _freeze(value))));

Object? _freeze(Object? value) {
  if (value == null || value is String || value is num || value is bool) {
    return value;
  }
  if (value is List) return List.unmodifiable(value.map(_freeze));
  if (value is Map<String, dynamic>) return _freezeMap(value);
  throw const FormatException('evaluation rule field');
}

/// Complete evaluation answers and the parameters used to load their rules.
class SignOutSubmission {
  SignOutSubmission({required this.query, required List<SignOutAnswer> answers})
    : answers = List.unmodifiable(answers) {
    if (query.latitude == null ||
        query.longitude == null ||
        query.isEnrolled == null ||
        query.fileUrl == null ||
        query.fileName == null ||
        query.type == null ||
        query.isSignOuted == null ||
        query.checkOutType == null ||
        (query.isEnrolled == 1 &&
            (query.fileUrl!.isEmpty || query.fileName!.isEmpty)) ||
        answers.map((answer) => answer.rule.id).toSet().length !=
            answers.length) {
      throw ArgumentError('签退提交参数不完整或评价项目重复');
    }
  }
  final SignOutEvaluationRuleQuery query;
  final List<SignOutAnswer> answers;

  Map<String, Object?> toJson() => {
    ...query.toQueryParameters(),
    // The successful captured JSON used numeric strings for these two IDs.
    'activityId': '${query.activityId}',
    'signId': '${query.signId}',
    'itemList': [
      for (final type in [1, 2])
        for (final answer in answers)
          if (answer.rule.type == type) answer.toJson(),
    ],
  };
}

/// Keeps the rule's server fields and attaches the answer and item ID.
class SignOutAnswer {
  SignOutAnswer({required this.rule, this.star, this.content}) {
    if ((rule.type != 1 && rule.type != 2) ||
        (rule.type == 1 &&
            (content != null || star == null || star! < 1 || star! > 5)) ||
        (rule.type == 2 &&
            (star != null ||
                content == null ||
                content!.trim().isEmpty ||
                content!.length > 500))) {
      throw ArgumentError('评价项目类型与输入不匹配');
    }
  }
  final SignOutEvaluationRule rule;
  final int? star;
  final String? content;

  Map<String, Object?> toJson() => {
    ...rule.fields,
    'itemId': rule.id,
    if (rule.type == 1 && star != null) 'star': star,
    if (rule.type == 2 && content != null) 'content': content,
  };
}
