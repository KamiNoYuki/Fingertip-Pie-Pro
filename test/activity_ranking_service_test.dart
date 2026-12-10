import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/cancellation_check.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/domain/activity_business_state.dart';
import 'package:fingertip_pie/features/activity/domain/activity_ranking_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = ActivityRankingService();
  final now = DateTime(2026, 9, 25, 12);

  Activity activity(
    String id, {
    required DateTime enrollBegin,
    DateTime? enrollEnd,
    int status = 4,
    bool canEnroll = false,
    bool participates = false,
    int? total = 100,
    int? applicants = 0,
    DateTime? activityStart,
    DateTime? activityEnd,
    int cancellationEnabled = 1,
    int cancellationReviewRequired = 0,
    int cancellationTimeLimitHours = 1,
  }) => Activity(
    id: id,
    title: id,
    location: '校园',
    startsAt: activityStart ?? now.add(const Duration(hours: 2)),
    endsAt: activityEnd,
    enrollBeginAt: enrollBegin,
    enrollEndAt: enrollEnd ?? now.add(const Duration(hours: 1)),
    status: status,
    canEnroll: canEnroll,
    participates: participates,
    totalNumber: total,
    applicantsNumber: applicants,
    cancellationEnabled: cancellationEnabled,
    cancellationReviewRequired: cancellationReviewRequired,
    cancellationTimeLimitHours: cancellationTimeLimitHours,
  );

  test('ranks all business groups and their documented secondary keys', () {
    final result = service.rank([
      activity(
        'other',
        enrollBegin: now.subtract(const Duration(hours: 2)),
        status: 5,
      ),
      activity(
        'open-full-later',
        enrollBegin: now.subtract(const Duration(minutes: 5)),
        canEnroll: false,
        total: 50,
        applicants: 50,
        activityStart: now.add(const Duration(days: 3)),
      ),
      activity(
        'open-30',
        enrollBegin: now.subtract(const Duration(minutes: 2)),
        canEnroll: true,
        applicants: 70,
      ),
      activity(
        'registered',
        enrollBegin: now.subtract(const Duration(hours: 2)),
        participates: true,
      ),
      activity('later-7', enrollBegin: now.add(const Duration(minutes: 7))),
      activity(
        'open-full-sooner',
        enrollBegin: now.subtract(const Duration(minutes: 10)),
        canEnroll: true,
        total: 100,
        applicants: 100,
        activityStart: now.add(const Duration(days: 1)),
      ),
      activity(
        'open-full-overflow',
        enrollBegin: now.subtract(const Duration(minutes: 10)),
        canEnroll: false,
        total: 80,
        applicants: 85,
        activityStart: now.add(const Duration(days: 2)),
      ),
      activity('later-5', enrollBegin: now.add(const Duration(minutes: 5))),
      activity(
        'open-2',
        enrollBegin: now.subtract(const Duration(minutes: 1)),
        canEnroll: true,
        applicants: 98,
      ),
      activity('soon-4', enrollBegin: now.add(const Duration(minutes: 4))),
      activity('soon-1', enrollBegin: now.add(const Duration(minutes: 1))),
    ], now);

    expect(result.map((item) => item.activity.id), [
      'soon-1',
      'soon-4',
      'open-2',
      'open-30',
      'later-5',
      'later-7',
      'open-full-sooner',
      'open-full-overflow',
      'open-full-later',
      'registered',
      'other',
    ]);
  });

  test('ranks registered activities by lifecycle and relevant time', () {
    final result = service.rank([
      activity(
        'ended-old',
        enrollBegin: now.subtract(const Duration(days: 4)),
        status: 8,
        participates: true,
        activityStart: now.subtract(const Duration(days: 3)),
        activityEnd: now.subtract(const Duration(days: 2)),
      ),
      activity(
        'running-later',
        enrollBegin: now.subtract(const Duration(days: 1)),
        status: 5,
        participates: true,
        activityStart: now.subtract(const Duration(hours: 1)),
        activityEnd: now.add(const Duration(hours: 3)),
      ),
      activity(
        'upcoming-later',
        enrollBegin: now.subtract(const Duration(days: 1)),
        participates: true,
        activityStart: now.add(const Duration(hours: 4)),
      ),
      activity(
        'ended-recent',
        enrollBegin: now.subtract(const Duration(days: 3)),
        status: 8,
        participates: true,
        activityStart: now.subtract(const Duration(days: 2)),
        activityEnd: now.subtract(const Duration(hours: 1)),
      ),
      activity(
        'running-sooner',
        enrollBegin: now.subtract(const Duration(days: 1)),
        status: 5,
        participates: true,
        activityStart: now.subtract(const Duration(hours: 2)),
        activityEnd: now.add(const Duration(hours: 1)),
      ),
      activity(
        'upcoming-sooner',
        enrollBegin: now.subtract(const Duration(days: 1)),
        participates: true,
        activityStart: now.add(const Duration(hours: 2)),
      ),
    ], now);

    expect(result.map((item) => item.activity.id), [
      'upcoming-sooner',
      'upcoming-later',
      'running-sooner',
      'running-later',
      'ended-recent',
      'ended-old',
    ]);
  });

  test(
    'splits upcoming registrations at the 5-minute threshold and refreshes at the boundary',
    () {
      final item = activity(
        'boundary',
        enrollBegin: now.add(const Duration(minutes: 5)),
        canEnroll: true,
      );

      expect(
        service.evaluate(item, now).rankingPriority,
        ActivityRankingPriority.upcomingLater,
      );
      expect(
        service
            .evaluate(item, now.add(const Duration(milliseconds: 1)))
            .rankingPriority,
        ActivityRankingPriority.upcomingSoon,
      );
      expect(
        service
            .evaluate(item, now.add(const Duration(minutes: 5)))
            .rankingPriority,
        ActivityRankingPriority.open,
      );
      expect(
        service.nextRefreshAt([item], now),
        now.add(const Duration(milliseconds: 1)),
      );
    },
  );

  test(
    'keeps an already registered full open activity in the registered group',
    () {
      final item = activity(
        'registered-open-full',
        enrollBegin: now.subtract(const Duration(minutes: 1)),
        canEnroll: false,
        participates: true,
        total: 100,
        applicants: 100,
      );

      expect(
        service.evaluate(item, now).rankingPriority,
        ActivityRankingPriority.registered,
      );
    },
  );

  test('keeps an already registered open activity in the registered group', () {
    final item = activity(
      'registered-open',
      enrollBegin: now.subtract(const Duration(minutes: 1)),
      canEnroll: true,
      participates: true,
    );

    expect(
      service.evaluate(item, now).rankingPriority,
      ActivityRankingPriority.registered,
    );
  });

  test('allows a configuration-only action before registration opens', () {
    final item = activity(
      'preconfigure',
      enrollBegin: now.add(const Duration(minutes: 10)),
      canEnroll: true,
    );

    final before = service.evaluate(item, now);
    expect(before.action, ActivityAction.configureEnrollment);
    expect(before.actionLabel, '提前配置报名');
    expect(before.actionEnabled, isTrue);

    final atOpening = service.evaluate(
      item,
      now.add(const Duration(minutes: 10)),
    );
    expect(atOpening.action, ActivityAction.enroll);
  });

  test('opens the live validation path at the time boundary without reusing stale eligibility', () {
    final item = activity(
      'not-eligible',
      enrollBegin: now.subtract(const Duration(minutes: 1)),
      canEnroll: false,
    );

    expect(
      service.evaluate(item, now).registrationTimeState,
      RegistrationTimeState.unavailable,
    );
    final liveEntry = service.evaluate(
      item,
      now,
      allowLiveEnrollmentEntry: true,
    );
    expect(liveEntry.registrationTimeState, RegistrationTimeState.open);
    expect(liveEntry.action, ActivityAction.enroll);
  });

  test('keeps unknown remaining capacity after confirmed slot counts', () {
    final known = service.evaluate(
      activity(
        'known',
        enrollBegin: now,
        canEnroll: true,
        total: 10,
        applicants: 12,
      ),
      now,
    );
    final unknown = service.evaluate(
      activity(
        'unknown',
        enrollBegin: now,
        canEnroll: true,
        total: null,
        applicants: null,
      ),
      now,
    );

    expect(known.remainingSlots, isNull);
    expect(known.slotWarningLevel, SlotWarningLevel.unknown);
    expect(unknown.remainingSlots, isNull);
    expect(unknown.slotWarningLevel, SlotWarningLevel.unknown);
  });

  test('registration boundaries are inclusive and require both endpoints', () {
    final item = activity(
      'window',
      enrollBegin: now,
      enrollEnd: now.add(const Duration(hours: 1)),
      canEnroll: true,
    );

    expect(service.evaluate(item, now).action, ActivityAction.enroll);
    expect(
      service.evaluate(item, now.add(const Duration(hours: 1))).action,
      ActivityAction.enroll,
    );
    expect(
      service
          .evaluate(item, now.add(const Duration(hours: 1, milliseconds: 1)))
          .action,
      ActivityAction.registrationEnded,
    );
    expect(
      service
          .evaluate(item.copyWith(enrollEndAt: null), now)
          .registrationTimeState,
      RegistrationTimeState.unknown,
    );
  });

  test('activity time boundaries are inclusive and ending has priority', () {
    final item = activity(
      'activity-window',
      enrollBegin: now.subtract(const Duration(hours: 1)),
      enrollEnd: now.add(const Duration(hours: 3)),
      canEnroll: true,
      activityStart: now,
      activityEnd: now.add(const Duration(hours: 2)),
    );

    expect(
      service.evaluate(item, now).activityTimeState,
      ActivityTimeState.inProgress,
    );
    expect(
      service
          .evaluate(item, now.add(const Duration(hours: 2)))
          .activityTimeState,
      ActivityTimeState.inProgress,
    );
    final ended = service.evaluate(
      item,
      now.add(const Duration(hours: 2, milliseconds: 1)),
    );
    expect(ended.activityTimeState, ActivityTimeState.ended);
    expect(ended.action, ActivityAction.activityEnded);
  });

  test('registered action follows server cancellation eligibility', () {
    const enrollment = EnrollmentInfo(status: 2, statusName: '报名通过');
    const allowed = CancellationCheck(canCancel: true);
    final item = activity(
      'registered-cancel',
      enrollBegin: now.subtract(const Duration(hours: 1)),
      enrollEnd: now.add(const Duration(hours: 1)),
      activityStart: now.add(const Duration(hours: 2)),
      activityEnd: now.add(const Duration(hours: 4)),
    );

    final checking = service.evaluate(item, now, enrollment: enrollment);
    expect(checking.action, ActivityAction.registered);
    expect(checking.cancelEnrollmentState, CancelEnrollmentState.checking);

    final cancellable = service.evaluate(
      item,
      now,
      enrollment: enrollment,
      cancellation: allowed,
    );
    expect(cancellable.action, ActivityAction.cancelEnrollment);
    expect(cancellable.actionLabel, '取消报名');

    final denied = service.evaluate(
      item,
      now,
      enrollment: enrollment,
      cancellation: const CancellationCheck(canCancel: false),
    );
    expect(denied.action, ActivityAction.registered);
    expect(denied.cancelEnrollmentState, CancelEnrollmentState.denied);
  });

  test(
    'pending application follows activity cancellation rules without review',
    () {
      const enrollment = EnrollmentInfo(status: 1, statusName: '审核中');
      final item = activity(
        'pending-cancel',
        enrollBegin: now.subtract(const Duration(hours: 1)),
        enrollEnd: now.add(const Duration(hours: 1)),
      );

      final checking = service.evaluate(item, now, enrollment: enrollment);
      expect(checking.enrollmentStatus, EnrollmentStatus.registered);
      expect(checking.cancelEnrollmentState, CancelEnrollmentState.allowed);
      expect(checking.action, ActivityAction.cancelEnrollment);
      expect(checking.actionLabel, '取消报名');
      expect(service.requiresCancellationReason(item, enrollment), isFalse);
    },
  );

  test(
    'uses only an explicit server pending label for cancellation review',
    () {
      final item = activity(
        'cancel-pending',
        enrollBegin: now.subtract(const Duration(hours: 1)),
      );
      const pending = EnrollmentInfo(
        statusName: '取消审核中',
        cancelStatus: 'unverified-value',
        canceled: 0,
      );

      final state = service.evaluate(item, now, enrollment: pending);
      expect(state.enrollmentStatus, EnrollmentStatus.registered);
      expect(state.cancelEnrollmentState, CancelEnrollmentState.pendingReview);
      expect(state.action, ActivityAction.cancelPending);
      expect(state.actionLabel, '取消报名审核中');
      expect(state.actionEnabled, isFalse);
    },
  );

  test('pending cancellation labels override later cancellation checks', () {
    final item = activity(
      '43516',
      enrollBegin: now.subtract(const Duration(hours: 1)),
      total: 30,
      applicants: 30,
      cancellationReviewRequired: 1,
    );
    for (final label in ['取消审核中', '取消报名审核中', ' 取消报名审核中~ ']) {
      for (final status in [2, '2', null]) {
        final enrollment = EnrollmentInfo.fromJson({
          'approvalReason': '',
          'status': status,
          'statusName': label,
          'canceled': 0,
          'captained': 1,
          'isEnroll': false,
          'isEnrollNotes': '活动人数已满',
          'releaseDate': '',
          'cancelStatus': '',
          'cancelReason': '取消报名审核中~',
        });
        for (final cancellation in [
          null,
          const CancellationCheck(canCancel: true),
          const CancellationCheck(canCancel: false),
        ]) {
          final state = service.evaluate(
            item,
            now,
            enrollment: enrollment,
            cancellation: cancellation,
          );
          expect(state.enrollmentStatus, EnrollmentStatus.registered);
          expect(
            state.cancelEnrollmentState,
            CancelEnrollmentState.pendingReview,
          );
          expect(state.action, ActivityAction.cancelPending);
          expect(state.actionLabel, '取消报名审核中');
          expect(state.actionEnabled, isFalse);
          expect(state.presentation!.personalLabel, label.trim());
          expect(
            state.presentation!.personalTone,
            ActivityDisplayTone.reviewing,
          );
        }
      }
    }
  });

  test('does not infer cancellation review from unverified raw fields', () {
    final item = activity(
      'cancel-fallback',
      enrollBegin: now.subtract(const Duration(hours: 1)),
    );
    const enrollment = EnrollmentInfo(
      status: 2,
      statusName: '报名通过',
      cancelStatus: '1',
      canceled: 1,
      cancelReason: '取消报名审核中~',
    );

    final state = service.evaluate(
      item,
      now,
      enrollment: enrollment,
      cancellation: const CancellationCheck(canCancel: true),
    );
    expect(state.cancelEnrollmentState, CancelEnrollmentState.allowed);
    expect(state.action, ActivityAction.cancelEnrollment);
  });

  test('cancellation expires at the configured time limit', () {
    const enrollment = EnrollmentInfo(status: 2, statusName: '报名通过');
    final item = activity(
      'expired-cancel',
      enrollBegin: now.subtract(const Duration(hours: 1)),
      activityStart: now.add(const Duration(hours: 1)),
      cancellationTimeLimitHours: 2,
    );

    final state = service.evaluate(
      item,
      now,
      enrollment: enrollment,
      cancellation: const CancellationCheck(canCancel: true),
    );

    expect(state.cancelEnrollmentState, CancelEnrollmentState.expired);
    expect(state.action, ActivityAction.registered);
    expect(state.actionLabel, '报名通过');
  });

  test('approved application uses server eligibility and review rule', () {
    const enrollment = EnrollmentInfo(status: 2, statusName: '报名通过');
    final item = activity(
      'reviewed-cancel',
      enrollBegin: now.subtract(const Duration(hours: 1)),
      cancellationReviewRequired: 1,
    );

    final denied = service.evaluate(
      item,
      now,
      enrollment: enrollment,
      cancellation: const CancellationCheck(canCancel: false),
    );
    expect(denied.cancelEnrollmentState, CancelEnrollmentState.denied);
    expect(service.requiresCancellationReason(item, enrollment), isTrue);

    final disabled = service.evaluate(
      item.copyWith(cancellationEnabled: 0),
      now,
      enrollment: enrollment,
      cancellation: const CancellationCheck(canCancel: true),
    );
    expect(disabled.cancelEnrollmentState, CancelEnrollmentState.expired);
  });

  test('activity ending overrides registered cancellation', () {
    const enrollment = EnrollmentInfo(status: 2);
    const allowed = CancellationCheck(canCancel: true);
    final item = activity(
      'ended-registered',
      enrollBegin: now.subtract(const Duration(days: 1)),
      enrollEnd: now.add(const Duration(days: 1)),
      activityStart: now.subtract(const Duration(hours: 2)),
      activityEnd: now.subtract(const Duration(milliseconds: 1)),
    );
    final state = service.evaluate(
      item,
      now,
      enrollment: enrollment,
      cancellation: allowed,
    );

    expect(state.action, ActivityAction.activityEnded);
    expect(state.actionLabel, '活动已结束');
  });

  test(
    'terminal, unknown and conflicting states cannot create signup actions',
    () {
      for (final opensIn in [
        const Duration(minutes: 5),
        const Duration(minutes: -5),
      ]) {
        final base = activity('guard', enrollBegin: now.add(opensIn));
        for (final item in [
          base.copyWith(status: 6),
          base.copyWith(status: 8),
          base.copyWith(status: 99),
          base.copyWith(statusName: '进行中'),
        ]) {
          final evaluated = service.evaluate(
            item,
            now,
            enrollment: const EnrollmentInfo(isEnroll: false),
            allowLiveEnrollmentEntry: true,
          );
          expect(evaluated.action, isNot(ActivityAction.configureEnrollment));
          expect(evaluated.action, isNot(ActivityAction.enroll));
        }
      }
    },
  );
}
