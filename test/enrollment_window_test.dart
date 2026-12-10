// 最小样例（已落到 test/，见 docs/testing/test-system.md）：
// 报名时间窗口边界 —— ActivityRankingService.evaluate
// 依据：lib/features/activity/domain/activity_ranking_service.dart
// “报名时间冲突”在本项目里没有独立的冲突检测函数，冲突语义落在
// enrollBeginAt/enrollEndAt 窗口与取消时限（cancellationTimeLimitHours）上，
// 本测试钉死窗口边界与取消截止点；如需真正的“两活动时间重叠”检测，
// 属于新增业务逻辑，需产品确认规则后单独实现，不在这里发明。
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/domain/activity_business_state.dart';
import 'package:fingertip_pie/features/activity/domain/activity_ranking_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = ActivityRankingService();
  final now = DateTime(2026, 9, 25, 12);

  Activity activity({
    required DateTime enrollBegin,
    required DateTime enrollEnd,
    DateTime? startsAt,
    int status = 4,
    bool canEnroll = false,
    int cancellationTimeLimitHours = 1,
  }) => Activity(
    id: 'a1',
    title: '测试活动',
    location: '校园',
    startsAt: startsAt ?? now.add(const Duration(hours: 2)),
    enrollBeginAt: enrollBegin,
    enrollEndAt: enrollEnd,
    status: status,
    canEnroll: canEnroll,
    cancellationEnabled: 1,
    cancellationTimeLimitHours: cancellationTimeLimitHours,
  );

  test('报名开始前 10 分钟内：upcomingSoon', () {
    final state = service.evaluate(
      activity(
        enrollBegin: now.add(const Duration(minutes: 7)),
        enrollEnd: now.add(const Duration(hours: 1)),
      ),
      now,
    );
    expect(state.registrationTimeState, RegistrationTimeState.upcomingSoon);
  });

  test('报名开始时刻恰好到达：窗口已开（open）', () {
    final state = service.evaluate(
      activity(
        enrollBegin: now,
        enrollEnd: now.add(const Duration(hours: 1)),
        canEnroll: true,
      ),
      now,
    );
    expect(state.registrationTimeState, RegistrationTimeState.open);
    expect(state.action, ActivityAction.enroll);
  });

  test('报名结束时刻之后：ended，不可报名', () {
    final state = service.evaluate(
      activity(
        enrollBegin: now.subtract(const Duration(hours: 2)),
        enrollEnd: now.subtract(const Duration(minutes: 1)),
      ),
      now,
    );
    expect(state.registrationTimeState, RegistrationTimeState.ended);
    expect(state.actionEnabled, isFalse);
  });

  test('已报名待审核且在取消截止点前：允许取消', () {
    // 活动 14:00 开始，取消时限 1 小时 → 截止点 13:00；now=12:00 未到
    final state = service.evaluate(
      activity(
        enrollBegin: now.subtract(const Duration(hours: 2)),
        enrollEnd: now.add(const Duration(hours: 1)),
        startsAt: now.add(const Duration(hours: 2)),
        canEnroll: true,
      ),
      now,
      enrollment: const EnrollmentInfo(status: 1, statusName: '审核中'),
    );
    expect(state.cancelEnrollmentState, CancelEnrollmentState.allowed);
    expect(state.action, ActivityAction.cancelEnrollment);
  });

  test('已报名且越过取消截止点：不可取消', () {
    // 活动 12:30 开始，取消时限 1 小时 → 截止点 11:30；now=12:00 已过
    final state = service.evaluate(
      activity(
        enrollBegin: now.subtract(const Duration(hours: 2)),
        enrollEnd: now.add(const Duration(hours: 1)),
        startsAt: now.add(const Duration(minutes: 30)),
        canEnroll: true,
      ),
      now,
      enrollment: const EnrollmentInfo(status: 2, statusName: '报名通过'),
    );
    expect(state.cancelEnrollmentState, CancelEnrollmentState.expired);
  });
}
