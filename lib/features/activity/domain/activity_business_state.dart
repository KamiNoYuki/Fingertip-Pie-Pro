import '../data/models/activity.dart';

enum ActivityStatus { pending, active, reviewing, completed, other, unknown }

enum ActivityTimeState { upcoming, inProgress, ended, unknown }

enum RegistrationTimeState {
  upcomingSoon,
  upcoming,
  open,
  ended,
  unavailable,
  unknown,
}

enum EnrollmentStatus { notRegistered, registered, unknown }

enum CancelEnrollmentState {
  notRegistered,
  checking,
  allowed,
  pendingReview,
  expired,
  denied,
}

enum ActivityAction {
  configureEnrollment,
  enroll,
  cancelEnrollment,
  cancelPending,
  registrationUpcoming,
  registrationEnded,
  registered,
  activityEnded,
  unavailable,
}

enum SlotWarningLevel { available, limited, tight, almostFull, unknown }

enum ActivityRankingPriority {
  upcomingSoon,
  open,
  upcomingLater,
  openFull,
  registered,
  other,
}

class ActivityBusinessState {
  const ActivityBusinessState({
    required this.activityStatus,
    required this.activityTimeState,
    required this.registrationTimeState,
    required this.enrollmentStatus,
    required this.cancelEnrollmentState,
    required this.action,
    required this.actionLabel,
    required this.actionEnabled,
    required this.remainingSlots,
    required this.isRegistered,
    required this.rankingPriority,
    required this.slotWarningLevel,
    this.registrationStartsIn,
    this.presentation,
  });

  final ActivityStatus activityStatus;
  final ActivityTimeState activityTimeState;
  final RegistrationTimeState registrationTimeState;
  final EnrollmentStatus enrollmentStatus;
  final CancelEnrollmentState cancelEnrollmentState;
  final ActivityAction action;
  final String actionLabel;
  final bool actionEnabled;
  final int? remainingSlots;
  final bool isRegistered;
  final ActivityRankingPriority rankingPriority;
  final SlotWarningLevel slotWarningLevel;
  final Duration? registrationStartsIn;
  final ActivityListPresentation? presentation;

  bool get isOpeningWithinCountdownWindow =>
      registrationStartsIn != null &&
      registrationStartsIn! <= const Duration(hours: 24) &&
      registrationTimeState != RegistrationTimeState.open &&
      registrationTimeState != RegistrationTimeState.ended;
  bool get isRegistrationOpen =>
      registrationTimeState == RegistrationTimeState.open;
}

enum ActivityDisplayTone {
  neutral,
  upcoming,
  registering,
  registered,
  full,
  ongoing,
  finished,
  reviewing,
}

enum ActivityListTimeHint {
  none,
  scheduleIncomplete,
  registrationIncomplete,
  opensAt,
  closesAt,
  opensCountdown,
  closesCountdown,
}

enum ActivityCapacityMode { neutral, total, ratio, applicants, remaining }

class ActivityListPresentation {
  const ActivityListPresentation({
    required this.label,
    this.tone = ActivityDisplayTone.neutral,
    this.personalLabel,
    this.personalTone = ActivityDisplayTone.neutral,
    this.registrationReminderLabel,
    this.registrationReminderTone = ActivityDisplayTone.upcoming,
    this.timeHint = ActivityListTimeHint.none,
    this.timeTarget,
    this.capacityMode = ActivityCapacityMode.neutral,
    this.warningLevel = SlotWarningLevel.unknown,
    required this.evaluatedAt,
  });

  final String label;
  final ActivityDisplayTone tone;
  final String? personalLabel;
  final ActivityDisplayTone personalTone;
  final String? registrationReminderLabel;
  final ActivityDisplayTone registrationReminderTone;
  final ActivityListTimeHint timeHint;
  final DateTime? timeTarget;
  final ActivityCapacityMode capacityMode;
  final SlotWarningLevel warningLevel;
  final DateTime evaluatedAt;
}

class ActivityCapacity {
  ActivityCapacity(int? current, int? total)
    : current = current != null && current >= 0 ? current : null,
      total = total != null && total > 0 ? total : null;

  final int? current;
  final int? total;

  int? get remaining => current != null && total != null && current! <= total!
      ? total! - current!
      : null;

  SlotWarningLevel get warningLevel {
    final value = remaining;
    if (value == null) return SlotWarningLevel.unknown;
    if (value <= 1) return SlotWarningLevel.almostFull;
    final ratio = value / total!;
    if (ratio <= .1) return SlotWarningLevel.tight;
    if (ratio <= .25) return SlotWarningLevel.limited;
    return SlotWarningLevel.available;
  }

  String? summary(ActivityCapacityMode mode) {
    if (mode == ActivityCapacityMode.remaining && remaining != null) {
      return '剩余$remaining人';
    }
    if (mode == ActivityCapacityMode.total && total != null) {
      return '名额$total人';
    }
    if (mode != ActivityCapacityMode.applicants &&
        current != null &&
        total != null) {
      return '报名 $current / $total';
    }
    if (current != null) return '报名$current人';
    if (total != null) return '名额$total人';
    return null;
  }
}

class RankedActivity {
  const RankedActivity({required this.activity, required this.state});

  final Activity activity;
  final ActivityBusinessState state;
}
