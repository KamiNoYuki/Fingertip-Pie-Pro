// P03 队列取消：只用模拟数据，不用真实活动、不用真实报名。
//
// 约束（用户 2026-11-21）：报名测试只能用模拟数据，不能用真实数据。
// 因此 P03 队列取消不走真机真实活动，改用假时钟 + 模拟 Activity / 草案 / 会话，
// 在测试里验证取消机制本身：
//   ① cancel() 把 waiting 任务置为 canceled；
//   ② 取消后即使开启时间已过，也不会派发（不产生报名提交记录）；
//   ③ 对照：未取消的 waiting 任务在开启时间过后会被派发（派发路径是通的，
//      前两项不是因为派发本身坏了才通过；派发后 _run() 因模拟用户为空而
//      失败，任务变 failed——这正是派发已执行的证明）。
//
// 注意：cancel 后「开启时间过」用假时钟 + 公开的 resume() 触发 _tick()，
// 不等真实 Timer（真实 Timer 按假时钟算出的 delay 是分钟级，测试不会等它）。

import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_queue_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_submission_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const userId = 'user-a';
  const activityId = 'mock-activity-1';
  final baseNow = DateTime(2026, 11, 21, 10, 0, 0);

  Activity mockActivity(DateTime opensAt) => Activity(
    id: activityId,
    title: '模拟活动',
    location: '模拟地点',
    enrollBeginAt: opensAt,
    enrollEndAt: opensAt.add(const Duration(hours: 1)),
  );

  ActivityRegistrationDraft mockDraft(DateTime updatedAt) =>
      ActivityRegistrationDraft(
        activityId: activityId,
        currentUserId: userId,
        role: 2,
        enrollWay: 1,
        teamId: 10,
        updatedAt: updatedAt,
        ruleFingerprint: 'mock-fingerprint',
      );

  Future<ProviderContainer> createContainer(DateTime Function() nowFn) async {
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: userId,
            littleOpenId: '',
            jwtToken: 'stub',
          ),
        ),
        activityRegistrationNowProvider.overrideWithValue(nowFn),
        currentUserProvider.overrideWith(_NoUser.new),
      ],
    );
    addTearDown(container.dispose);
    // 先让会话解析，否则 arm() 读不到 openId。
    await container.read(authProvider.future);
    return container;
  }

  test('cancel() 把 waiting 任务置为 canceled，文案与可取消状态同步', () async {
    var now = baseNow;
    final container = await createContainer(() => now);
    final queue = container.read(activityRegistrationQueueProvider.notifier);
    final opensAt = baseNow.add(const Duration(minutes: 5));

    queue.arm(mockDraft(baseNow), mockActivity(opensAt));
    final task = container.read(activityRegistrationQueueProvider).single;
    expect(task.status, RegistrationTaskStatus.waiting);
    expect(task.cancellable, isTrue);

    expect(queue.cancel([task]), 1);
    final canceled = container.read(activityRegistrationQueueProvider).single;
    expect(canceled.status, RegistrationTaskStatus.canceled);
    expect(canceled.message, '自动报名已取消，配置仍保留。');
    expect(canceled.cancellable, isFalse);
    // 取消是幂等的：再次取消同一任务不再计数。
    expect(queue.cancel([canceled]), 0);
  });

  test('已取消的任务在开启时间过后不派发：不产生报名提交记录', () async {
    var now = baseNow;
    final container = await createContainer(() => now);
    final queue = container.read(activityRegistrationQueueProvider.notifier);
    final opensAt = baseNow.add(const Duration(minutes: 5));

    queue.arm(mockDraft(baseNow), mockActivity(opensAt));
    final task = container.read(activityRegistrationQueueProvider).single;
    expect(queue.cancel([task]), 1);

    // 假时钟走到开启时间之后，再用公开的 resume() 触发一次 _tick()。
    now = opensAt.add(const Duration(minutes: 2));
    queue.resume();

    final after = container.read(activityRegistrationQueueProvider).single;
    expect(after.status, RegistrationTaskStatus.canceled);
    expect(after.message, '自动报名已取消，配置仍保留。');
    // 没有任何报名提交被创建：_dispatch() 只处理 queued 任务，已取消的不在其中。
    expect(
      container.read(activityRegistrationSubmissionProvider),
      isNot(contains((userId, activityId))),
    );
  });

  test('对照：未取消的 waiting 任务在开启时间过后会被派发（派发路径是通的）', () async {
    var now = baseNow;
    final container = await createContainer(() => now);
    final queue = container.read(activityRegistrationQueueProvider.notifier);
    // 开启时间设得很近（100ms），让 arm() 末尾 _schedule() 的真实 Timer
    // 在 10ms 后触发 _tick()。不用 resume()：它会先把已过点的 waiting
    // 任务标为 missed，盖住了 _tick() 的 waiting→queued。
    final opensAt = baseNow.add(const Duration(milliseconds: 100));

    queue.arm(mockDraft(baseNow), mockActivity(opensAt));
    expect(
      container.read(activityRegistrationQueueProvider).single.status,
      RegistrationTaskStatus.waiting,
    );

    // 假时钟走到开启时间之后，等真实 Timer 触发 _tick() 派发。
    now = opensAt.add(const Duration(minutes: 2));
    await Future<void>.delayed(const Duration(milliseconds: 200));

    // 派发已触发：任务离开了 waiting。_run() 因模拟用户为空而失败，
    // 这正是派发已执行的证明（不是因为派发坏了才没走）。
    final task = container.read(activityRegistrationQueueProvider).single;
    expect(task.status, RegistrationTaskStatus.failed);
    expect(task.message, '用户资料暂不可用，请手动报名。');
  });
}
