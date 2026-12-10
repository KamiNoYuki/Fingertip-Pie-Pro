import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/domain/activity_business_state.dart';
import 'package:fingertip_pie/features/activity/domain/activity_ranking_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = ActivityRankingService();
  final now = DateTime(2026, 10, 16, 16);
  final base = Activity(
    id: '42131',
    title: '解锁与室友的100件小事',
    location: '',
    status: 4,
    statusName: '待开始',
    startsAt: DateTime(2026, 10, 19, 9),
    endsAt: DateTime(2026, 10, 31, 18),
    enrollBeginAt: DateTime(2026, 10, 12, 20),
    enrollEndAt: DateTime(2026, 10, 16, 18),
    canEnroll: true,
    participates: false,
    applicantsNumber: 1180,
    totalNumber: 1200,
  );
  ActivityListPresentation display(
    Activity activity, [
    DateTime? at,
    EnrollmentInfo? personal,
  ]) =>
      service.evaluate(activity, at ?? now, enrollment: personal).presentation!;
  String? counts(Activity a, ActivityListPresentation p) => ActivityCapacity(
    a.applicantsNumber,
    a.totalNumber,
  ).summary(p.capacityMode);

  test(
    'registration reminder is independent of server state and time bounded',
    () {
      final pending = base.copyWith(
        enrollBeginAt: now.add(const Duration(hours: 1)),
        enrollEndAt: now.add(const Duration(hours: 2)),
        canEnroll: false,
      );
      final opens = pending.enrollBeginAt!;
      for (final (at, expected) in [
        (opens.subtract(const Duration(hours: 24, milliseconds: 1)), '报名待开启'),
        (opens.subtract(const Duration(hours: 24)), '即将开始报名'),
        (opens.subtract(const Duration(minutes: 10)), '即将开始报名'),
        (opens.subtract(const Duration(milliseconds: 1)), '即将开始报名'),
        (opens, '报名进行中'),
        (pending.enrollEndAt!, '报名进行中'),
        (pending.enrollEndAt!.add(const Duration(milliseconds: 1)), '报名已结束'),
      ]) {
        final p = display(pending, at);
        expect(p.label, '待开始');
        expect(p.registrationReminderLabel, expected, reason: '$at');
      }
      for (final a in [
        pending.copyWith(participates: true),
        pending.copyWith(status: 5, statusName: '进行中'),
        pending.copyWith(status: 6, statusName: '完结审核中'),
        pending.copyWith(status: 8, statusName: '已完结'),
        pending.copyWith(status: 99, statusName: '未知状态'),
        pending.copyWith(statusName: '服务器扩展状态'),
        pending.copyWith(startsAt: now),
        pending.copyWith(startsAt: null),
        pending.copyWith(endsAt: now.subtract(const Duration(days: 1))),
        pending.copyWith(enrollBeginAt: null),
        pending.copyWith(enrollEndAt: null),
        pending.copyWith(enrollEndAt: now),
      ]) {
        expect(
          display(a).registrationReminderLabel,
          isNull,
          reason: '${a.id} $a',
        );
      }
      for (final personal in [
        const EnrollmentInfo(status: 1),
        const EnrollmentInfo(status: 2, statusName: '报名通过'),
        const EnrollmentInfo(status: 2, statusName: '取消报名审核中~'),
        const EnrollmentInfo(status: 99),
      ]) {
        expect(
          display(pending, now, personal).registrationReminderLabel,
          isNull,
        );
      }
    },
  );

  test('malformed schedules sort last without changing their source order', () {
    final invalid = [
      base.copyWith(id: 'unknown', startsAt: null),
      base.copyWith(id: 'reversed', endsAt: DateTime(2026, 10, 1)),
      base.copyWith(id: 'status', status: 7),
      base.copyWith(id: 'name', statusName: '冲突文案'),
    ];
    expect(service.rank([...invalid, base], now).map((a) => a.activity.id), [
      base.id,
      ...invalid.map((a) => a.id),
    ]);
  });

  test(
    'day countdown keeps personal-application suppression and permissions',
    () {
      final pending = base.copyWith(
        enrollBeginAt: now.add(const Duration(days: 2)),
        enrollEndAt: now.add(const Duration(days: 3)),
        canEnroll: false,
      );
      final state = service.evaluate(pending, now);
      expect(state.presentation!.timeHint, ActivityListTimeHint.opensCountdown);
      expect(state.presentation!.registrationReminderLabel, '报名待开启');
      expect(state.isRegistrationOpen, isFalse);
      expect(state.action, ActivityAction.configureEnrollment);
      for (final personal in [
        const EnrollmentInfo(status: 1),
        const EnrollmentInfo(status: 2, statusName: '报名通过'),
        const EnrollmentInfo(status: 2, statusName: '取消报名审核中~'),
        const EnrollmentInfo(status: 99),
      ]) {
        final p = display(pending, now, personal);
        expect(p.timeHint, ActivityListTimeHint.opensAt);
        expect(p.registrationReminderLabel, isNull);
      }
      expect(
        display(pending.copyWith(participates: true)).timeHint,
        ActivityListTimeHint.opensAt,
      );
    },
  );

  test('ended reminder requires explicit nonparticipation across lifecycles', () {
    final at = base.enrollEndAt!.add(const Duration(milliseconds: 1));
    for (final (status, name) in [
      (4, '待开始'),
      (5, '进行中'),
      (6, '完结审核中'),
      (8, '已完结'),
      (99, '服务器扩展状态'),
      (null, null),
    ]) {
      for (final participates in [false, true, null]) {
        for (final canEnroll in [false, true, null]) {
          final a = base.copyWith(
            status: status,
            statusName: name,
            participates: participates,
            canEnroll: canEnroll,
          );
          final p = display(a, at);
          expect(p.label, name ?? '状态待确认');
          expect(
            p.registrationReminderLabel,
            participates == false && status != 8 ? '报名已结束' : null,
            reason:
                'status=$status participates=$participates canEnroll=$canEnroll',
          );
          if (participates == false && status != 8) {
            expect(p.registrationReminderTone, ActivityDisplayTone.finished);
          }
          expect(service.evaluate(a, at).actionEnabled, isFalse);
        }
      }
    }
    expect(
      display(base.copyWith(startsAt: null), at).registrationReminderLabel,
      '报名已结束',
    );
    for (final a in [
      base.copyWith(enrollBeginAt: null),
      base.copyWith(enrollEndAt: null),
      base.copyWith(
        enrollBeginAt: base.enrollEndAt!.add(const Duration(days: 1)),
      ),
    ]) {
      expect(display(a, at).registrationReminderLabel, isNull);
    }
    for (final personal in [
      const EnrollmentInfo(status: 1),
      const EnrollmentInfo(status: '1'),
      const EnrollmentInfo(status: 2),
      const EnrollmentInfo(statusName: '取消报名审核中~'),
      const EnrollmentInfo(status: 99),
      const EnrollmentInfo(statusName: '报名审核中'),
      const EnrollmentInfo(status: 2, statusName: '报名未通过'),
    ]) {
      expect(display(base, at, personal).registrationReminderLabel, isNull);
    }
    final canceled = display(base, at, const EnrollmentInfo(statusName: '已取消'));
    expect(canceled.registrationReminderLabel, '报名已结束');
    expect(canceled.personalLabel, '已取消');
    expect(
      display(base.copyWith(statusName: '报名已结束'), at).registrationReminderLabel,
      isNull,
    );
  });

  test('ongoing reminder describes the inclusive window without granting eligibility', () {
    for (final (status, name) in [(4, '待开始'), (5, '进行中')]) {
      for (final participates in [false, true, null]) {
        for (final canEnroll in [false, true, null]) {
          final a = base.copyWith(
            status: status,
            statusName: name,
            participates: participates,
            canEnroll: canEnroll,
          );
          for (final at in [a.enrollBeginAt!, now, a.enrollEndAt!]) {
            final state = service.evaluate(a, at);
            final p = state.presentation!;
            expect(p.registrationReminderLabel, '报名进行中');
            expect(p.registrationReminderTone, ActivityDisplayTone.registering);
            expect(p.label, name);
            expect(p.personalLabel, participates == true ? '已报名' : null);
            expect(
              state.isRegistrationOpen,
              (status == 4 || status == 5) && canEnroll == true,
            );
            expect(
              state.actionEnabled,
              status == 4 && canEnroll == true && participates != true,
            );
          }
        }
      }
    }
    for (final personal in [
      const EnrollmentInfo(status: 1),
      const EnrollmentInfo(status: 2),
      const EnrollmentInfo(statusName: '取消报名审核中~'),
      const EnrollmentInfo(status: 99),
    ]) {
      final p = display(base, now, personal);
      expect(p.registrationReminderLabel, '报名进行中');
      expect(p.personalLabel, isNotNull);
      expect(p.timeHint, isNot(ActivityListTimeHint.closesCountdown));
    }
    for (final a in [
      base.copyWith(enrollBeginAt: null),
      base.copyWith(enrollEndAt: null),
      base.copyWith(
        enrollBeginAt: base.enrollEndAt!.add(const Duration(days: 1)),
      ),
      base.copyWith(status: 6, statusName: '完结审核中'),
      base.copyWith(status: 8, statusName: '已完结'),
      base.copyWith(status: 99, statusName: '扩展状态'),
      base.copyWith(statusName: '冲突状态'),
    ]) {
      expect(display(a).registrationReminderLabel, isNull);
    }
    expect(
      display(base.copyWith(statusName: '报名进行中')).registrationReminderLabel,
      isNull,
    );
  });

  // 文档第7节的最小字段投影；回放时钟不是抓包时刻。
  final samples = [
    (
      '41027',
      30,
      30,
      false,
      false,
      DateTime(2026, 9, 28, 12, 30),
      DateTime(2026, 9, 30, 18, 30),
      '待开始',
      '报名 30 / 30',
    ),
    (
      '41103',
      300,
      330,
      true,
      false,
      DateTime(2026, 9, 27, 14),
      DateTime(2026, 9, 27, 18),
      '待开始',
      '剩余30人',
    ),
    (
      '41352',
      7,
      12,
      false,
      false,
      DateTime(2026, 9, 24, 13),
      DateTime(2026, 9, 24, 18),
      '待开始',
      '报名 7 / 12',
    ),
    (
      '41291',
      12,
      12,
      false,
      false,
      DateTime(2026, 9, 24, 13),
      DateTime(2026, 9, 24, 18),
      '待开始',
      '报名 12 / 12',
    ),
    (
      '41110',
      2733,
      3000,
      false,
      false,
      DateTime(2026, 9, 24, 13),
      DateTime(2026, 9, 30, 18),
      '待开始',
      '报名 2733 / 3000',
    ),
    (
      '40271',
      60,
      60,
      false,
      false,
      DateTime(2026, 9, 24, 13),
      DateTime(2026, 9, 24, 18),
      '待开始',
      '报名 60 / 60',
    ),
    (
      '40801',
      581,
      600,
      false,
      true,
      DateTime(2026, 9, 29),
      DateTime(2026, 10, 15),
      '待开始',
      '报名581人',
    ),
    (
      '40442',
      78,
      100,
      false,
      true,
      DateTime(2026, 9, 23),
      DateTime(2026, 10, 9),
      '待开始',
      '报名78人',
    ),
    (
      '40371',
      50,
      50,
      false,
      false,
      DateTime(2026, 9, 17),
      DateTime(2026, 10, 7),
      '待开始',
      '报名50人',
    ),
    (
      '40420',
      200,
      200,
      false,
      true,
      DateTime(2026, 9, 15),
      DateTime(2026, 9, 24, 18),
      '待开始',
      '报名200人',
    ),
  ];
  for (final sample in samples) {
    test('S1 ${sample.$1} two fixed replay clocks', () {
      final a = base.copyWith(
        id: sample.$1,
        applicantsNumber: sample.$2,
        totalNumber: sample.$3,
        canEnroll: sample.$4,
        participates: sample.$5,
        startsAt: sample.$6,
        endsAt: sample.$7,
        enrollBeginAt: DateTime(2026, 9, 21),
        enrollEndAt: sample.$1 == '40801'
            ? DateTime(2026, 9, 23)
            : DateTime(2026, 9, 25),
      );
      final first = display(a, DateTime(2026, 9, 24, 10));
      final second = display(a, DateTime(2026, 10, 16));
      expect(first.label, sample.$8);
      expect(counts(a, first), sample.$9);
      expect(second.label, '待开始');
      expect(counts(a, second), '报名${sample.$2}人');
      for (final p in [first, second]) {
        expect(p.personalLabel, sample.$5 ? '已报名' : null);
      }
    });
  }

  final registered = base.copyWith(
    id: '42594',
    title: '宿舍八段锦打卡活动',
    startsAt: DateTime(2026, 10, 16, 18),
    endsAt: DateTime(2026, 11, 1, 14),
    enrollBeginAt: DateTime(2026, 10, 15, 12),
    enrollEndAt: DateTime(2026, 10, 16, 17, 30),
    canEnroll: false,
    participates: true,
    applicantsNumber: 2756,
    totalNumber: 3000,
  );
  final s2 = [
    (base, now, '待开始', null, '剩余20人'),
    (registered, now, '待开始', '已报名', '报名 2756 / 3000'),
    (
      registered,
      DateTime(2026, 10, 16, 17, 30),
      '待开始',
      '已报名',
      '报名 2756 / 3000',
    ),
    (registered, DateTime(2026, 10, 16, 17, 30, 0, 1), '待开始', '已报名', '报名2756人'),
    (base, DateTime(2026, 10, 16, 18), '待开始', null, '剩余20人'),
    (base, DateTime(2026, 10, 16, 18, 0, 0, 1), '待开始', null, '报名1180人'),
    (registered, DateTime(2026, 10, 16, 18), '待开始', '已报名', '报名2756人'),
    (base, DateTime(2026, 10, 19, 9), '待开始', null, '报名1180人'),
  ];
  for (var i = 0; i < s2.length; i++) {
    test('S2 replay $i preserves lifecycle personal and capacity axes', () {
      final row = s2[i];
      final p = display(row.$1, row.$2);
      expect(p.label, row.$3);
      expect(p.personalLabel, row.$4);
      expect(counts(row.$1, p), row.$5);
      if (row.$4 != null) {
        expect(p.timeHint, isNot(ActivityListTimeHint.closesCountdown));
        expect(p.warningLevel, SlotWarningLevel.unknown);
      }
    });
  }

  test('server labels and tones survive activity time boundaries', () {
    final start = base.startsAt!;
    final end = base.endsAt!;
    for (final status in [4, 5]) {
      final activity = base.copyWith(
        status: status,
        statusName: status == 4 ? '待开始' : '进行中',
      );
      for (final at in [start, end, end.add(const Duration(milliseconds: 1))]) {
        final p = display(activity, at);
        expect(p.label, activity.statusName);
        expect(
          p.tone,
          status == 5
              ? ActivityDisplayTone.ongoing
              : ActivityDisplayTone.neutral,
        );
        expect(p.timeHint, ActivityListTimeHint.none);
        expect(counts(activity, p), '报名1180人');
      }
    }
  });

  test(
    'nonempty server labels win over codes and missing names stay neutral',
    () {
      for (final status in [null, 4, 5, 6, 8, 7, 9, 123]) {
        for (final name in [null, '', '  ', '  服务器活动状态  ']) {
          final a = base.copyWith(status: status, statusName: name);
          final p = display(a);
          final hasName = name?.trim().isNotEmpty == true;
          expect(p.label, hasName ? name!.trim() : '状态待确认');
          if (!hasName || ![6, 8].contains(status)) {
            expect(p.tone, ActivityDisplayTone.neutral);
          }
          if (![4, 5, 6, 8].contains(status)) {
            expect(service.evaluate(a, now).actionEnabled, isFalse);
          }
        }
      }
    },
  );

  test('lifecycle codes names and invalid schedules use safe presentation', () {
    for (final status in [null, 7, 9, 123]) {
      expect(
        display(base.copyWith(status: status, statusName: null)).label,
        '状态待确认',
      );
      expect(
        display(base.copyWith(status: status, statusName: '原始状态')).label,
        '原始状态',
      );
    }
    for (final row in [(8, '已完结'), (6, '完结审核中')]) {
      final p = display(
        base.copyWith(
          status: row.$1,
          statusName: row.$2,
          enrollBeginAt: now.add(const Duration(hours: 1)),
        ),
      );
      expect(p.label, row.$2);
      expect(p.timeHint, ActivityListTimeHint.none);
    }
    expect(display(base.copyWith(statusName: '未知文案')).label, '未知文案');
    expect(display(base.copyWith(status: 5)).label, '待开始');
    expect(display(base.copyWith(status: 5)).tone, ActivityDisplayTone.neutral);
    expect(display(base.copyWith(status: 5, statusName: null)).label, '状态待确认');
    for (final a in [
      base.copyWith(startsAt: null),
      base.copyWith(endsAt: base.startsAt!.subtract(const Duration(days: 1))),
      base.copyWith(
        startsAt: now.subtract(const Duration(days: 1)),
        endsAt: null,
      ),
    ]) {
      final p = display(a);
      expect(p.label, '待开始');
      expect(p.timeHint, ActivityListTimeHint.scheduleIncomplete);
      expect(
        service.evaluate(a, now).activityTimeState,
        ActivityTimeState.unknown,
      );
    }
    expect(display(base.copyWith(endsAt: null)).label, '待开始');
    final missing = base.copyWith(startsAt: null, participates: true);
    expect(
      service
          .evaluate(missing, now, enrollment: const EnrollmentInfo(status: 2))
          .cancelEnrollmentState,
      CancelEnrollmentState.expired,
    );
  });

  test(
    'registration boundary is inclusive and invalid intervals stay unknown',
    () {
      for (final a in [
        base.copyWith(enrollBeginAt: null),
        base.copyWith(enrollEndAt: null),
        base.copyWith(
          enrollBeginAt: base.enrollEndAt!.add(const Duration(seconds: 1)),
        ),
      ]) {
        expect(
          display(a).timeHint,
          ActivityListTimeHint.registrationIncomplete,
        );
        expect(
          service.evaluate(a, now).registrationTimeState,
          RegistrationTimeState.unknown,
        );
      }
      final start = base.enrollBeginAt!;
      final end = base.enrollEndAt!;
      expect(
        display(base, start.subtract(const Duration(milliseconds: 1))).label,
        '待开始',
      );
      for (final at in [
        start,
        end.subtract(const Duration(milliseconds: 1)),
        end,
      ]) {
        expect(display(base, at).label, '待开始');
        expect(service.evaluate(base, at).isRegistrationOpen, isTrue);
      }
      expect(
        display(base, end.add(const Duration(milliseconds: 1))).label,
        '待开始',
      );
      for (final delta in [
        const Duration(hours: 24, milliseconds: 1),
        const Duration(hours: 24),
        const Duration(hours: 23, minutes: 59),
      ]) {
        final p = display(base, start.subtract(delta));
        expect(p.timeHint, ActivityListTimeHint.opensCountdown);
        final open = display(base.copyWith(enrollEndAt: now.add(delta)));
        expect(
          open.timeHint,
          delta > ActivityRankingService.countdownWindow
              ? ActivityListTimeHint.closesAt
              : ActivityListTimeHint.closesCountdown,
        );
      }
      expect(
        service.nextRefreshAt([
          base,
        ], start.subtract(const Duration(hours: 25))),
        start.subtract(const Duration(hours: 24)),
      );
      expect(
        display(
          base.copyWith(applicantsNumber: 1200),
          end.add(const Duration(milliseconds: 1)),
        ).label,
        '待开始',
      );
      expect(
        display(
          base.copyWith(applicantsNumber: 1200),
          start.subtract(const Duration(hours: 25)),
        ).label,
        '待开始',
      );
    },
  );

  test(
    'all nine independent boolean combinations keep registered precedence',
    () {
      for (final canEnroll in [true, false, null]) {
        for (final participates in [true, false, null]) {
          final a = base.copyWith(
            canEnroll: canEnroll,
            participates: participates,
          );
          final p = display(a);
          expect(p.label, '待开始');
          expect(p.personalLabel, participates == true ? '已报名' : null);
          expect(
            p.capacityMode,
            participates == true
                ? ActivityCapacityMode.ratio
                : canEnroll == true
                ? ActivityCapacityMode.remaining
                : ActivityCapacityMode.neutral,
          );
        }
      }
    },
  );

  test(
    'personal evidence has independent labels without changing detail actions',
    () {
      final cases = [
        (const EnrollmentInfo(status: 1), '已有报名申请'),
        (const EnrollmentInfo(status: '1'), '已有报名申请'),
        (const EnrollmentInfo(status: 2), '报名通过'),
        (const EnrollmentInfo(status: '2'), '报名通过'),
        (const EnrollmentInfo(status: 99), '个人状态待确认'),
        (const EnrollmentInfo(statusName: '取消审核中'), '取消审核中'),
        (const EnrollmentInfo(statusName: '报名审核中'), '报名审核中'),
        (const EnrollmentInfo(status: 2, statusName: '报名未通过'), '个人状态待确认'),
      ];
      for (final row in cases) {
        final p = display(base, now, row.$1);
        expect(p.personalLabel, row.$2);
        expect(p.timeHint, isNot(ActivityListTimeHint.closesCountdown));
        expect(p.capacityMode, ActivityCapacityMode.ratio);
        final ended = display(
          base.copyWith(status: 8, statusName: '已完结'),
          now,
          row.$1,
        );
        expect(ended.label, '已完结');
        expect(ended.personalLabel, row.$2);
      }
      expect(
        display(
          base.copyWith(participates: true),
          now,
          const EnrollmentInfo(),
        ).personalLabel,
        '已报名',
      );
      expect(
        display(
          base.copyWith(participates: true),
          now,
          const EnrollmentInfo(statusName: '已取消'),
        ).personalLabel,
        '个人状态待确认',
      );
      expect(
        display(
          base.copyWith(status: 6),
          now,
          const EnrollmentInfo(status: 2),
        ).personalLabel,
        '报名通过',
      );
    },
  );

  test(
    'capacity preserves valid counts and only computes valid differences',
    () {
      for (final row in [(null, null), (-1, 10), (10, -1), (10, 0), (12, 10)]) {
        final c = ActivityCapacity(row.$1, row.$2);
        expect(c.remaining, isNull);
        expect(c.warningLevel, SlotWarningLevel.unknown);
      }
      expect(
        ActivityCapacity(12, 10).summary(ActivityCapacityMode.ratio),
        '报名 12 / 10',
      );
      expect(ActivityCapacity(0, 100).remaining, 100);
      expect(
        ActivityCapacity(null, 10).summary(ActivityCapacityMode.applicants),
        '名额10人',
      );
      expect(
        ActivityCapacity(10, null).summary(ActivityCapacityMode.neutral),
        '报名10人',
      );
      expect(
        ActivityCapacity(null, null).summary(ActivityCapacityMode.neutral),
        isNull,
      );
      expect(
        ActivityCapacity(9223372036854775806, 9223372036854775807).remaining,
        1,
      );
      for (final row in [
        (99, SlotWarningLevel.almostFull),
        (90, SlotWarningLevel.tight),
        (89, SlotWarningLevel.limited),
        (75, SlotWarningLevel.limited),
        (74, SlotWarningLevel.available),
      ]) {
        expect(ActivityCapacity(row.$1, 100).warningLevel, row.$2);
      }
      for (final current in [1200, 1201]) {
        final a = base.copyWith(applicantsNumber: current);
        expect(display(a).label, '待开始');
        expect(counts(a, display(a)), '报名 $current / 1200');
      }
      expect(
        display(base.copyWith(canEnroll: false, applicantsNumber: 1200)).label,
        '待开始',
      );
      expect(
        display(base.copyWith(canEnroll: false, applicantsNumber: 1201)).label,
        '待开始',
      );
    },
  );
}
