import '../data/models/activity.dart';
import 'activity_registration_draft.dart';
import '../data/models/enrollment_type.dart';

typedef EnrollmentChoice = ({EnrollmentOption option, int enrollWay});

int? registrationTeamMemberLimit(EnrollmentOption option) =>
    option.teamSize == null || option.teamSize == 0
    ? option.totalNumber
    : option.teamSize;

/// Only documented signup combinations; capacity never chooses another role.
List<EnrollmentChoice> registrationChoices(List<EnrollmentOption> rules) {
  if (rules.isEmpty) throw const FormatException('服务器未返回可用的报名类型。');
  final choices = <(int, int), EnrollmentChoice>{};
  for (final rule in rules) {
    final ways = switch ((rule.role, rule.type)) {
      (2, 1) || (3, 1) => const [1],
      (2, 2) => const [2],
      (2, 3) => const [1, 2],
      _ => throw const FormatException('报名角色或方式暂无法确认，请刷新后重试。'),
    };
    for (final way in ways) {
      final key = (rule.role, way);
      final previous = choices[key]?.option;
      if (previous != null &&
          (previous.totalNumber != rule.totalNumber ||
              previous.teamSize != rule.teamSize ||
              previous.enrolled != rule.enrolled ||
              previous.activityId != rule.activityId)) {
        throw const FormatException('报名规则存在冲突，请刷新后重试。');
      }
      choices[key] = (option: rule, enrollWay: way);
    }
  }
  return choices.values.toList(growable: false);
}

List<EnrollmentOption> registrationDetailOptions(Activity activity) => [
  for (final rule in activity.enrollmentRules)
    if (rule.role == null || rule.type == null)
      throw const FormatException('活动报名规则不完整，请刷新后重试。')
    else if ((_present(rule.roleName) &&
            rule.roleName!.trim() != registrationRoleLabel(rule.role!)) ||
        (_present(rule.typeName) &&
            (rule.type == 1 && rule.typeName!.trim() != '个人' ||
                rule.type == 2 && rule.typeName!.trim() != '团队')))
      throw const FormatException('活动报名规则文案与类型冲突，请刷新后重试。')
    else
      EnrollmentOption(
        role: rule.role!,
        type: rule.type!,
        totalNumber: rule.totalNumber,
      ),
];

({EnrollmentOption option, int enrollWay})? registrationChoiceFromDraft(
  List<EnrollmentChoice> choices,
  ActivityRegistrationDraft? draft,
) {
  if (draft == null) return null;
  for (final choice in choices) {
    if (choice.option.role == draft.role &&
        choice.enrollWay == draft.enrollWay) {
      return choice;
    }
  }
  return null;
}

String registrationRuleFingerprint(Activity activity) => [
  activity.plate,
  activity.enrollBeginAt?.toUtc().toIso8601String(),
  activity.enrollEndAt?.toUtc().toIso8601String(),
  ...({
    for (final rule in activity.enrollmentRules)
      '${rule.role}:${rule.type}:${rule.totalNumber}',
  }.toList()..sort()),
].join('|');

bool sameRegistrationChoiceRules(
  List<EnrollmentChoice> before,
  List<EnrollmentChoice> after,
) {
  if (before.length != after.length) return false;
  return before.every(
    (old) => after.any(
      (next) =>
          old.option.role == next.option.role &&
          old.enrollWay == next.enrollWay &&
          (old.option.totalNumber == null ||
              next.option.totalNumber == null ||
              old.option.totalNumber == next.option.totalNumber),
    ),
  );
}

String registrationRoleLabel(int role) => switch (role) {
  2 => '参加者',
  3 => '观摩者',
  _ => '未知角色',
};
bool _present(String? value) => value?.trim().isNotEmpty == true;
