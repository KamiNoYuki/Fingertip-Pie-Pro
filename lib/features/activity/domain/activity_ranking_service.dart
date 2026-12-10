import '../data/models/activity.dart';
import '../data/models/cancellation_check.dart';
import '../data/models/enrollment_info.dart';
import 'activity_business_state.dart';

class ActivityRankingService {
  const ActivityRankingService();

  static const upcomingWindow = Duration(minutes: 10);
  static const imminentRegistrationWindow = Duration(minutes: 5);
  static const countdownWindow = Duration(hours: 24);

  List<RankedActivity> rank(List<Activity> activities, DateTime now) {
    final ranked = <_IndexedRankedActivity>[];
    for (var index = 0; index < activities.length; index++) {
      final activity = activities[index];
      ranked.add(
        _IndexedRankedActivity(
          index: index,
          ranked: RankedActivity(
            activity: activity,
            state: evaluate(activity, now),
          ),
        ),
      );
    }
    ranked.sort(_compare);
    return ranked.map((item) => item.ranked).toList(growable: false);
  }

  ActivityBusinessState evaluate(
    Activity activity,
    DateTime now, {
    EnrollmentInfo? enrollment,
    CancellationCheck? cancellation,
    bool allowLiveEnrollmentEntry = false,
  }) {
    final localNow = now.toLocal();
    final begin = activity.enrollBeginAt?.toLocal();
    final end = activity.enrollEndAt?.toLocal();
    final activityStatus = _activityStatus(activity.status);
    final activityTimeState = _activityTimeState(activity, localNow);
    final capacity = ActivityCapacity(
      activity.applicantsNumber,
      activity.totalNumber,
    );
    final remainingSlots = capacity.remaining;
    final isPending = activityStatus == ActivityStatus.pending;

    Duration? startsIn;
    RegistrationTimeState registrationTimeState;
    if (begin == null || end == null || end.isBefore(begin)) {
      registrationTimeState = RegistrationTimeState.unknown;
    } else if (localNow.isBefore(begin)) {
      startsIn = begin.difference(localNow);
      registrationTimeState = isPending && startsIn < upcomingWindow
          ? RegistrationTimeState.upcomingSoon
          : RegistrationTimeState.upcoming;
    } else if (localNow.isAfter(end)) {
      registrationTimeState = RegistrationTimeState.ended;
    } else if ((isPending || activityStatus == ActivityStatus.active) &&
        (activity.canEnroll == true || allowLiveEnrollmentEntry)) {
      // U7: an in-progress activity (status 5) with an open window can be
      // signed up for, not only a pending one (status 4). This only opens
      // the client flow. `_enroll` must still refresh detail,
      // getEnrollType, verifyEnroll, and confirmEnroll before submission.
      registrationTimeState = RegistrationTimeState.open;
    } else {
      registrationTimeState = RegistrationTimeState.unavailable;
    }

    final enrollmentStatus = _enrollmentStatus(activity, enrollment);
    final isRegistered = enrollmentStatus == EnrollmentStatus.registered;
    final cancelState = _cancelState(
      activity: activity,
      now: localNow,
      activityStatus: activityStatus,
      activityTimeState: activityTimeState,
      enrollmentStatus: enrollmentStatus,
      enrollment: enrollment,
      cancellation: cancellation,
    );
    final action = _actionState(
      activity: activity,
      activityTimeState: activityTimeState,
      registrationTimeState: registrationTimeState,
      enrollmentStatus: enrollmentStatus,
      cancelState: cancelState,
      enrollment: enrollment,
    );
    final isRegistrationWindowOpen =
        (isPending || activityStatus == ActivityStatus.active) &&
        begin != null &&
        end != null &&
        !end.isBefore(begin) &&
        !localNow.isBefore(begin) &&
        !localNow.isAfter(end);
    final isCapacityFull =
        capacity.current != null &&
        capacity.total != null &&
        capacity.current! >= capacity.total!;
    final priority = switch (registrationTimeState) {
      RegistrationTimeState.upcomingSoon || RegistrationTimeState.upcoming =>
        startsIn! < imminentRegistrationWindow
            ? ActivityRankingPriority.upcomingSoon
            : ActivityRankingPriority.upcomingLater,
      RegistrationTimeState.open when !isRegistered && !isCapacityFull =>
        ActivityRankingPriority.open,
      _ when isRegistrationWindowOpen && !isRegistered && isCapacityFull =>
        ActivityRankingPriority.openFull,
      _ when isRegistered => ActivityRankingPriority.registered,
      _ => ActivityRankingPriority.other,
    };

    return ActivityBusinessState(
      activityStatus: activityStatus,
      activityTimeState: activityTimeState,
      registrationTimeState: registrationTimeState,
      enrollmentStatus: enrollmentStatus,
      cancelEnrollmentState: cancelState,
      action: action.action,
      actionLabel: action.label,
      actionEnabled: action.enabled,
      remainingSlots: remainingSlots,
      isRegistered: isRegistered,
      rankingPriority: priority,
      slotWarningLevel: capacity.warningLevel,
      registrationStartsIn: startsIn,
      presentation: _presentation(activity, localNow, enrollment),
    );
  }

  DateTime? nextRefreshAt(List<Activity> activities, DateTime now) {
    final localNow = now.toLocal();
    DateTime? next;
    void consider(DateTime candidate) {
      if (!candidate.isAfter(localNow)) return;
      if (next == null || candidate.isBefore(next!)) next = candidate;
    }

    for (final activity in activities) {
      final begin = activity.enrollBeginAt?.toLocal();
      if (begin != null) {
        consider(begin.subtract(countdownWindow));
        consider(
          begin.subtract(upcomingWindow).add(const Duration(milliseconds: 1)),
        );
        consider(
          begin
              .subtract(imminentRegistrationWindow)
              .add(const Duration(milliseconds: 1)),
        );
        consider(begin);
      }
      final end = activity.enrollEndAt?.toLocal();
      if (end != null) {
        consider(end.subtract(countdownWindow));
        consider(end.add(const Duration(milliseconds: 1)));
      }
      final start = activity.startsAt?.toLocal();
      if (start != null) consider(start);
      final activityEnd = activity.endsAt?.toLocal();
      if (activityEnd != null) {
        consider(activityEnd.add(const Duration(milliseconds: 1)));
      }
    }
    return next;
  }

  int _compare(_IndexedRankedActivity a, _IndexedRankedActivity b) {
    final aValid = _hasSortableSchedule(a.ranked.activity);
    final bValid = _hasSortableSchedule(b.ranked.activity);
    if (aValid != bValid) return aValid ? -1 : 1;
    if (!aValid) return a.index.compareTo(b.index);
    final priority = a.ranked.state.rankingPriority.index.compareTo(
      b.ranked.state.rankingPriority.index,
    );
    if (priority != 0) return priority;

    final state = a.ranked.state;
    final other = b.ranked.state;
    if (state.rankingPriority == ActivityRankingPriority.upcomingSoon ||
        state.rankingPriority == ActivityRankingPriority.upcomingLater) {
      final byDistance = state.registrationStartsIn!.compareTo(
        other.registrationStartsIn!,
      );
      if (byDistance != 0) return byDistance;
    }
    if (state.rankingPriority == ActivityRankingPriority.open) {
      final bySlots = _nullableIntCompare(
        state.remainingSlots,
        other.remainingSlots,
      );
      if (bySlots != 0) return bySlots;
      final byEnd = _nullableDateCompare(
        a.ranked.activity.enrollEndAt,
        b.ranked.activity.enrollEndAt,
      );
      if (byEnd != 0) return byEnd;
    }
    if (state.rankingPriority == ActivityRankingPriority.openFull) {
      final byStart = _nullableDateCompare(
        a.ranked.activity.startsAt,
        b.ranked.activity.startsAt,
      );
      if (byStart != 0) return byStart;
    }
    if (state.rankingPriority == ActivityRankingPriority.registered) {
      final byActivityState = _registeredPriority(state)
          .compareTo(_registeredPriority(other));
      if (byActivityState != 0) return byActivityState;
      final activity = a.ranked.activity;
      final otherActivity = b.ranked.activity;
      final byTime = switch (state.activityTimeState) {
        ActivityTimeState.upcoming => _nullableDateCompare(
          activity.startsAt,
          otherActivity.startsAt,
        ),
        ActivityTimeState.inProgress => _nullableDateCompare(
          activity.endsAt,
          otherActivity.endsAt,
        ),
        ActivityTimeState.ended => _nullableDateCompare(
          activity.enrollBeginAt,
          otherActivity.enrollBeginAt,
          descending: true,
        ),
        _ => 0,
      };
      if (byTime != 0) return byTime;
    }
    if (state.rankingPriority == ActivityRankingPriority.other &&
        (state.activityTimeState == ActivityTimeState.inProgress ||
            state.activityTimeState == ActivityTimeState.ended)) {
      final byStart = _nullableDateCompare(
        a.ranked.activity.startsAt,
        b.ranked.activity.startsAt,
      );
      if (byStart != 0) return byStart;
    }
    return a.index.compareTo(b.index);
  }

  static bool _hasSortableSchedule(Activity activity) {
    final start = activity.startsAt;
    final end = activity.endsAt;
    final name = activity.statusName?.trim() ?? '';
    return const [4, 5, 6, 8].contains(activity.status) &&
        start != null &&
        (end == null || !end.isBefore(start)) &&
        (activity.status != 4 || name.isEmpty || name == '待开始') &&
        (activity.status != 5 || name.isEmpty || name == '进行中');
  }

  static int _registeredPriority(ActivityBusinessState state) =>
      switch (state.activityTimeState) {
        ActivityTimeState.upcoming => 0,
        ActivityTimeState.inProgress => 1,
        ActivityTimeState.ended => 2,
        _ => 3,
      };

  static int _nullableDateCompare(
    DateTime? a,
    DateTime? b, {
    bool descending = false,
  }) {
    if (a == null) return b == null ? 0 : 1;
    if (b == null) return -1;
    return descending ? b.compareTo(a) : a.compareTo(b);
  }

  static int _nullableIntCompare(int? a, int? b) {
    if (a == null) return b == null ? 0 : 1;
    if (b == null) return -1;
    return a.compareTo(b);
  }

  static ActivityStatus _activityStatus(int? status) => switch (status) {
    4 => ActivityStatus.pending,
    5 => ActivityStatus.active,
    6 => ActivityStatus.reviewing,
    8 => ActivityStatus.completed,
    null => ActivityStatus.unknown,
    _ => ActivityStatus.other,
  };

  static ActivityTimeState _activityTimeState(Activity activity, DateTime now) {
    final begin = activity.startsAt?.toLocal();
    final end = activity.endsAt?.toLocal();
    if (activity.status == 8) {
      return ActivityTimeState.ended;
    }
    if (begin == null || (end != null && end.isBefore(begin))) {
      return ActivityTimeState.unknown;
    }
    if (end != null && now.isAfter(end)) return ActivityTimeState.ended;
    if (!now.isBefore(begin) && end != null && !now.isAfter(end)) {
      return ActivityTimeState.inProgress;
    }
    if (now.isBefore(begin)) return ActivityTimeState.upcoming;
    if (activity.status == 5) return ActivityTimeState.inProgress;
    return ActivityTimeState.unknown;
  }

  static EnrollmentStatus _enrollmentStatus(
    Activity activity,
    EnrollmentInfo? enrollment,
  ) {
    final status = enrollment?.status;
    // Both legacy status=1 and documented status=2 indicate an application;
    // cancellation review still follows the server's explicit display text.
    if (status == 1 ||
        status == '1' ||
        status == 2 ||
        status == '2' ||
        _hasExplicitPendingCancellationLabel(enrollment) ||
        activity.participates == true) {
      return EnrollmentStatus.registered;
    }
    if (enrollment != null || activity.participates == false) {
      return EnrollmentStatus.notRegistered;
    }
    return EnrollmentStatus.unknown;
  }

  static CancelEnrollmentState _cancelState({
    required Activity activity,
    required DateTime now,
    required ActivityStatus activityStatus,
    required ActivityTimeState activityTimeState,
    required EnrollmentStatus enrollmentStatus,
    required EnrollmentInfo? enrollment,
    required CancellationCheck? cancellation,
  }) {
    if (enrollmentStatus != EnrollmentStatus.registered) {
      return CancelEnrollmentState.notRegistered;
    }
    // `cancelStatus` and `canceled` do not yet have a documented value
    // domain. The only safe pending signal is the server's explicit display
    // text; arbitrary raw values must continue through the normal fallback.
    if (_hasExplicitPendingCancellationLabel(enrollment)) {
      return CancelEnrollmentState.pendingReview;
    }
    if (activityTimeState == ActivityTimeState.ended ||
        activityStatus != ActivityStatus.pending ||
        activity.cancellationEnabled != 1) {
      return CancelEnrollmentState.expired;
    }
    final timeLimit = activity.cancellationTimeLimitHours;
    if (timeLimit == null ||
        activity.startsAt == null ||
        !now.isBefore(
          activity.startsAt!.toLocal().subtract(Duration(hours: timeLimit)),
        )) {
      return CancelEnrollmentState.expired;
    }
    if (_isPendingApplication(enrollment)) {
      return CancelEnrollmentState.allowed;
    }
    if (cancellation == null) return CancelEnrollmentState.checking;
    return cancellation.canCancel
        ? CancelEnrollmentState.allowed
        : CancelEnrollmentState.denied;
  }

  bool requiresCancellationReason(
    Activity activity,
    EnrollmentInfo enrollment,
  ) =>
      activity.cancellationReviewRequired == 1 &&
      !_isPendingApplication(enrollment);

  static bool _isPendingApplication(EnrollmentInfo? enrollment) =>
      enrollment?.status == 1 || enrollment?.status == '1';

  static bool _hasExplicitPendingCancellationLabel(
    EnrollmentInfo? enrollment,
  ) => const [
    '取消审核中',
    '取消报名审核中',
    '取消报名审核中~',
  ].contains(enrollment?.statusName?.trim());

  static _ActionState _actionState({
    required Activity activity,
    required ActivityTimeState activityTimeState,
    required RegistrationTimeState registrationTimeState,
    required EnrollmentStatus enrollmentStatus,
    required CancelEnrollmentState cancelState,
    required EnrollmentInfo? enrollment,
  }) {
    if (enrollmentStatus == EnrollmentStatus.registered &&
        cancelState == CancelEnrollmentState.pendingReview) {
      return const _ActionState(ActivityAction.cancelPending, '取消报名审核中', false);
    }
    if (activityTimeState == ActivityTimeState.ended || activity.status == 8) {
      return const _ActionState(ActivityAction.activityEnded, '活动已结束', false);
    }
    if (enrollmentStatus == EnrollmentStatus.registered) {
      if (cancelState == CancelEnrollmentState.allowed) {
        return const _ActionState(
          ActivityAction.cancelEnrollment,
          '取消报名',
          true,
        );
      }
      final statusLabel = enrollment?.statusName?.trim();
      return _ActionState(
        ActivityAction.registered,
        statusLabel?.isNotEmpty == true ? statusLabel! : '已报名',
        false,
      );
    }
    if (enrollment?.isEnrollNotes?.trim() == '活动人数已满') {
      return const _ActionState(ActivityAction.unavailable, '活动人数已满', false);
    }
    return switch (registrationTimeState) {
      RegistrationTimeState.upcomingSoon || RegistrationTimeState.upcoming
          when activity.status == 4 &&
              activityTimeState == ActivityTimeState.upcoming &&
              (activity.statusName?.trim().isNotEmpty != true ||
                  activity.statusName!.trim() == '待开始') =>
        const _ActionState(ActivityAction.configureEnrollment, '提前配置报名', true),
      RegistrationTimeState.open
          when (activityTimeState == ActivityTimeState.upcoming &&
                  (activity.statusName?.trim().isNotEmpty != true ||
                      activity.statusName!.trim() == '待开始')) ||
              // U7: an in-progress activity (status 5) with an open window
              // reaches the same enroll action as a pending one.
              (activityTimeState == ActivityTimeState.inProgress &&
                  (activity.statusName?.trim().isNotEmpty != true ||
                      activity.statusName!.trim() == '进行中')) =>
        const _ActionState(ActivityAction.enroll, '立即报名', true),
      RegistrationTimeState.ended => const _ActionState(
        ActivityAction.registrationEnded,
        '报名已结束',
        false,
      ),
      _ => _ActionState(
        ActivityAction.unavailable,
        enrollment?.isEnrollNotes?.trim().isNotEmpty == true
            ? enrollment!.isEnrollNotes!.trim()
            : activity.statusName?.trim().isNotEmpty == true
            ? activity.statusName!.trim()
            : '暂不可报名',
        false,
      ),
    };
  }

  static ActivityListPresentation _presentation(
    Activity activity,
    DateTime now,
    EnrollmentInfo? enrollment,
  ) {
    final personal = _personalPresentation(activity, enrollment);
    final capacity = ActivityCapacity(
      activity.applicantsNumber,
      activity.totalNumber,
    );
    final name = activity.statusName?.trim() ?? '';
    final tone = name.isEmpty
        ? ActivityDisplayTone.neutral
        : switch (activity.status) {
            5 when name == '进行中' => ActivityDisplayTone.ongoing,
            6 => ActivityDisplayTone.reviewing,
            8 => ActivityDisplayTone.finished,
            _ => ActivityDisplayTone.neutral,
          };
    final opens = activity.enrollBeginAt?.toLocal();
    final closes = activity.enrollEndAt?.toLocal();
    // A completed activity no longer needs a closed registration reminder.
    // Unknown participation and existing applications must not imply unregistered.
    final showRegistrationEnded =
        activity.status != 8 &&
        activity.participates == false &&
        !personal.suppressRecruitment &&
        opens != null &&
        closes != null &&
        !closes.isBefore(opens) &&
        now.isAfter(closes);
    // This describes the time window, not the user's eligibility to enroll.
    final showRegistrationOngoing =
        (activity.status == 4 || activity.status == 5) &&
        (name.isEmpty || name == (activity.status == 4 ? '待开始' : '进行中')) &&
        opens != null &&
        closes != null &&
        !closes.isBefore(opens) &&
        !now.isBefore(opens) &&
        !now.isAfter(closes);
    ActivityListPresentation result({
      ActivityListTimeHint hint = ActivityListTimeHint.none,
      DateTime? target,
      ActivityCapacityMode counts = ActivityCapacityMode.neutral,
    }) {
      final remaining = target?.difference(now);
      String? reminder;
      if (showRegistrationEnded) {
        reminder = '报名已结束';
      } else if (showRegistrationOngoing) {
        reminder = '报名进行中';
      } else if (hint == ActivityListTimeHint.opensCountdown &&
          remaining != null &&
          remaining > Duration.zero) {
        reminder = remaining > countdownWindow ? '报名待开启' : '即将开始报名';
      }
      return ActivityListPresentation(
        label: name.isEmpty ? '状态待确认' : name,
        tone: tone,
        personalLabel: personal.label,
        personalTone: personal.tone,
        registrationReminderLabel: reminder != name ? reminder : null,
        registrationReminderTone: showRegistrationEnded
            ? ActivityDisplayTone.finished
            : showRegistrationOngoing
            ? ActivityDisplayTone.registering
            : ActivityDisplayTone.upcoming,
        timeHint: hint,
        timeTarget: target,
        capacityMode: counts,
        evaluatedAt: now,
        warningLevel: counts == ActivityCapacityMode.remaining
            ? capacity.warningLevel
            : SlotWarningLevel.unknown,
      );
    }

    final status = activity.status;
    if (status == 8 || status == 6) {
      return result(counts: ActivityCapacityMode.applicants);
    }
    if (status != 4 && status != 5) {
      return result();
    }
    if (name.isNotEmpty && name != (status == 4 ? '待开始' : '进行中')) {
      return result();
    }
    final begin = activity.startsAt?.toLocal();
    final end = activity.endsAt?.toLocal();
    final validSchedule = begin != null && end != null && !end.isBefore(begin);
    if (status == 5 || (validSchedule && !now.isBefore(begin))) {
      return result(counts: ActivityCapacityMode.applicants);
    }
    if (begin == null ||
        !now.isBefore(begin) ||
        (end != null && end.isBefore(begin))) {
      return result(hint: ActivityListTimeHint.scheduleIncomplete);
    }

    if (opens == null || closes == null || closes.isBefore(opens)) {
      return result(hint: ActivityListTimeHint.registrationIncomplete);
    }
    if (now.isAfter(closes)) {
      return result(counts: ActivityCapacityMode.applicants);
    }
    if (now.isBefore(opens)) {
      return result(
        hint: !personal.suppressRecruitment
            ? ActivityListTimeHint.opensCountdown
            : ActivityListTimeHint.opensAt,
        target: opens,
        counts: personal.suppressRecruitment
            ? ActivityCapacityMode.ratio
            : ActivityCapacityMode.total,
      );
    }
    if (personal.suppressRecruitment) {
      return result(
        hint: ActivityListTimeHint.closesAt,
        target: closes,
        counts: ActivityCapacityMode.ratio,
      );
    }
    if (activity.canEnroll == false) {
      return result();
    }
    if (activity.canEnroll != true ||
        (capacity.current != null &&
            capacity.total != null &&
            capacity.current! >= capacity.total!)) {
      return result(hint: ActivityListTimeHint.closesAt, target: closes);
    }
    return result(
      hint: closes.difference(now) <= countdownWindow
          ? ActivityListTimeHint.closesCountdown
          : ActivityListTimeHint.closesAt,
      target: closes,
      counts: ActivityCapacityMode.remaining,
    );
  }

  static ({String? label, ActivityDisplayTone tone, bool suppressRecruitment})
  _personalPresentation(Activity activity, EnrollmentInfo? enrollment) {
    final name = enrollment?.statusName?.trim() ?? '';
    final status = enrollment?.status;
    final code = status is int
        ? status
        : status is String
        ? int.tryParse(status.trim())
        : null;
    final hasStatus = status != null && '$status'.trim().isNotEmpty;
    if (_hasExplicitPendingCancellationLabel(enrollment)) {
      return (
        label: name,
        tone: ActivityDisplayTone.reviewing,
        suppressRecruitment: true,
      );
    }
    final inactive = const ['已取消', '报名未通过', '未通过'].contains(name);
    if ((activity.participates == true && inactive) ||
        (code == 2 && name.isNotEmpty && name != '报名通过') ||
        (code == 1 && name == '报名通过')) {
      return (
        label: '个人状态待确认',
        tone: ActivityDisplayTone.neutral,
        suppressRecruitment: true,
      );
    }
    if (name.isNotEmpty) {
      return (
        label: name,
        tone: name == '报名通过'
            ? ActivityDisplayTone.registered
            : ActivityDisplayTone.neutral,
        suppressRecruitment: !inactive,
      );
    }
    if (code == 2) {
      return (
        label: '报名通过',
        tone: ActivityDisplayTone.registered,
        suppressRecruitment: true,
      );
    }
    if (code == 1) {
      return (
        label: '已有报名申请',
        tone: ActivityDisplayTone.neutral,
        suppressRecruitment: true,
      );
    }
    if (hasStatus) {
      return (
        label: '个人状态待确认',
        tone: ActivityDisplayTone.neutral,
        suppressRecruitment: true,
      );
    }
    return (
      label: activity.participates == true ? '已报名' : null,
      tone: ActivityDisplayTone.registered,
      suppressRecruitment: activity.participates == true,
    );
  }
}

class _ActionState {
  const _ActionState(this.action, this.label, this.enabled);

  final ActivityAction action;
  final String label;
  final bool enabled;
}

class _IndexedRankedActivity {
  const _IndexedRankedActivity({required this.index, required this.ranked});

  final int index;
  final RankedActivity ranked;
}
