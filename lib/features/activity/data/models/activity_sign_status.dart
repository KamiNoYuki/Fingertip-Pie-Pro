import 'sign_display_status.dart';
import '../../domain/sign_json_truthiness.dart';

/// An observation from an authorization query, not a confirmed sign result.
class SignAuthorizationObservation {
  const SignAuthorizationObservation({
    required this.authorizedBranch,
    this.missingNames,
  });
  final bool authorizedBranch;
  final List<String>? missingNames;

  factory SignAuthorizationObservation.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('isAuthorization')) {
      throw const FormatException('missing authorization value');
    }
    final raw = json['buttonList'];
    if (raw != null && (raw is! List || raw.any((item) => item is! String))) {
      throw const FormatException('buttonList');
    }
    return SignAuthorizationObservation(
      authorizedBranch: signJsonTruthy(json['isAuthorization']),
      missingNames: raw == null
          ? null
          : List<String>.unmodifiable((raw as List).cast<String>()),
    );
  }
}

class ActivitySignButton {
  const ActivitySignButton({
    this.id,
    this.name,
    this.buttonType,
    this.buttonStatus,
    this.displayButtonStatus,
    this.handleStatus,
    this.missSignNum,
    this.isHide,
    this.authorizedBranch = false,
  });
  final String? name;
  final int? id, buttonType, buttonStatus, handleStatus, missSignNum, isHide;

  /// Original detail-page JS truthiness branch, not a sign-out result.
  final bool authorizedBranch;

  /// Numeric text is used only for display; action checks retain raw integers.
  final int? displayButtonStatus;
  factory ActivitySignButton.fromJson(Map<String, dynamic> json) {
    int? integer(Object? value) => value is int ? value : null;
    return ActivitySignButton(
      id: integer(json['id']),
      name: json['name'] is String ? (json['name'] as String).trim() : null,
      buttonType: integer(json['buttonType']),
      buttonStatus: integer(json['buttonStatus']),
      displayButtonStatus: parseSignDisplayStatus(json['buttonStatus']),
      handleStatus: integer(json['handleStatus']),
      missSignNum: integer(json['missSignNum']),
      isHide: integer(json['isHide']),
      authorizedBranch: signJsonTruthy(json['buttonAuthorization']),
    );
  }
}

class ActivitySignRecord {
  const ActivitySignRecord({
    required this.name,
    required this.date,
    required this.status,
  });
  final String name, date;
  final int? status;
  factory ActivitySignRecord.fromJson(Map<String, dynamic> json) =>
      ActivitySignRecord(
        name: json['buttonName'] is String ? json['buttonName'] as String : '',
        date: json['signInDate'] is String ? json['signInDate'] as String : '',
        status: parseSignDisplayStatus(json['signInStatus']),
      );
}

class ActivitySignOutCheck {
  const ActivitySignOutCheck({
    required this.judgeSignOut,
    required this.missingNames,
    this.checkOutType,
    this.expectedReduceScore,
  });
  final int judgeSignOut;
  final List<String>? missingNames;
  final int? checkOutType;
  final int? expectedReduceScore;

  factory ActivitySignOutCheck.fromJson(Map<String, dynamic> json) {
    final judge = json['judgeSignOut'];
    if (judge is! int) throw const FormatException('judgeSignOut');
    final raw = json['buttonList'];
    if (raw != null && (raw is! List || raw.any((item) => item is! String))) {
      throw const FormatException('buttonList');
    }
    return ActivitySignOutCheck(
      judgeSignOut: judge,
      checkOutType: json['checkOutType'] is int
          ? json['checkOutType'] as int
          : null,
      expectedReduceScore: json['expectedReduceScore'] is int
          ? json['expectedReduceScore'] as int
          : null,
      missingNames: raw == null
          ? null
          : List<String>.unmodifiable((raw as List).cast<String>()),
    );
  }
}
