// 批 3 金色图：广场（已加载浅/深、空态、骨架）+ 详情（报名开启态浅/深）。
//
// 详情金色图用未登录用户（currentUserProvider 为空）：页面的
// onSignupPressed 为 null，「立即报名」呈禁用灰——这是真实状态；
// 启用态由 proto_batch3_test.dart 的 SignupButton 直测覆盖。
//
// 首次生成：flutter test test/proto_batch3_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下，随代码一起提交；只在 Linux 上
// 生成与比对。文字用 FontLoader 加载原型字体 Noto Sans SC（08 同款做法），
// 否则测试默认字体会把中文画成方块；另加载 MaterialIcons（徽章图标用）。
//
// 画布 428×926、dpr 2.0（08 金色图写法）。骨架屏 shimmer 在动：只 pump
// 一帧（700ms），不定 pumpAndSettle；700ms 处的相位由 fake async 时钟
// 决定，可复现。广场/详情其余各图用 pumpAndSettle（无永不停的动画）。
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/golden_fonts.dart';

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

  // 广场 :324 ref.listen(authProvider) → authProvider 依赖 dioClientProvider
  // → DioClient 默认建 UserAgentService → NetworkInfoService 在构造时订阅
  // connectivity 流；测试环境没有插件实现，listen 的异步错误平时不投递，
  // 金色图捕获（runAsync）时才投递出来导致失败。按 privacy_permission_test
  // 的先例 mock 这两个 channel；app_flow_test 则是用 TestNetworkInfo 的
  // 真实 DioClient 绕过。
  setUpAll(() async {
    for (final name in [
      'dev.fluttercommunity.plus/connectivity',
      'dev.fluttercommunity.plus/connectivity_status',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (call) async {
            if (call.method == 'checkConnectivity') {
              return <String>['wifi'];
            }
            return null;
          });
    }
    await loadGoldenFonts();
  });

  tearDownAll(() {
    for (final name in [
      'dev.fluttercommunity.plus/connectivity',
      'dev.fluttercommunity.plus/connectivity_status',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), null);
    }
  });

  void setCanvas(WidgetTester tester) {
    tester.view.physicalSize = const Size(428 * 2, 926 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Activity plazaActivity(String id, String title) => Activity(
    id: id,
    title: title,
    location: '校园活动中心',
    status: 4,
    statusName: '待开始',
    startsAt: now.add(const Duration(days: 2)),
    endsAt: now.add(const Duration(days: 3)),
    enrollBeginAt: now.subtract(const Duration(hours: 1)),
    enrollEndAt: now.add(const Duration(days: 1)),
    canEnroll: true,
    totalNumber: 100,
    applicantsNumber: 40,
  );

  Future<void> pumpPlaza(
    WidgetTester tester, {
    required Future<ActivityPageResult> Function(ActivityQuery query) load,
    required ThemeData theme,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityPageProvider.overrideWith((ref, query) => load(query)),
          activityRepositoryProvider.overrideWithValue(_StubRepo()),
        ],
        child: MaterialApp(
          theme: theme,
          home: ActivityPage(now: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpDetail(
    WidgetTester tester,
    ThemeData theme, {
    DateTime? enrollBeginAt,
  }) async {
    final snapshot = ActivityDetailSnapshot(
      activity: Activity(
        id: '1',
        title: '校园志愿服务活动',
        location: '校园活动中心',
        status: 4,
        statusName: '待开始',
        startsAt: now.add(const Duration(days: 2)),
        endsAt: now.add(const Duration(days: 3)),
        enrollBeginAt: enrollBeginAt ?? now.subtract(const Duration(hours: 1)),
        enrollEndAt: now.add(const Duration(days: 1)),
        canEnroll: true,
        totalNumber: 100,
        applicantsNumber: 68,
        category: '志愿者服务活动',
        levelName: '校级',
        courses: [
          ActivityCourse(
            name: '第一堂课',
            startsAt: DateTime(2026, 9, 11, 16),
            endsAt: DateTime(2026, 9, 11, 18),
            location: '校园活动中心',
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
          theme: theme,
          home: const ActivityDetailPage(id: '1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  goldenTestWidgets('proto plaza golden: light', (tester) async {
    setCanvas(tester);
    await pumpPlaza(
      tester,
      load: (_) async => ActivityPageResult(
        records: [
          plazaActivity('1', '校园志愿服务活动'),
          plazaActivity('2', '校园运动会开幕式'),
          plazaActivity('3', '校园英语角活动'),
        ],
        current: 1,
        pages: 1,
        total: 3,
      ),
      theme: AppTheme.light,
    );
    await expectLater(
      find.byType(ActivityPage),
      matchesGoldenFile('goldens/proto_plaza_light.png'),
    );
  });

  goldenTestWidgets('proto plaza golden: dark', (tester) async {
    setCanvas(tester);
    await pumpPlaza(
      tester,
      load: (_) async => ActivityPageResult(
        records: [
          plazaActivity('1', '校园志愿服务活动'),
          plazaActivity('2', '校园运动会开幕式'),
          plazaActivity('3', '校园英语角活动'),
        ],
        current: 1,
        pages: 1,
        total: 3,
      ),
      theme: AppTheme.dark,
    );
    await expectLater(
      find.byType(ActivityPage),
      matchesGoldenFile('goldens/proto_plaza_dark.png'),
    );
  });

  goldenTestWidgets('proto plaza golden: empty light', (tester) async {
    setCanvas(tester);
    await pumpPlaza(
      tester,
      load: (_) async =>
          const ActivityPageResult(records: [], current: 1, pages: 0, total: 0),
      theme: AppTheme.light,
    );
    await expectLater(
      find.byType(ActivityPage),
      matchesGoldenFile('goldens/proto_plaza_empty_light.png'),
    );
  });

  goldenTestWidgets('proto plaza golden: loading light', (tester) async {
    setCanvas(tester);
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
    await tester.pump(const Duration(milliseconds: 700));
    await expectLater(
      find.byType(ActivityPage),
      matchesGoldenFile('goldens/proto_plaza_loading_light.png'),
    );
  });

  goldenTestWidgets('proto detail golden: light', (tester) async {
    setCanvas(tester);
    await pumpDetail(tester, AppTheme.light);
    await expectLater(
      find.byType(ActivityDetailPage),
      matchesGoldenFile('goldens/proto_detail_light.png'),
    );
  });

  goldenTestWidgets('proto detail golden: dark', (tester) async {
    setCanvas(tester);
    await pumpDetail(tester, AppTheme.dark);
    await expectLater(
      find.byType(ActivityDetailPage),
      matchesGoldenFile('goldens/proto_detail_dark.png'),
    );
  });

  // 用户 2026-11-20：脚上方文案块已删、提示走浮动提示卡片后，
  // 详情页提示态（报名未开始、未报名）第一次有金色图覆盖：
  // 浮动提示卡片「预报名不占名额，关闭应用后不执行」悬在脚上方，
  // 脚是「预报名」+「立即报名」，脚上方无任何文案块。
  goldenTestWidgets('proto detail notice golden: light', (tester) async {
    setCanvas(tester);
    await pumpDetail(
      tester,
      AppTheme.light,
      enrollBeginAt: now.add(const Duration(minutes: 5)),
    );
    expect(find.text('预报名不占名额，关闭应用后无法发起报名！'), findsOneWidget);
    expect(find.text('预报名可加入自动报名队列，离开详情页仍有效；系统暂停可能错过开启。'), findsNothing);
    expect(find.text('取消自动报名'), findsNothing);
    await expectLater(
      find.byType(ActivityDetailPage),
      matchesGoldenFile('goldens/proto_detail_notice_light.png'),
    );
  });

  goldenTestWidgets('proto detail notice golden: dark', (tester) async {
    setCanvas(tester);
    await pumpDetail(
      tester,
      AppTheme.dark,
      enrollBeginAt: now.add(const Duration(minutes: 5)),
    );
    expect(find.text('预报名不占名额，关闭应用后无法发起报名！'), findsOneWidget);
    await expectLater(
      find.byType(ActivityDetailPage),
      matchesGoldenFile('goldens/proto_detail_notice_dark.png'),
    );
  });
}
