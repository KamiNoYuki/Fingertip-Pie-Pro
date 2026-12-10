/// A non-sensitive, in-memory choice made before an activity opens for
/// registration. It deliberately contains no capacity, qualification, or
/// personal data; those values must be revalidated by the server at submit.
class ActivityRegistrationDraft {
  const ActivityRegistrationDraft({
    required this.activityId,
    required this.currentUserId,
    required this.role,
    required this.enrollWay,
    required this.updatedAt,
    this.teamId,
    this.teamName,
    this.ruleFingerprint,
  });

  final String activityId;
  final String currentUserId;
  final int role;
  final int enrollWay;
  final int? teamId;
  final String? teamName;

  /// A client-side reminder that the detail's visible rule structure changed.
  /// It is never a qualification or capacity decision.
  final String? ruleFingerprint;
  final DateTime updatedAt;

  bool belongsTo(String accountId) => currentUserId == accountId;

  bool isExpired(DateTime now, {Duration maxAge = const Duration(hours: 24)}) =>
      now.difference(updatedAt) > maxAge;
}
