// 批 3 widget 测试：广场（顶栏/骨架/空态/错误态/卡片/三点指示器）与
// 详情报名脚（U5/U6/U7 直接测 SignupButton，详情页测顶栏与课程卡）。
//
// 广场与详情页挂载用精简 ProviderScope：广场覆盖 activityPageProvider
// 与 activityRepositoryProvider；详情覆盖 activityDetailSnapshotProvider、
// currentUserProvider 与 activityRegistrationNowProvider（固定 now）。
// 不发真实请求。

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/models/cancellation_check.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_ranking_service.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_placeholder.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup_button.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/brand_mark.dart';
import 'package:fingertip_pie/shared/widgets/foundation/proto_detail_button.dart';
import 'package:fingertip_pie/shared/widgets/foundation/side_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

class _StubRepo extends ActivityRepository {
  _StubRepo() : super(Dio());

  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async => ApiResult.success(
    const ActivityPageResult(records: [], current: 1, pages: 1, total: 0),
  );
}

void main() {
  final now = DateTime(2026, 10, 25, 12);

  Activity base({
    String id = '1',
    String title = '校园活动',
    int status = 4,
    String statusName = '待开始',
    DateTime? startsAt,
    DateTime? endsAt,
    DateTime? enrollBeginAt,
    DateTime? enrollEndAt,
    bool? canEnroll,
  }) => Activity(
    id: id,
    title: title,
    location: '校园活动中心',
    status: status,
    statusName: statusName,
    startsAt: startsAt ?? now.add(const Duration(days: 2)),
    endsAt: endsAt ?? now.add(const Duration(days: 3)),
    enrollBeginAt: enrollBeginAt ?? now.subtract(const Duration(hours: 1)),
    enrollEndAt: enrollEndAt ?? now.add(const Duration(days: 1)),
    canEnroll: canEnroll ?? true,
    totalNumber: 100,
    applicantsNumber: 40,
  );

  ActivityPageResult page(List<Activity> records, {int pages = 1}) =>
      ActivityPageResult(
        records: records,
        current: 1,
        pages: pages,
        total: records.length,
      );

  Future<void> pumpPlaza(
    WidgetTester tester, {
    required Future<ActivityPageResult> Function(ActivityQuery query) load,
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityPageProvider.overrideWith((ref, query) => load(query)),
          activityRepositoryProvider.overrideWithValue(_StubRepo()),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          home: ActivityPage(now: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('plaza', () {
    testWidgets('top bar shows title, queue pill and search without logo', (
      tester,
    ) async {
      await pumpPlaza(
        tester,
        load: (_) async => page([base(id: '1'), base(id: '2', title: '活动二')]),
      );
      expect(find.byType(BrandMark), findsNothing);
      expect(find.text('活动广场'), findsOneWidget);
      expect(find.text('预报名'), findsOneWidget);
      expect(find.byKey(const Key('activitySearchField')), findsOneWidget);
      expect(find.byType(SideIndicatorOverlay), findsOneWidget);
      expect(find.byType(ActivityCard), findsNWidgets(2));
      expect(find.text('校园活动'), findsOneWidget);
      expect(find.text('活动二'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('loading shows the skeleton placeholder', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityPageProvider.overrideWith(
              (ref, query) => Completer<ActivityPageResult>().future,
            ),
            activityRepositoryProvider.overrideWithValue(_StubRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: ActivityPage(now: () => now),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(ActivityPlaceholder), findsOneWidget);
      expect(find.bySemanticsLabel('活动列表加载中'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty shows the new empty copy', (tester) async {
      await pumpPlaza(tester, load: (_) async => page(const []));
      expect(find.text('暂无符合条件的活动'), findsOneWidget);
      expect(find.text('暂时没有符合条件的活动'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error shows the new error copy and retry button', (
      tester,
    ) async {
      await pumpPlaza(tester, load: (_) async => throw Exception('boom'));
      expect(find.text('活动加载失败'), findsOneWidget);
      expect(find.text('重新加载'), findsOneWidget);
      expect(find.text('无法加载活动，请检查网络后重试。'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('load-more button appears while more pages remain', (
      tester,
    ) async {
      await pumpPlaza(
        tester,
        load: (_) async => page([base(id: '1')], pages: 2),
      );
      expect(find.byKey(const Key('activityLoadMoreButton')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'activity cards align left edge with title across mobile, narrow and desktop widths',
      (tester) async {
        for (final size in const [
          Size(320, 760),
          Size(390, 844),
          Size(1280, 900),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await pumpPlaza(
            tester,
            load: (_) async =>
                page([base(id: '1'), base(id: '2', title: '活动二')]),
          );
          final titleLeft = tester.getTopLeft(find.text('活动广场')).dx;
          final firstCardLeft = tester
              .getTopLeft(find.byType(ActivityCard).first)
              .dx;
          expect(
            firstCardLeft,
            closeTo(titleLeft, 0.01),
            reason: 'width=${size.width}',
          );
          final overlayLeft = tester
              .getTopLeft(find.byType(SideIndicatorOverlay))
              .dx;
          final trackCenterX = tester
              .getCenter(
                find.descendant(
                  of: find.byKey(const Key('sideHit')),
                  matching: find.byType(AnimatedContainer),
                ),
              )
              .dx;
          expect(
            trackCenterX,
            closeTo((overlayLeft + firstCardLeft) / 2, 0.01),
            reason: 'width=${size.width}',
          );
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets('loading skeleton aligns left edge with title', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityPageProvider.overrideWith(
              (ref, query) => Completer<ActivityPageResult>().future,
            ),
            activityRepositoryProvider.overrideWithValue(_StubRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: ActivityPage(now: () => now),
          ),
        ),
      );
      await tester.pump();
      final titleLeft = tester.getTopLeft(find.text('活动广场')).dx;
      final skeletonLeft = tester
          .getTopLeft(find.byType(ActivityPlaceholder))
          .dx;
      expect(skeletonLeft, closeTo(titleLeft, 0.01));
      expect(tester.takeException(), isNull);
    });
  });

  group('signup footer (U5/U6/U7)', () {
    const service = ActivityRankingService();

    Future<void> pumpSignup(
      WidgetTester tester,
      Activity activity, {
      bool retainConfiguration = false,
      bool isQueued = false,
      VoidCallback? onCancelAutomatic,
      EnrollmentInfo? enrollment,
      CancellationCheck? cancellation,
    }) async {
      // 宽度断言按 390 画布算（两侧 padding 20 → 约束 350）。
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = service.evaluate(
        activity,
        now,
        enrollment: enrollment,
        cancellation: cancellation,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: SignupButton(
                state: state,
                onPressed: () {},
                onConfigure: () {},
                retainConfiguration: retainConfiguration,
                isQueued: isQueued,
                onCancelAutomatic: onCancelAutomatic,
                // 固定 now + 开启时间，让倒计时文案确定性可断言。
                registrationOpensAt: activity.enrollBeginAt,
                now: () => now,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    VoidCallback? pressedOf(WidgetTester tester, String label) => tester
        .widget<ProtoDetailButton>(
          find.widgetWithText(ProtoDetailButton, label),
        )
        .onPressed;

    Rect rectOf(WidgetTester tester, String label) =>
        tester.getRect(find.widgetWithText(ProtoDetailButton, label));

    // 用户 2026-11-20 22:49：未开启报名时「立即报名」不可点击，文案带
    // 开启倒计时（覆盖旧 U5「报名开始前可手动尝试」）；「预报名」可点。
    testWidgets('configuring: primary disabled with opening countdown', (
      tester,
    ) async {
      await pumpSignup(
        tester,
        base(enrollBeginAt: now.add(const Duration(minutes: 5))),
      );
      expect(find.text('立即报名(5分00秒)'), findsOneWidget);
      expect(pressedOf(tester, '立即报名(5分00秒)'), isNull);
      expect(find.text('预报名'), findsOneWidget);
      expect(pressedOf(tester, '预报名'), isNotNull);
      expect(find.text('报名未开启'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    // 用户 2026-11-20 22:49：二者其一禁用时，禁用按钮（主按钮，
    // 倒计时文案）权重减小，「预报名」可点占主要空间——不再各占一半。
    testWidgets('configuring: pre-registration takes the main space', (
      tester,
    ) async {
      await pumpSignup(
        tester,
        base(enrollBeginAt: now.add(const Duration(minutes: 5))),
      );
      expect(find.text('预报名'), findsOneWidget);
      expect(pressedOf(tester, '预报名'), isNotNull);
      // 画布 390 - 两侧 padding 40 = 350；主按钮窄（倒计时文案固有宽，
      // 上限 45%），「预报名」占剩余主要空间。
      expect(
        rectOf(tester, '预报名').width,
        greaterThan(rectOf(tester, '立即报名(5分00秒)').width),
      );
      expect(rectOf(tester, '立即报名(5分00秒)').width, lessThan(171));
      expect(tester.takeException(), isNull);
    });

    testWidgets('U6 open after entering early: pre-registration narrows', (
      tester,
    ) async {
      await pumpSignup(tester, base(), retainConfiguration: true);
      expect(find.text('立即报名'), findsOneWidget);
      expect(find.text('预报名'), findsOneWidget);
      expect(pressedOf(tester, '预报名'), isNull);
      expect(pressedOf(tester, '立即报名'), isNotNull);
      expect(rectOf(tester, '预报名').width, lessThan(100));
      expect(
        rectOf(tester, '立即报名').width,
        greaterThan(rectOf(tester, '预报名').width * 2),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('U6 entered during registration: no pre-registration', (
      tester,
    ) async {
      await pumpSignup(tester, base());
      expect(find.text('立即报名'), findsOneWidget);
      expect(find.text('预报名'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    // 用户 2026-11-20：按原型，未开始分支的「预报名」是主按钮（金色），
    // 不是次按钮（白底描边）。
    testWidgets('pre-registration button uses the primary gold style', (
      tester,
    ) async {
      await pumpSignup(
        tester,
        base(enrollBeginAt: now.add(const Duration(minutes: 5))),
      );
      final pre = tester.widget<ProtoDetailButton>(
        find.widgetWithText(ProtoDetailButton, '预报名'),
      );
      expect(pre.isPrimary, isTrue);
      expect(tester.takeException(), isNull);
    });

    // 用户 2026-11-20：按原型，已排队且报名未开始时脚显示
    // 「取消预报名」+ 禁用的「报名未开启」，不再显示预报名/立即报名；
    // 脚上方文案块已整体删除（用户 2026-11-20：脚上方文字加按钮
    // 全部去掉，提示信息走浮动提示卡片），队列文案与「取消自动报名」
    // 文字链不存在。
    testWidgets('queued activity shows cancel-queue plus disabled not-open', (
      tester,
    ) async {
      await pumpSignup(
        tester,
        base(enrollBeginAt: now.add(const Duration(minutes: 5))),
        isQueued: true,
        onCancelAutomatic: () {},
      );
      expect(find.text('取消预报名'), findsOneWidget);
      expect(pressedOf(tester, '取消预报名'), isNotNull);
      final cancel = tester.widget<ProtoDetailButton>(
        find.widgetWithText(ProtoDetailButton, '取消预报名'),
      );
      expect(cancel.isPrimary, isFalse);
      expect(find.text('报名未开启'), findsOneWidget);
      expect(pressedOf(tester, '报名未开启'), isNull);
      expect(find.text('预报名'), findsNothing);
      expect(find.text('立即报名'), findsNothing);
      expect(find.text('已加入自动报名队列，可离开此页面；到点自动尝试一次。'), findsNothing);
      expect(find.text('取消自动报名'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    // 用户 2026-11-20：按原型，已报名（不可取消）时脚画绿点状态行，
    // 不画禁用的灰按钮。
    testWidgets('registered activity shows the green status row', (
      tester,
    ) async {
      await pumpSignup(
        tester,
        base(),
        enrollment: const EnrollmentInfo(status: 2),
      );
      expect(find.text('已报名'), findsOneWidget);
      expect(find.text('签到操作以批次状态为准'), findsOneWidget);
      expect(find.byType(ProtoDetailButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    // 用户 2026-11-20：按原型，已报名且可取消时脚显示两按钮——
    // 「取消报名」（次按钮）+ 禁用的「已报名」（主按钮，固有宽）。
    testWidgets('cancellable registration shows cancel plus disabled joined', (
      tester,
    ) async {
      final activity = base().copyWith(
        cancellationEnabled: 1,
        cancellationTimeLimitHours: 48,
        startsAt: now.add(const Duration(days: 3)),
      );
      await pumpSignup(
        tester,
        activity,
        enrollment: const EnrollmentInfo(status: 1),
      );
      expect(find.text('取消报名'), findsOneWidget);
      expect(pressedOf(tester, '取消报名'), isNotNull);
      expect(find.text('已报名'), findsOneWidget);
      expect(pressedOf(tester, '已报名'), isNull);
      expect(tester.takeException(), isNull);
    });

    // 用户 2026-11-20：进页时要能看到按钮分裂——挂载后主按钮先独占
    // 全宽，220ms 内「预报名」从 0 宽分裂出来、占主要空间，禁用的
    // 「立即报名」（倒计时文案）收窄到固有宽（不再是各占一半）。
    testWidgets('entry split animation reveals the pre-registration button', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = service.evaluate(
        base(enrollBeginAt: now.add(const Duration(minutes: 5))),
        now,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: SignupButton(
                state: state,
                onPressed: () {},
                onConfigure: () {},
                registrationOpensAt: now.add(const Duration(minutes: 5)),
                now: () => now,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(rectOf(tester, '立即报名(5分00秒)').width, closeTo(350, 2));
      await tester.pump(const Duration(milliseconds: 400));
      // 分裂完成：主按钮窄到固有宽后被 45% 上限收到 157.5，
      // 「预报名」占剩余主要空间 350-8-157.5=184.5。
      expect(rectOf(tester, '预报名').width, closeTo(184.5, 2));
      expect(rectOf(tester, '立即报名(5分00秒)').width, closeTo(157.5, 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('U7 in-progress activity with an open window can enroll', (
      tester,
    ) async {
      await pumpSignup(
        tester,
        base(
          status: 5,
          statusName: '进行中',
          startsAt: now.subtract(const Duration(hours: 1)),
          endsAt: now.add(const Duration(days: 1)),
        ),
      );
      expect(find.text('立即报名'), findsOneWidget);
      expect(pressedOf(tester, '立即报名'), isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('U7 in-progress activity without eligibility stays closed', (
      tester,
    ) async {
      await pumpSignup(
        tester,
        base(
          status: 5,
          statusName: '进行中',
          startsAt: now.subtract(const Duration(hours: 1)),
          endsAt: now.add(const Duration(days: 1)),
          canEnroll: false,
        ),
      );
      expect(find.text('进行中'), findsOneWidget);
      expect(pressedOf(tester, '进行中'), isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('detail page', () {
    ActivityDetailSnapshot openSnapshot() => ActivityDetailSnapshot(
      activity: base().copyWith(
        courses: [
          ActivityCourse(
            name: '第一堂课',
            startsAt: DateTime(2026, 9, 11, 16),
            endsAt: DateTime(2026, 9, 11, 18),
            location: '綦艺大剧院',
          ),
          const ActivityCourse(name: '第二堂课'),
        ],
      ),
      enrollment: const EnrollmentInfo(
        statusName: '未报名',
        isEnroll: false,
        isEnrollNotes: '报名尚未开始',
      ),
    );

    Future<void> pumpDetail(WidgetTester tester, {ThemeData? theme}) async {
      // 高视口让全部内容区（课程卡在下方）一次进树。
      tester.view.physicalSize = const Size(390, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final snapshot = openSnapshot();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityDetailSnapshotProvider.overrideWith(
              (ref, id) async => snapshot,
            ),
            currentUserProvider.overrideWith(_NoUser.new),
            activityRegistrationNowProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp(
            theme: theme ?? AppTheme.light,
            home: const ActivityDetailPage(id: '1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('header and course card follow the prototype', (tester) async {
      await pumpDetail(tester);
      // 「活动详情」出现两次：16px 居中顶栏标题 + 14px 内容分区标题。
      expect(find.text('活动详情'), findsNWidgets(2));
      expect(find.byTooltip('返回活动列表'), findsOneWidget);
      expect(find.text('第一堂课'), findsOneWidget);
      // 08 日期格式 + 地点裸值，无「地点：」前缀。
      expect(find.text('9月11日 16:00 — 9月11日 18:00\n綦艺大剧院'), findsOneWidget);
      expect(find.text('时间待定\n地点待定'), findsOneWidget);
      // 进页时已在报名中：脚只剩「立即报名」，不显示预报名。
      // 夹具用户未登录（currentUserProvider 为空）：页面的 onSignupPressed
      // 为 null，按钮呈禁用态——启用态由上面的 SignupButton 直测覆盖。
      expect(find.text('立即报名'), findsOneWidget);
      expect(find.text('预报名'), findsNothing);
      expect(
        tester
            .widget<ProtoDetailButton>(
              find.widgetWithText(ProtoDetailButton, '立即报名'),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
