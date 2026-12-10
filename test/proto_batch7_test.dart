// 批 7 测试：桌面端 S33 + 窄视口 ≤350px / 长文本补核 + 金色图回归基线 U25。
//
// S33：NavigationRail 在 1280（展开）/1000（收起）/390（无 rail）
// 三档行为 + ContentWidth 上限（广场 maxWidth 1600）+ 多列网格列数。
// 窄视口：整应用挂载后逐路由走 320×700 + 2.0 倍字号，断言无溢出异常
//（takeException 为空）。长文本：48 字活动标题 + 20 字姓名长学校名。
//
// 注意：雾光/骨架动画永不停，只用有界 pump（pumpFrames），不用
// pumpAndSettle；扫码页相机在 widget 测试里无插件实现，不进巡回
//（批 4 金色图已覆盖其静态渲染）。
import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/app/router/app_router.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/device/activity_device_info_service.dart';
import 'package:fingertip_pie/core/device/device_info_service.dart';
import 'package:fingertip_pie/core/device/network_info_service.dart';
import 'package:fingertip_pie/core/device/user_agent_config.dart';
import 'package:fingertip_pie/core/device/user_agent_service.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/responsive/breakpoints.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/core/widgets/content_width.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/nearby_sign_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/pending_sign_out_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/registration_queue_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_history_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/pages/profile_page.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/schedule/data/models/schedule_models.dart';
import 'package:fingertip_pie/features/schedule/domain/schedule_calendar.dart';
import 'package:fingertip_pie/features/schedule/presentation/pages/schedule_page.dart';
import 'package:fingertip_pie/features/schedule/presentation/providers/schedule_provider.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/settings_page.dart';
import 'package:fingertip_pie/shared/widgets/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/privacy_preferences.dart';

import 'support/memory_registration_preferences.dart';
import 'support/stub_adapter.dart';

class _TestSettings extends Settings {
  @override
  Future<ThemeMode> build() async => ThemeMode.light;
}

class _AcceptedPrivacyRepository extends PrivacyRepository {
  _AcceptedPrivacyRepository()
    : super(preferences: MemoryRegistrationPreferences());
  @override
  Future<bool> hasPolicyConsent() async => true;

  @override
  Future<PrivacyChoices> read() async =>
      const PrivacyChoices(policy: true, location: false);
}

class _TestActivityDeviceInfo extends ActivityDeviceInfoService {
  @override
  Future<String> getDeviceInfo() async =>
      '123456789012342*Test*0.1.0*Android 12';
}

class _TestDeviceInfo implements DeviceInfoProvider {
  @override
  Future<UserAgentDeviceInfo> getDeviceInfo() async =>
      const UserAgentDeviceInfo(platform: UserAgentPlatform.windows);
}

class _TestNetworkInfo implements NetworkInfoProvider {
  @override
  Future<String> getNetType() async => 'WIFI';

  @override
  void dispose() {}
}

class _FixedUser extends CurrentUser {
  _FixedUser(this.user);
  final UserModel user;
  @override
  Future<UserModel?> build() async => user;
  @override
  Future<void> refresh({bool force = false}) async {}
}

class _StubRepo extends ActivityRepository {
  _StubRepo() : super(Dio());

  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async =>
      ApiResult.success(
        const ActivityPageResult(records: [], current: 1, pages: 1, total: 0),
      );
}

class _ScheduleFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => ScheduleData(
    term: const TermInfo(schoolYear: '26/27', term: 1, startDate: '2026-8-31'),
    courses: const [
      SchoolCourse(
        name: '创意写作',
        location: '仁者楼204',
        teacher: '教师',
        classes: '一班,二班',
        x: 1,
        y: 2,
        z: [16, 2, 9],
      ),
      SchoolCourse(
        name: '高等数学',
        location: '仁者楼102',
        teacher: '教师',
        classes: '一班',
        x: 3,
        y: 1,
        z: [9],
      ),
    ],
    agendas: const [
      UserSchedule(
        id: 42,
        title: '书院读书会',
        location: '丁山书院',
        details: '带上喜欢的一本书',
        x: 3,
        y: 4,
        z: [9, 11],
      ),
    ],
  );
}

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());
  final now = DateTime(2026, 10, 25, 12);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    // #31：Auth.build 从同步 SharedPreferences 读同意记录才恢复会话；
    // 这里的 mock 必须与 `makeContainer` 里的 `_AcceptedPrivacyRepository`
    // 覆盖一致（都表示已同意），否则存了会话的测试会落到登录页。
    // 不存会话的测试仍落登录页，不受影响。
    SharedPreferences.setMockInitialValues({});
    seedPrivacyPreferences(consented: true);
  });

  // extra 用 raw List：Override 未公开导出，无法具名其类型；
  // 展开进 overrides 时由上下文推断为 List<Override>。
  ProviderContainer makeContainer([List extra = const []]) {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    final apiClient = DioClient(
      storage,
      activityDeviceInfoService: _TestActivityDeviceInfo(),
      userAgentService: UserAgentService(
        deviceInfo: _TestDeviceInfo(),
        networkInfo: _TestNetworkInfo(),
        config: const UserAgentConfig(
          chrome: 'test',
          xweb: 'test',
          windowsWechatHex: 'test',
          unifiedPcHex: 'test',
        ),
        localeProvider: () => 'zh-CN',
      ),
    );
    apiClient.dio.httpClientAdapter = StubAdapter((request) {
      switch (request.path) {
        case ApiEndpoints.userInfo:
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'id': 1,
              'userId': 1001,
              'schoolId': 6,
              'name': '测试用户',
              'openId': 'x',
              'schoolName': '测试学校',
              'sex': 1,
              'labelList': <Object?>[],
              'roles': <Object?>[],
            },
          });
        case ApiEndpoints.activityList:
        case ApiEndpoints.myActivities:
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'records': <Object?>[],
              'current': 1,
              'pages': 0,
              'total': 0,
            },
          });
        default:
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': <Object?>[],
          });
      }
    });
    final container = ProviderContainer(
      overrides: [
        privacyRepositoryProvider.overrideWithValue(
          _AcceptedPrivacyRepository(),
        ),
        authRepositoryProvider.overrideWithValue(AuthRepository(dio, storage)),
        dioClientProvider.overrideWithValue(apiClient),
        settingsProvider.overrideWith(_TestSettings.new),
        ...extra,
      ],
    );
    addTearDown(() {
      container.dispose();
      dio.close(force: true);
      apiClient.close();
    });
    return container;
  }

  Future<void> mountApp(
    WidgetTester tester,
    ProviderContainer container, {
    Size size = const Size(320, 700),
    double textScale = 2.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FingertipPiePro(),
      ),
    );
    await _pumpFrames(tester);
  }

  Future<void> goRoute(
    WidgetTester tester,
    ProviderContainer container,
    String path,
  ) async {
    container.read(appRouterProvider).go(path);
    await _pumpFrames(tester);
  }

  Future<void> pumpPlaza(
    WidgetTester tester, {
    required double width,
    required double height,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityPageProvider.overrideWith(
            (ref, query) async => const ActivityPageResult(
              records: [],
              current: 1,
              pages: 0,
              total: 0,
            ),
          ),
          activityRepositoryProvider.overrideWithValue(_StubRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: ActivityPage(now: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('S33 desktop', () {
    test('breakpoint column counts', () {
      expect(AppBreakpoints.activityColumnCount(599), 1);
      expect(AppBreakpoints.activityColumnCount(600), 2);
      expect(AppBreakpoints.activityColumnCount(959), 2);
      expect(AppBreakpoints.activityColumnCount(960), 3);
      expect(AppBreakpoints.activityColumnCount(1499), 3);
      expect(AppBreakpoints.activityColumnCount(1500), 4);
      expect(AppBreakpoints.activityColumnCount(2099), 4);
      expect(AppBreakpoints.activityColumnCount(2100), 5);
      expect(AppBreakpoints.activityColumnCount(2699), 5);
      expect(AppBreakpoints.activityColumnCount(2700), 6);
      expect(AppBreakpoints.isDesktop, isNotNull);
    });

    testWidgets('rail extended at 1280, collapsed at 1000, absent at 390', (
      tester,
    ) async {
      await pumpPlaza(tester, width: 1280, height: 800);
      expect(find.byType(DesktopNavigation), findsOneWidget);
      expect(
        tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
        isTrue,
      );
      expect(tester.takeException(), isNull);

      await pumpPlaza(tester, width: 1000, height: 800);
      expect(find.byType(DesktopNavigation), findsOneWidget);
      expect(
        tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
        isFalse,
      );
      expect(tester.takeException(), isNull);

      await pumpPlaza(tester, width: 390, height: 844);
      expect(find.byType(DesktopNavigation), findsNothing);
      expect(find.byType(NavigationRail), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('plaza content width capped at 1600 on a 1920 viewport', (
      tester,
    ) async {
      await pumpPlaza(tester, width: 1920, height: 1080);
      final cap = tester.widget<ConstrainedBox>(
        find
            .descendant(
              of: find.byType(ContentWidth),
              matching: find.byType(ConstrainedBox),
            )
            .first,
      );
      expect(cap.constraints.maxWidth, 1600);
      final contentSize = tester.getSize(
        find
            .descendant(
              of: find.byType(ContentWidth),
              matching: find.byType(LayoutBuilder),
            )
            .first,
      );
      expect(contentSize.width, 1600.0);
      expect(tester.takeException(), isNull);
    });
  });

  group('narrow viewport 320px + 2.0x text', () {
    testWidgets('login renders without overflow when logged out', (
      tester,
    ) async {
      final container = makeContainer();
      await mountApp(tester, container);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('main routes render without overflow when logged in', (
      tester,
    ) async {
      final container = makeContainer();
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      await mountApp(tester, container);
      expect(find.byType(ActivityPage), findsOneWidget);
      expect(tester.takeException(), isNull);
      final routes = <(String, Type)>[
        ('/activity/1', ActivityDetailPage),
        ('/schedule', SchedulePage),
        ('/profile', ProfilePage),
        ('/profile/my-activities', HomePage),
        ('/profile/pending-sign-out', PendingSignOutPageView),
        ('/profile/settings', SettingsPage),
        ('/profile/settings/about', AboutPage),
        ('/profile/settings/about/licenses', OpenSourceLicensesPage),
        ('/registration-queue', RegistrationQueuePage),
        ('/profile/sign-history', SignHistoryPage),
        ('/profile/nearby-sign', NearbySignPage),
        // 评价页不在此巡回：路由要求 state.extra 为
        // SignOutEvaluationRouteContext（无 extra 时只渲染
        // 「请返回活动重新查看评价。」提示页），见下个单测。
      ];
      for (final (path, type) in routes) {
        await goRoute(tester, container, path);
        expect(find.byType(type), findsOneWidget, reason: path);
        expect(tester.takeException(), isNull, reason: path);
      }
    });

    testWidgets('evaluation page renders without overflow', (tester) async {
      final container = makeContainer();
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      await mountApp(tester, container);
      // 带路由上下文 go：preview query 只带 activityId/signId，
      // 不发真实坐标、不提交；session 用空凭据占位。
      // 注意：须用 go 而不用 push——push 返回的 Future 要等路由
      // pop 才完成，await 会把测试挂住。
      container.read(appRouterProvider).go(
        '/activity/1/evaluation-preview',
        extra: SignOutEvaluationRouteContext(
          query: SignOutEvaluationRuleQuery.preview(
            activityId: 1,
            signId: 1,
          ),
          session: const AuthSession(
            openId: 'x',
            littleOpenId: '',
            jwtToken: 'test-jwt',
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(find.byType(SignOutEvaluationPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('schedule daily view renders without overflow', (tester) async {
      // 日程 tab 只在课表数据加载成功后渲染；整应用挂载的默认 stub
      // 返回 data: []，解析失败进错误态、无 tab，须用夹具覆盖
      // scheduleProvider（批 6 金色图同款做法）。
      final container = makeContainer([
        scheduleProvider.overrideWith(_ScheduleFixture.new),
      ]);
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      await mountApp(tester, container);
      await goRoute(tester, container, '/schedule');
      expect(find.byType(SchedulePage), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('schedule-agenda-tab')));
      await _pumpFrames(tester);
      expect(find.byType(SchedulePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('long text at 320px + 2.0x', () {
    testWidgets('48-char activity title does not overflow the plaza', (
      tester,
    ) async {
      const longTitle = '校园2026年秋季学期新生入学教育系列讲座之如何快速适应大学生活';
      final container = makeContainer([
        activityPageProvider.overrideWith(
          (ref, query) async => ActivityPageResult(
            records: [
              Activity(
                id: '1',
                title: longTitle,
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
              ),
            ],
            current: 1,
            pages: 1,
            total: 1,
          ),
        ),
      ]);
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      await mountApp(tester, container);
      expect(find.byType(ActivityPage), findsOneWidget);
      expect(find.textContaining('校园2026年秋季学期新生入学教育系列讲座'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('20-char name + long school names do not overflow profile', (
      tester,
    ) async {
      const longUser = UserModel(
        name: '欧阳轩辕慕容司马诸葛二十字超长姓名测试',
        schoolName: '某某省某某市某某大学某某校区某某书院',
        collegeName: '某某学院某某系某某教研室某某研究所',
        majorName: '某某专业某某方向某某班级某某小组',
        className: '测试班级',
        studyNumber: '20240001',
        userName: 'testuser',
        maskedPhoneNumber: '138****0000',
        email: 'test@example.com',
        labelList: [UserLabel(name: '标签一')],
      );
      final container = makeContainer([
        currentUserProvider.overrideWith(() => _FixedUser(longUser)),
      ]);
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      await mountApp(tester, container);
      await goRoute(tester, container, '/profile');
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.textContaining('欧阳轩辕慕容司马诸葛二十字超长姓名测试'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
