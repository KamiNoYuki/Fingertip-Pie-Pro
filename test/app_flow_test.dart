import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/device/activity_device_info_service.dart';

import 'support/privacy_preferences.dart';

import 'dart:async';
import 'dart:convert';

import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_queue_provider.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/router/app_router.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/auth_interceptor.dart';
import 'package:fingertip_pie/core/device/device_info_service.dart';
import 'package:fingertip_pie/core/device/network_info_service.dart';
import 'package:fingertip_pie/core/device/user_agent_config.dart';
import 'package:fingertip_pie/core/device/user_agent_service.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/responsive/breakpoints.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';
import 'package:fingertip_pie/features/auth/data/repositories/openid_guide_repository.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_placeholder.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/home/presentation/pages/splash_page.dart';
import 'package:fingertip_pie/features/schedule/data/repositories/schedule_repository.dart';
import 'package:fingertip_pie/features/schedule/presentation/pages/schedule_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/registration_queue_page.dart';
import 'package:fingertip_pie/features/profile/presentation/pages/profile_page.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/settings_page.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/shared/widgets/app_navigation.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:fingertip_pie/shared/widgets/proto_icon.dart';

import 'support/stub_adapter.dart';
import 'support/memory_registration_preferences.dart';

class TestSettings extends Settings {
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

// ignore: must_be_immutable
class _ThemeTestPreferences extends MemoryRegistrationPreferences {
  final _strings = <String, String>{};

  @override
  Future<String?> getString(String key) async => _strings[key];

  @override
  Future<void> setString(String key, String value) async {
    _strings[key] = value;
  }
}

class TestActivityDeviceInfo extends ActivityDeviceInfoService {
  @override
  Future<String> getDeviceInfo() async =>
      '123456789012342*Test*0.1.0*Android 12';
}

class TestDeviceInfo implements DeviceInfoProvider {
  @override
  Future<UserAgentDeviceInfo> getDeviceInfo() async =>
      const UserAgentDeviceInfo(platform: UserAgentPlatform.windows);
}

class TestNetworkInfo implements NetworkInfoProvider {
  @override
  Future<String> getNetType() async => 'WIFI';

  @override
  void dispose() {}
}

Future<void> pumpFrames(WidgetTester tester) async {
  // 骨架屏扫过动画持续进行；do not use pumpAndSettle on HomePage.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() => appFlowTests();

void appFlowTests({bool loginProfileOnly = false}) {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());
  late Dio dio;
  late ProviderContainer container;
  late DioClient apiClient;
  ProviderContainer createContainer(AuthRepository repository) =>
      ProviderContainer(
        overrides: [
          privacyRepositoryProvider.overrideWithValue(
            _AcceptedPrivacyRepository(),
          ),
          authRepositoryProvider.overrideWithValue(repository),
          dioClientProvider.overrideWithValue(apiClient),
          settingsProvider.overrideWith(TestSettings.new),
        ],
      );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    // #31：Auth.build 从同步 SharedPreferences 读同意记录才恢复会话；
    // 这里的 mock 必须与下面 `_AcceptedPrivacyRepository` 覆盖一致
    // （都表示已同意），否则存了会话的测试会落到登录页。不存会话
    // 的测试仍落登录页，不受影响。
    SharedPreferences.setMockInitialValues({});
    seedPrivacyPreferences(consented: true);
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    apiClient = DioClient(
      storage,
      activityDeviceInfoService: TestActivityDeviceInfo(),
      userAgentService: UserAgentService(
        deviceInfo: TestDeviceInfo(),
        networkInfo: TestNetworkInfo(),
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
              'openId':
                  container.read(authProvider).asData?.value?.openId ?? 'x',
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
    container = createContainer(AuthRepository(dio, storage));
  });
  tearDown(() {
    container.dispose();
    dio.close(force: true);
    apiClient.close();
  });

  Future<void> mount(WidgetTester tester) async {
    if (!loginProfileOnly) {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FingertipPiePro(),
      ),
    );
    await pumpFrames(tester);
  }

  for (final scenario in ['verified', 'background', 'course rejected']) {
    testWidgets('combined login and profile initialization: $scenario', (
      tester,
    ) async {
      if (loginProfileOnly) {
        tester.testTextInput.register();
        addTearDown(tester.testTextInput.unregister);
      }
      final course = Completer<ResponseBody>();
      final profile = Completer<ResponseBody>();
      final retry = Completer<ResponseBody>();
      final activities = Completer<ResponseBody>();
      var loginRequests = 0;
      var courseRequests = 0;
      var profileRequests = 0;
      final profileAuthorizations = <Object?>[];
      final needsBackground = scenario == 'background';
      ResponseBody user(String openId, String name) => jsonResponse({
        'code': 0,
        'data': {
          'id': 1,
          'userId': 1001,
          'openId': openId,
          'studyNumber': '001234',
          'name': name,
        },
      });
      final client = apiClient.dio;
      client.httpClientAdapter = StubAdapter((request) {
        switch (request.uri.path) {
          case ApiEndpoints.login:
            loginRequests++;
            return jsonResponse({'code': 0, 'data': 'issued-token'});
          case ApiEndpoints.userInfo:
            profileRequests++;
            profileAuthorizations.add(request.headers['Authorization']);
            if (request.extra[AuthInterceptor.requiresAuthKey] == false) {
              return user(needsBackground ? ' open ' : 'open', '核验资料');
            }
            return profileRequests == 2 ? profile.future : retry.future;
          case ApiEndpoints.courseLogin:
            courseRequests++;
            return course.future;
          case ApiEndpoints.activityList:
            return activities.future;
          default:
            return jsonResponse({
              'code': 0,
              'data': {'records': [], 'pages': 0},
            });
        }
      });
      container.dispose();
      container = createContainer(
        AuthRepository(
          client,
          storage,
          scheduleRepository: ScheduleRepository(client),
        ),
      );
      await mount(tester);
      await tester.enterText(find.byKey(const Key('openIdField')), 'open');
      await tester.enterText(find.byKey(const Key('passwordField')), 'password');
      await tester.pump();
      final button = find.byKey(const Key('loginButton'));
      expect(tester.widget<AppButton>(button).onPressed, isNotNull);
      await tester.ensureVisible(button);
      if (loginProfileOnly) {
        tester.widget<AppButton>(button).onPressed!();
      } else {
        await tester.tap(button);
      }
      for (var i = 0; i < 8 && courseRequests == 0; i++) {
        await pumpFrames(tester);
        if (container.read(authProvider).hasError) break;
      }
      expect(loginRequests, 1);
      final auth = container.read(authProvider);
      expect(auth.hasError, isFalse, reason: auth.error?.toString());
      expect(profileRequests, 1);
      expect(courseRequests, 1);
      expect(profileAuthorizations, ['Bearer issued-token']);
      expect(tester.widget<AppButton>(button).isLoading, isTrue);
      expect(find.byType(SplashPage), findsNothing);
      expect(await storage.getSession(), isNull);

      if (scenario == 'course rejected') {
        course.complete(
          jsonResponse({'success': false, 'code': 500, 'message': '凭据错误'}),
        );
        await pumpFrames(tester);
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.byType(ActivityPage), findsNothing);
        expect(find.textContaining('课表登录失败'), findsOneWidget);
        expect(await storage.getSession(), isNull);
        expect(profileRequests, 1);
        return;
      }

      course.complete(
        jsonResponse({
          'success': true,
          'code': 200,
          'data': {'token': 'course-token'},
        }),
      );
      await pumpFrames(tester);
      expect(container.read(appRouterProvider).state.uri.path, '/activity');
      expect(find.byType(SplashPage), findsNothing);
      expect(find.byType(ActivityPlaceholder), findsOneWidget);
      expect((await storage.getSession())?.courseToken, 'course-token');
      expect(profileRequests, needsBackground ? 2 : 1);
      await tester.tap(find.text('我的').last);
      await pumpFrames(tester);
      expect(find.byType(ProfilePage), findsOneWidget);
      if (needsBackground) {
        expect(find.byType(AppSkeleton), findsAtLeastNWidgets(2));
        expect(find.text('核验资料'), findsNothing);
        expect(profileRequests, 2);
        if (!loginProfileOnly) {
          for (var width = 320; width <= 1280; width += 40) {
            tester.view.physicalSize = Size(width.toDouble(), 844);
            await tester.pump();
            expect(tester.takeException(), isNull, reason: 'profile at $width');
          }
          tester.view.physicalSize = const Size(390, 844);
        }
        profile.complete(jsonResponse({'code': 500, 'message': '资料暂不可用'}));
        await pumpFrames(tester);
        expect(find.text('资料暂不可用'), findsOneWidget);
        expect(find.byTooltip('设置'), findsOneWidget);
        expect(container.read(appRouterProvider).state.uri.path, '/profile');
        await tester.tap(find.text('重试'));
        await pumpFrames(tester);
        expect(find.byType(AppSkeleton), findsAtLeastNWidgets(2));
        expect(profileRequests, 3);
        retry.complete(user('open', '重试取得资料'));
        await pumpFrames(tester);
        expect(find.text('重试取得资料'), findsOneWidget);
        expect(profileRequests, 3);
        expect(profileAuthorizations, List.filled(3, 'Bearer issued-token'));
      } else {
        expect(find.text('核验资料'), findsOneWidget);
        expect(profileRequests, 1);
        final repository = await container.read(userRepositoryProvider.future);
        expect(
          (await repository.loadCached(cacheIdentity: 'open'))?.name,
          '核验资料',
        );
      }
      activities.complete(
        jsonResponse({
          'code': 0,
          'data': {'records': [], 'pages': 0},
        }),
      );
      await pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });
  }

  if (loginProfileOnly) return;

  testWidgets(
    'login opens the anonymous guide and preserves the form on return',
    (tester) async {
      var guideRequests = 0;
      apiClient.dio.httpClientAdapter = StubAdapter((request) {
        expect(request.uri, OpenIdGuideRepository.source);
        expect(request.headers['Authorization'], isNull);
        expect(request.headers['user-sign'], isNull);
        expect(request.headers['device-info'], isNull);
        guideRequests++;
        return ResponseBody.fromString(
          '# 获取教程测试正文',
          200,
          headers: {
            Headers.contentTypeHeader: ['text/markdown; charset=utf-8'],
          },
        );
      });
      await mount(tester);
      final openId = find.byKey(const Key('openIdField'));
      await tester.enterText(openId, 'unsaved-open-id');
      final help = find.widgetWithText(TextButton, '如何获取?');
      final ink = tester.widget<InkWell>(
        find.descendant(of: help, matching: find.byType(InkWell)),
      );
      final hold = await tester.startGesture(tester.getCenter(help));
      await tester.pump(const Duration(milliseconds: 700));
      final heldStates = {...ink.statesController!.value};
      final heldOverlay = ink.overlayColor!.resolve(heldStates);
      await hold.cancel();
      await tester.pump();
      expect(heldStates, contains(WidgetState.pressed));
      expect(heldOverlay, Colors.transparent);
      expect(
        ink.overlayColor!.resolve({WidgetState.focused})?.a,
        greaterThan(0),
      );
      expect(guideRequests, 0);

      await tester.tap(help);
      await pumpFrames(tester);
      expect(
        container.read(appRouterProvider).state.uri.path,
        '/login/openid-guide',
      );
      expect(find.text('获取教程测试正文', findRichText: true), findsOneWidget);
      expect(guideRequests, 1);
      await tester.binding.handlePopRoute();
      await pumpFrames(tester);
      expect(
        tester.widget<TextField>(openId).controller?.text,
        'unsaved-open-id',
      );
    },
  );

  testWidgets('activity square, queue and my activities navigation', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    await mount(tester);
    final router = container.read(appRouterProvider);
    expect(router.state.uri.path, '/activity');
    expect(find.byType(ActivityPage), findsOneWidget);
    expect(find.text('首页'), findsNothing);
    await tester.tap(find.text('预报名'));
    await pumpFrames(tester);
    expect(find.byType(RegistrationQueuePage), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await pumpFrames(tester);
    expect(router.state.uri.path, '/activity');
    await tester.tap(find.text('我的').last);
    await pumpFrames(tester);
    expect(find.byType(ProfilePage), findsOneWidget);
    // 批 5 我的页总览卡：三指标 +「查看全部」进我的活动页（旧版
    //「暂无活动记录」AppCard 入口已随原型重建移除）。
    await tester.tap(find.text('查看全部'));
    await pumpFrames(tester);
    expect(router.state.uri.path, '/profile/my-activities');
    expect(find.text('我的活动'), findsOneWidget);
    expect(find.text('暂无参与活动'), findsOneWidget);
    for (final width in [
      320.0,
      390.0,
      700.0,
      1000.0,
      1280.0,
      1600.0,
      900.0,
      320.0,
    ]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byType(BackButton));
    await pumpFrames(tester);
    expect(router.state.uri.path, '/profile');
    expect(find.byType(ProfilePage), findsOneWidget);
  });

  testWidgets(
    'OpenId and password log in, navigate to profile, log out and autofill',
    (tester) async {
      final reply = Completer<ResponseBody>();
      var requests = 0;
      dio.httpClientAdapter = StubAdapter((request) {
        if (request.method == 'GET') {
          return jsonResponse({
            'code': 0,
            'data': {'id': 1, 'userId': 1001, 'openId': 'test-open'},
          });
        }
        requests++;
        expect(request.data, {'openId': 'test-open', 'littleOpenId': ''});
        return reply.future;
      });
      await mount(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .onPressed,
        isNull,
      );
      expect(find.text('请填写 OpenId'), findsOneWidget);
      expect(requests, 0);
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'test-little',
      );
      await tester.enterText(find.byKey(const Key('openIdField')), '   ');
      await tester.pump();
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .onPressed,
        isNull,
      );
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'test-password',
      );
      await tester.enterText(find.byKey(const Key('openIdField')), 'test-open');
      await tester.pump();
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .onPressed,
        isNotNull,
      );
      await tester.ensureVisible(find.byKey(const Key('loginButton')));
      await tester.tap(find.byKey(const Key('loginButton')));
      await pumpFrames(tester);
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .isLoading,
        isTrue,
      );
      expect(requests, 1);
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .onPressed,
        isNull,
      );
      reply.complete(
        jsonResponse({'code': 0, 'message': '成功', 'data': 'test-jwt'}),
      );
      await pumpFrames(tester);
      expect(find.byType(ActivityPage), findsOneWidget);
      await tester.tap(find.text('预报名'));
      await tester.pumpAndSettle();
      expect(find.byType(RegistrationQueuePage), findsOneWidget);
      expect(find.text('暂无预报名任务'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityPage), findsOneWidget);
      expect(find.text('登录成功，欢迎回来。'), findsOneWidget);
      expect(await storage.getToken(), 'test-jwt');
      await tester.tap(find.text('我的').last);
      await pumpFrames(tester);
      await tester.scrollUntilVisible(find.byTooltip('设置'), 200);
      await tester.tap(find.byTooltip('设置'));
      await pumpFrames(tester);
      expect(find.byType(SettingsPage), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('logoutSettingsItem')),
        200,
      );
      await pumpFrames(tester);
      await tester.tap(find.byKey(const Key('logoutSettingsItem')));
      await pumpFrames(tester);
      expect(find.text('待执行的预报名任务将停止，已执行预报名的活动不受影响。确定要退出登录吗？'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await pumpFrames(tester);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(await storage.getToken(), 'test-jwt');
      await tester.tap(find.byKey(const Key('logoutSettingsItem')));
      await pumpFrames(tester);
      await tester.tap(find.text('确认退出'));
      await pumpFrames(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(await storage.getToken(), isNull);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('openIdField')))
            .controller
            ?.text,
        'test-open',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('passwordField')))
            .controller
            ?.text,
        'test-password',
      );
      expect(find.byKey(const Key('savedLoginIdentityHint')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('remembered identity can be submitted without editing fields', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'old-token',
      openId: 'remembered-open',
      littleOpenId: 'remembered-little',
      password: 'remembered-password',
    );
    await storage.clearToken();
    var requests = 0;
    dio.httpClientAdapter = StubAdapter((request) {
      if (request.method == 'GET') {
        return jsonResponse({
          'code': 0,
          'data': {'id': 1, 'userId': 1001, 'openId': 'remembered-open'},
        });
      }
      requests++;
      expect(request.data, {'openId': 'remembered-open', 'littleOpenId': ''});
      return jsonResponse({'code': 0, 'message': '成功', 'data': 'new-token'});
    });

    await mount(tester);
    expect(find.byKey(const Key('savedLoginIdentityHint')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('loginButton')));
    await tester.tap(find.byKey(const Key('loginButton')));
    await pumpFrames(tester);

    expect(requests, 1);
    expect(find.byType(ActivityPage), findsOneWidget);
    expect(await storage.getToken(), 'new-token');
  });

  testWidgets(
    'login form applies an identity that becomes available after initial load',
    (tester) async {
      await mount(tester);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('openIdField')))
            .controller
            ?.text,
        isEmpty,
      );

      await storage.saveToken(
        jwtToken: 'test-token',
        openId: 'later-open',
        littleOpenId: 'later-little',
        password: 'later-password',
      );
      await storage.clearToken();
      container.invalidate(savedLoginIdentityProvider);
      await pumpFrames(tester);

      expect(
        tester
            .widget<TextField>(find.byKey(const Key('openIdField')))
            .controller
            ?.text,
        'later-open',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('passwordField')))
            .controller
            ?.text,
        'later-password',
      );
      expect(find.byKey(const Key('savedLoginIdentityHint')), findsOneWidget);
    },
  );

  testWidgets('saved session goes directly to activity', (tester) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: '',
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FingertipPiePro(),
      ),
    );
    await tester.pump();
    expect(find.byType(LoginPage), findsNothing);
    await pumpFrames(tester);
    expect(find.byType(ActivityPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets(
      'schedule branch and profile navigation remain isolated at $width',
      (tester) async {
        await storage.saveToken(
          jwtToken: 'test-jwt',
          openId: 'x',
          littleOpenId: '',
        );
        await mount(tester);
        tester.view.physicalSize = Size(width, 900);
        await pumpFrames(tester);
        await tester.tap(find.text('日程').last);
        await pumpFrames(tester);
        expect(
          container
              .read(appRouterProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/schedule',
        );
        expect(find.text('我的日程'), findsOneWidget);
        expect(await storage.getToken(), 'test-jwt');
        await tester.tap(find.text('我的').last);
        await pumpFrames(tester);
        expect(
          container
              .read(appRouterProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/profile',
        );
        if (width < 900) {
          expect(
            tester
                .widget<AppNavigation>(find.byType(AppNavigation))
                .selectedIndex,
            2,
          );
        } else {
          expect(
            tester
                .widget<NavigationRail>(find.byType(NavigationRail))
                .selectedIndex,
            2,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('desktop home uses rail navigation without layout overflow', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FingertipPiePro(),
      ),
    );
    await pumpFrames(tester);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('activity and profile reflow across supported window sizes', (
    tester,
  ) async {
    const sizes = [
      Size(390, 844),
      Size(430, 932),
      Size(768, 1024),
      Size(1024, 768),
      Size(1280, 720),
      Size(1366, 768),
      Size(1920, 1080),
      Size(2560, 1440),
      Size(3840, 2160),
    ];
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = sizes.first;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FingertipPiePro(),
      ),
    );
    await pumpFrames(tester);
    expect(find.byType(ActivityPage), findsOneWidget);
    for (final size in sizes) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    container.read(appRouterProvider).go('/profile');
    await pumpFrames(tester);
    expect(find.byType(ProfilePage), findsOneWidget);
    for (final size in sizes.reversed) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'profile settings and about support large text on a small screen',
    (tester) async {
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await mount(tester);
      tester.view.physicalSize = const Size(320, 700);
      container.read(appRouterProvider).go('/profile');
      await pumpFrames(tester);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(theme: AppTheme.light, home: const SettingsPage()),
        ),
      );
      await tester.pump();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const AboutPage()),
      );
      await tester.pump();
      expect(find.byType(AboutPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('activity search stays usable with the keyboard open', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    await mount(tester);
    await tester.tap(find.text('活动').last);
    await pumpFrames(tester);
    await tester.tap(find.byKey(const Key('activitySearchField')));
    tester.view.viewInsets = const FakeViewPadding(bottom: 400);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    await tester.enterText(find.byKey(const Key('activitySearchField')), '测试');
    await tester.pump();
    expect(
      tester.getBottomRight(find.byKey(const Key('activitySearchField'))).dy,
      lessThanOrEqualTo(844 - 400),
    );
    expect(find.text('测试'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom navigation remains fixed while branches slide', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    await mount(tester);
    final navigation = find.byType(AppNavigation);
    expect(navigation, findsOneWidget);
    final before = tester.getRect(navigation);
    final element = tester.element(navigation);
    // The app starts on the activity branch, so switch to a different
    // existing branch (schedule) to observe the slide.
    await tester.tap(find.text('日程').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(navigation, findsOneWidget);
    expect(tester.element(navigation), same(element));
    expect(tester.getRect(navigation), before);
    expect(tester.getTopLeft(find.byType(ActivityPage)).dx, lessThan(0));
    expect(tester.getTopLeft(find.byType(SchedulePage)).dx, greaterThan(0));
    await pumpFrames(tester);
    await tester.tap(find.text('我的').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(navigation, findsOneWidget);
    expect(tester.element(navigation), same(element));
    expect(tester.getRect(navigation), before);
    await pumpFrames(tester);
    await tester.scrollUntilVisible(find.byTooltip('设置'), 200);
    await tester.tap(find.byTooltip('设置'));
    await pumpFrames(tester);
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(navigation, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'settings and about routes animate in both directions',
    (tester) async {
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      await mount(tester);
      container.read(appRouterProvider).go('/profile');
      await pumpFrames(tester);
      await tester.scrollUntilVisible(find.byTooltip('设置'), 200);
      await tester.tap(find.byTooltip('设置'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getTopLeft(find.byType(SettingsPage)).dx, greaterThan(0));
      expect(tester.getTopLeft(find.byType(ProfilePage)).dx, lessThan(0));
      await pumpFrames(tester);

      await tester.ensureVisible(find.byKey(const Key('aboutSettingsItem')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('aboutSettingsItem')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getTopLeft(find.byType(AboutPage)).dx, greaterThan(0));
      expect(tester.getTopLeft(find.byType(SettingsPage)).dx, lessThan(0));
      await pumpFrames(tester);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getTopLeft(find.byType(AboutPage)).dx, greaterThan(0));
      expect(tester.getTopLeft(find.byType(SettingsPage)).dx, lessThan(0));
      await pumpFrames(tester);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'activity detail animates over the shell and back',
    (tester) async {
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      await mount(tester);
      final router = container.read(appRouterProvider);
      router.go('/activity');
      await pumpFrames(tester);
      router.push('/activity/41032');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        tester.getTopLeft(find.byType(ActivityDetailPage)).dx,
        greaterThan(0),
      );
      expect(tester.getTopLeft(find.byType(ActivityPage)).dx, lessThan(0));
      await pumpFrames(tester);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        tester.getTopLeft(find.byType(ActivityDetailPage)).dx,
        greaterThan(0),
      );
      expect(tester.getTopLeft(find.byType(ActivityPage)).dx, lessThan(0));
      await pumpFrames(tester);
      expect(find.byType(ActivityPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('sign-out evaluation opens above the activity detail', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    await mount(tester);
    final router = container.read(appRouterProvider);
    router.go('/activity');
    await pumpFrames(tester);
    router.push('/activity/41032');
    await pumpFrames(tester);
    final session = container.read(authProvider).asData!.value!;
    router.push(
      '/activity/41032/evaluation-preview',
      extra: SignOutEvaluationRouteContext(
        query: SignOutEvaluationRuleQuery.preview(activityId: 41032, signId: 2),
        session: session,
      ),
    );
    await pumpFrames(tester);
    expect(find.byType(SignOutEvaluationPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home and square loading follow theme changes in settings', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    container.dispose();
    container = ProviderContainer(
      overrides: [
        privacyRepositoryProvider.overrideWithValue(
          _AcceptedPrivacyRepository(),
        ),
        authRepositoryProvider.overrideWithValue(AuthRepository(dio, storage)),
        dioClientProvider.overrideWithValue(apiClient),
        settingsProvider.overrideWith(TestSettings.new),
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(preferences: _ThemeTestPreferences()),
        ),
      ],
    );
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    final pending = Completer<ResponseBody>();
    apiClient.dio.httpClientAdapter = StubAdapter((request) {
      if (request.path == ApiEndpoints.myActivities ||
          request.path == ApiEndpoints.activityList) {
        return pending.future;
      }
      if (request.path == ApiEndpoints.userInfo) {
        return jsonResponse({
          'code': 0,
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
      }
      return jsonResponse({'code': 0, 'data': <Object?>[]});
    });
    await mount(tester);

    // 自定义灰条骨架底色：浅色 #EEECE8、深色 #302D29（proto_tokens
    // plazaSkeletonBlock）；高光渐变块用 decoration 不带 color，不会误判。
    void expectSkeleton(Color block) {
      final skeleton = find.descendant(
        of: find.byType(ActivityPlaceholder),
        matching: find.byWidgetPredicate(
          (w) => w is Container && w.color == block,
        ),
      );
      expect(skeleton, findsWidgets);
    }

    expectSkeleton(const Color(0xFFEEECE8));
    container.read(appRouterProvider).go('/activity');
    await pumpFrames(tester);
    expectSkeleton(const Color(0xFFEEECE8));
    container.read(appRouterProvider).go('/profile/settings');
    await pumpFrames(tester);
    await tester.tap(find.byKey(const Key('appearanceSettingsItem')));
    await pumpFrames(tester);
    await tester.tap(find.text('深色模式'));
    await pumpFrames(tester);
    container.read(appRouterProvider).go('/home');
    await pumpFrames(tester);
    expectSkeleton(const Color(0xFF302D29));
    container.read(appRouterProvider).go('/activity');
    await pumpFrames(tester);
    expectSkeleton(const Color(0xFF302D29));
    container.read(appRouterProvider).go('/profile/settings');
    await pumpFrames(tester);
    await tester.tap(find.byKey(const Key('appearanceSettingsItem')));
    await pumpFrames(tester);
    await tester.tap(find.text('浅色模式'));
    await pumpFrames(tester);
    container.read(appRouterProvider).go('/home');
    await pumpFrames(tester);
    expectSkeleton(const Color(0xFFEEECE8));
    container.read(appRouterProvider).go('/activity');
    await pumpFrames(tester);
    expectSkeleton(const Color(0xFFEEECE8));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'home shows loading and empty states and keeps shell navigation',
    (tester) async {
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      final activitiesReply = Completer<ResponseBody>();
      apiClient.dio.httpClientAdapter = StubAdapter((request) {
        return switch (request.path) {
          ApiEndpoints.userInfo => jsonResponse({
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
          }),
          ApiEndpoints.myActivities => activitiesReply.future,
          ApiEndpoints.activityList => jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'records': <Object?>[],
              'current': 1,
              'pages': 0,
              'total': 0,
            },
          }),
          _ => jsonResponse({'code': 0, 'message': '成功', 'data': <Object?>[]}),
        };
      });

      await mount(tester);
      // The app lands on the activity square now; the my-activities page
      // under test lives at /profile/my-activities.
      container.read(appRouterProvider).go('/profile/my-activities');
      await pumpFrames(tester);
      expect(find.byType(ActivityPlaceholder), findsOneWidget);

      activitiesReply.complete(
        jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'records': <Object?>[],
            'current': 1,
            'pages': 0,
            'total': 0,
          },
        }),
      );
      await pumpFrames(tester);
      expect(find.byType(ProtoPfEmptyState), findsOneWidget);
      expect(find.text('暂无参与活动'), findsOneWidget);
      expect(find.byType(ActivityPlaceholder), findsNothing);

      // The my-activities page no longer has the greeting header that used
      // to link to the profile (pre-debed7f home); navigate there directly
      // to continue the shell-navigation part of this test.
      container.read(appRouterProvider).go('/profile');
      await pumpFrames(tester);
      expect(find.byType(ProfilePage), findsOneWidget);

      // /home is an alias that redirects to the activity square.
      container.read(appRouterProvider).go('/home');
      await pumpFrames(tester);
      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/activity',
      );
      expect(find.byType(ActivityPage), findsOneWidget);

      // The my-activities page still offers its own way back to the square.
      container.read(appRouterProvider).go('/profile/my-activities');
      await pumpFrames(tester);
      await tester.tap(find.text('浏览活动广场'));
      await pumpFrames(tester);
      expect(find.byType(ActivityPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  ResponseBody myActivitiesReply(
    List<Map<String, dynamic>> records, {
    int current = 1,
    int pages = 1,
  }) => jsonResponse({
    'code': 0,
    'message': '成功',
    'data': {'records': records, 'current': current, 'pages': pages},
  });

  Future<void> mountRefreshHome(
    WidgetTester tester,
    FutureOr<ResponseBody> Function(RequestOptions) reply, {
    Size size = const Size(390, 844),
  }) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    final fallback = (apiClient.dio.httpClientAdapter as StubAdapter).reply;
    apiClient.dio.httpClientAdapter = StubAdapter((request) {
      if (request.path == ApiEndpoints.myActivities) {
        expect(request.data, {
          'status': '',
          'way': 1,
          'current': isPositive,
          'size': 10,
        });
        expect(request.headers['Authorization'], 'Bearer test-jwt');
        return reply(request);
      }
      return fallback(request);
    });
    await mount(tester);
    container.read(appRouterProvider).go('/profile/my-activities');
    tester.view.physicalSize = size;
    await pumpFrames(tester);
  }

  Future<void> pullHome(WidgetTester tester) async {
    // 批 5：我的活动页改用 ListView（AppPullRefresh 直接跟踪指针位移，
    // 不是 RefreshIndicator/CustomScrollView）。
    await tester.drag(find.byType(ListView), const Offset(0, 450));
    await pumpFrames(tester);
  }

  /// 派生 provider（activityProvider ← myActivitiesProvider）比重拉数据的
  /// 页面晚一拍：轮询等它落定再断言，不要只多一次 pump（时序脆弱）。
  Future<void> waitForActivity(
    WidgetTester tester,
    bool Function(AsyncValue<List<Activity>> value) ready,
  ) async {
    for (var i = 0; i < 20; i++) {
      if (ready(container.read(activityProvider))) return;
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  for (final platform in [
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.windows,
  ]) {
    for (final empty in [true, false]) {
      testWidgets(
        'home pulls to refresh $platform ${empty ? 'empty' : 'short'} list',
        (tester) async {
          var reads = 0;
          final reply = Completer<ResponseBody>();
          await mountRefreshHome(
            tester,
            (_) {
              reads++;
              return reads == 1
                  ? myActivitiesReply(
                      empty
                          ? []
                          : [
                              {'id': 1, 'name': '刷新前活动'},
                            ],
                    )
                  : reply.future;
            },
            size: platform == TargetPlatform.windows
                ? const Size(1280, 900)
                : const Size(390, 844),
          );
          expect(reads, 1);
          await pullHome(tester);
          expect(reads, 2);
          expect(find.text('正在刷新'), findsOneWidget);
          if (!empty) expect(find.text('刷新前活动'), findsOneWidget);
          await pullHome(tester);
          expect(reads, 2);
          reply.complete(
            myActivitiesReply([
              {'id': 2, 'name': '刷新后活动'},
            ]),
          );
          await pumpFrames(tester);
          expect(find.text('刷新后活动'), findsOneWidget);
          expect(find.text('刷新前活动'), findsNothing);
          expect(find.text('暂无参与活动'), findsNothing);
          expect(find.text('正在刷新'), findsNothing);
          await waitForActivity(
            tester,
            (value) =>
                value.asData?.value.map((a) => a.id).toList().join(',') == '2',
          );
          expect(container.read(activityProvider).requireValue.single.id, '2');
          expect(tester.takeException(), isNull);
        },
        variant: TargetPlatformVariant({platform}),
      );
    }
  }

  for (final failure in ['business', 'http', 'malformed']) {
    testWidgets(
      'home refresh handles $failure failure and recovers by pulling',
      (tester) async {
        var reads = 0;
        await mountRefreshHome(tester, (_) {
          reads++;
          if (reads == 2) {
            return switch (failure) {
              'http' => jsonResponse({'message': '不可用'}, status: 503),
              'malformed' => jsonResponse({'code': 0, 'data': 'invalid'}),
              _ => jsonResponse({'code': 500, 'message': '不可用'}),
            };
          }
          return myActivitiesReply([
            {'id': reads, 'name': '活动$reads'},
          ]);
        });
        await pullHome(tester);
        expect(reads, 2);
        expect(find.text('活动加载失败'), findsOneWidget);
        expect(find.text('正在刷新'), findsNothing);
        await waitForActivity(tester, (value) => value.hasError);
        expect(container.read(activityProvider).hasError, isTrue);
        expect(tester.takeException(), isNull);
        await pullHome(tester);
        expect(reads, 3);
        expect(find.text('活动3'), findsOneWidget);
        expect(find.text('活动加载失败'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('home refresh replaces all pages and waits for the last page', (
    tester,
  ) async {
    final requestedPages = <int>[];
    final lastPage = Completer<ResponseBody>();
    await mountRefreshHome(tester, (request) {
      final current = (request.data as Map)['current'] as int;
      requestedPages.add(current);
      if (requestedPages.length == 1) {
        return myActivitiesReply([
          {'id': 9, 'name': '旧活动'},
        ]);
      }
      if (current == 2) return lastPage.future;
      return myActivitiesReply([
        {'id': 1, 'name': '第一页活动'},
      ], pages: 2);
    });
    await pullHome(tester);
    expect(requestedPages, [1, 1, 2]);
    expect(find.text('正在刷新'), findsOneWidget);
    lastPage.complete(
      myActivitiesReply(
        [
          {'id': 1, 'name': '第一页活动'},
          {'id': 2, 'name': '第二页活动'},
        ],
        current: 2,
        pages: 2,
      ),
    );
    await pumpFrames(tester);
    await waitForActivity(
      tester,
      (value) =>
          value.asData?.value.map((a) => a.id).toList().join(',') == '1,2',
    );
    expect(container.read(activityProvider).requireValue.map((a) => a.id), [
      '1',
      '2',
    ]);
    expect(find.text('旧活动'), findsNothing);
    expect(find.text('正在刷新'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'home refresh stays stable during resizing and leaving the page',
    (tester) async {
      var reads = 0;
      final reply = Completer<ResponseBody>();
      await mountRefreshHome(tester, (_) {
        reads++;
        return reads == 1 ? myActivitiesReply([]) : reply.future;
      });
      await pullHome(tester);
      expect(reads, 2);
      for (final width in [
        for (var w = 320; w <= 1600; w += 40) w,
        for (var w = 1600; w >= 320; w -= 40) w,
      ]) {
        tester.view.physicalSize = Size(width.toDouble(), 900);
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull, reason: 'width=$width');
      }
      expect(reads, 2);
      container.read(appRouterProvider).go('/profile');
      await pumpFrames(tester);
      reply.complete(myActivitiesReply([]));
      await pumpFrames(tester);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(tester.takeException(), isNull);
      container.read(appRouterProvider).go('/profile/my-activities');
      await pumpFrames(tester);
      expect(find.text('暂无参与活动'), findsOneWidget);
      expect(reads, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('home retries an error and opens a loaded activity', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    var activityRequests = 0;
    apiClient.dio.httpClientAdapter = StubAdapter((request) {
      if (request.path == ApiEndpoints.userInfo) {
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
      }
      if (request.path == ApiEndpoints.myActivities) {
        activityRequests++;
        if (activityRequests == 1) {
          return jsonResponse({'code': 500, 'message': '活动服务暂不可用'});
        }
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'records': [
              {
                'id': 41032,
                'name': '校园志愿服务活动',
                'siteName': '校园活动中心',
                'beginTime': '2026-10-05 14:00:00',
                'endTime': '2026-10-05 16:00:00',
                'enrollBeginTime': '2026-09-28 09:00:00',
                'enrollEndTime': '2026-10-04 18:00:00',
                'status': 4,
                'statusName': '待开始',
                'isEnroll': true,
              },
            ],
            'current': 1,
            'pages': 1,
            'total': 1,
          },
        });
      }
      return jsonResponse({'code': 0, 'message': '成功', 'data': <Object?>[]});
    });

    await mount(tester);
    container.read(appRouterProvider).go('/profile/my-activities');
    await pumpFrames(tester);
    expect(find.byType(AppErrorState), findsOneWidget);
    expect(find.text('活动加载失败'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await pumpFrames(tester);

    expect(activityRequests, 2);
    // 我的活动页卡片使用 _MyActivityCard，仅展示活动状态标签（不展示「已报名」）。
    expect(find.text('校园志愿服务活动'), findsOneWidget);
    expect(find.text('已报名'), findsNothing);
    await tester.tap(find.text('校园志愿服务活动'));
    await pumpFrames(tester);
    expect(find.byType(ActivityDetailPage), findsOneWidget);
    expect(
      tester.widget<ActivityDetailPage>(find.byType(ActivityDetailPage)).id,
      '41032',
    );
    await tester.tap(find.byTooltip('返回活动列表'));
    await pumpFrames(tester);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(ActivityPage), findsNothing);
    expect(
      container.read(appRouterProvider).routeInformationProvider.value.uri.path,
      '/profile/my-activities',
    );
    expect(activityRequests, 2);
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('queue activity details preserve the route stack at $width', (
      tester,
    ) async {
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      final now = DateTime.now();
      final opens = now.add(const Duration(hours: 1));
      Map<String, dynamic> activity(String id) => {
        'id': int.parse(id),
        'name': '队列导航活动$id',
        'siteName': '校园活动中心',
        'beginTime': now.add(const Duration(days: 2)).toIso8601String(),
        'endTime': now.add(const Duration(days: 3)).toIso8601String(),
        'enrollBeginTime': opens.toIso8601String(),
        'enrollEndTime': now.add(const Duration(days: 1)).toIso8601String(),
        'status': 4,
        'statusName': '待开始',
      };
      final defaultAdapter = apiClient.dio.httpClientAdapter as StubAdapter;
      var writes = 0;
      apiClient.dio.httpClientAdapter = StubAdapter((request) {
        if (request.method != 'GET' &&
            request.path != ApiEndpoints.myActivities &&
            request.path != ApiEndpoints.activityList) {
          writes++;
        }
        return switch (request.path) {
          ApiEndpoints.myApplicantInfo => jsonResponse({
            'code': 0,
            'data': {'isEnroll': false},
          }),
          ApiEndpoints.activityDetail => jsonResponse({
            'code': 0,
            'data': activity('${request.queryParameters['id']}'),
          }),
          _ => defaultAdapter.reply(request),
        };
      });
      await mount(tester);
      tester.view.physicalSize = Size(width, 844);
      final router = container.read(appRouterProvider);
      router.go('/activity');
      await pumpFrames(tester);
      router.go('/home');
      await pumpFrames(tester);
      final queue = container.read(activityRegistrationQueueProvider.notifier);
      for (final id in ['41032', '41033']) {
        final draft = ActivityRegistrationDraft(
          activityId: id,
          currentUserId: 'x',
          role: 2,
          enrollWay: 1,
          updatedAt: now,
        );
        container
            .read(activityRegistrationDraftStoreProvider.notifier)
            .save(draft);
        queue.arm(
          draft,
          Activity(
            id: id,
            title: '队列导航活动$id',
            location: '校园活动中心',
            enrollBeginAt: opens,
            enrollEndAt: now.add(const Duration(days: 1)),
          ),
        );
      }
      try {
        await pumpFrames(tester);
        await tester.tap(find.text('预报名'));
        await pumpFrames(tester);
        expect(find.byType(RegistrationQueuePage), findsOneWidget);
        // 选择模式：AppBar「选择」→ 点卡片选中首个任务，
        // 底部栏显示已选 1 项；退出选择模式会清空已选（08 行为）。
        await tester.tap(find.text('选择'));
        await pumpFrames(tester);
        await tester.tap(find.text('队列导航活动41032'));
        await pumpFrames(tester);
        // 底部栏计数是 RichText，textContaining 须加 findRichText。
        expect(
          find.textContaining('已选 1 项', findRichText: true),
          findsOneWidget,
        );
        await tester.tap(find.text('完成'));
        await pumpFrames(tester);
        expect(find.textContaining('已选 0 项', findRichText: true), findsNothing);
        // 非选择模式下点卡片进详情（不再有「活动详情」按钮）。
        for (final id in ['41032', '41032', '41033']) {
          await tester.ensureVisible(find.text('队列导航活动$id'));
          await tester.tap(find.text('队列导航活动$id'));
          await pumpFrames(tester);
          expect(tester.takeException(), isNull);
          expect(find.byType(ActivityDetailPage), findsOneWidget);
          expect(
            tester
                .widget<ActivityDetailPage>(find.byType(ActivityDetailPage))
                .id,
            id,
          );
          if (id == '41033') {
            await tester.binding.handlePopRoute();
          } else {
            await tester.tap(find.byTooltip('返回活动列表'));
          }
          await pumpFrames(tester);
          expect(find.byType(RegistrationQueuePage), findsOneWidget);
          expect(router.state.uri.path, '/registration-queue');
          expect(queue.taskFor(id)?.status, RegistrationTaskStatus.waiting);
        }
        await tester.tap(find.byType(BackButton));
        await pumpFrames(tester);
        expect(find.byType(ActivityPage), findsOneWidget);
        router.go('/registration-queue');
        await pumpFrames(tester);
        await tester.tap(find.text('队列导航活动41032'));
        await pumpFrames(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(ActivityDetailPage), findsOneWidget);
        await tester.tap(find.byTooltip('返回活动列表'));
        await pumpFrames(tester);
        expect(find.byType(RegistrationQueuePage), findsOneWidget);
        expect(writes, 0);
      } finally {
        queue.cancel(container.read(activityRegistrationQueueProvider));
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }

  for (final width in [390.0, 1280.0]) {
    for (final source in ['/home', '/activity']) {
      testWidgets('detail returns to $source and retains its list at $width', (
        tester,
      ) async {
        await storage.saveToken(
          jwtToken: 'test-jwt',
          openId: 'x',
          littleOpenId: 'y',
        );
        final defaultAdapter = apiClient.dio.httpClientAdapter as StubAdapter;
        var listRequests = 0;
        Map<String, dynamic> activity(int id) => {
          'id': id,
          'name': '导航回归活动 $id',
          'siteName': '校园活动中心',
          'beginTime': '2020-10-05 14:00:00',
          'endTime': '2020-10-05 16:00:00',
          'status': 8,
          'statusName': '已完结',
        };
        apiClient.dio.httpClientAdapter = StubAdapter((request) {
          switch (request.path) {
            case ApiEndpoints.userInfo:
              return defaultAdapter.reply(request);
            case ApiEndpoints.myActivities:
            case ApiEndpoints.activityList:
              listRequests++;
              return jsonResponse({
                'code': 0,
                'data': {
                  'records': List.generate(
                    24,
                    (index) => activity(51000 + index),
                  ),
                  'current': 1,
                  'pages': 1,
                  'total': 24,
                },
              });
            case ApiEndpoints.myApplicantInfo:
              return jsonResponse({
                'code': 0,
                'data': {'isEnroll': false},
              });
            case ApiEndpoints.activityDetail:
              return jsonResponse({
                'code': 0,
                'data': activity(
                  int.parse(request.queryParameters['id'] as String),
                ),
              });
            default:
              return jsonResponse({'code': 0, 'data': <Object?>[]});
          }
        });
        await mount(tester);
        tester.view.physicalSize = Size(width, 844);
        final router = container.read(appRouterProvider);
        // '/home' used to be the my-activities page; it is now an alias
        // that redirects to the activity square, while my-activities
        // lives at /profile/my-activities. Keep both coverages: the alias
        // redirect and the my-activities list return.
        final isMyActivities = source == '/home';
        if (isMyActivities) {
          router.go('/home');
          await pumpFrames(tester);
          expect(router.routeInformationProvider.value.uri.path, '/activity');
          router.go('/profile/my-activities');
        } else {
          router.go(source);
        }
        await pumpFrames(tester);
        if (isMyActivities) {
          // 我的活动按 08 每组先显示 3 条；先展开更多（每次 +9），
          // 列表足够长才能滚动（24 条全为已结束组）。
          await tester.tap(find.text('展开更多已结束活动'));
          await pumpFrames(tester);
          await tester.tap(find.text('展开更多已结束活动'));
          await pumpFrames(tester);
        }
        final page = find.byType(isMyActivities ? HomePage : ActivityPage);
        final expectedPath = isMyActivities ? '/profile/my-activities' : source;
        // 广场搜索框 TextField 内部也有 Scrollable（maxScrollExtent 0），
        // .first 会取到它；活动分支直接取 Key('activityList') 的 Scrollable。
        final scrollable = isMyActivities
            ? find.descendant(of: page, matching: find.byType(Scrollable)).first
            : find.descendant(
                of: find.byKey(const Key('activityList')),
                matching: find.byType(Scrollable),
              );
        await tester.drag(scrollable, const Offset(0, -400));
        await pumpFrames(tester);
        final scrollState = tester.state<ScrollableState>(scrollable);
        final offset = scrollState.position.pixels;
        expect(offset, greaterThan(0));
        final requestsBefore = listRequests;

        for (var attempt = 0; attempt < 2; attempt++) {
          // 我的活动页用原型卡片（_MyActivityCard），不用 ActivityCard：
          // 按标题点卡进详情，id 从标题取。
          final String id;
          if (isMyActivities) {
            final title = find.textContaining('导航回归活动').hitTestable().first;
            id = tester.widget<Text>(title).data!.replaceFirst('导航回归活动 ', '');
            await tester.tap(title);
          } else {
            final card = find.byType(ActivityCard).hitTestable().first;
            id = tester.widget<ActivityCard>(card).activity.id;
            await tester.tap(card);
          }
          await pumpFrames(tester);
          expect(find.byType(ActivityDetailPage), findsOneWidget);
          expect(
            tester
                .widget<ActivityDetailPage>(find.byType(ActivityDetailPage))
                .id,
            id,
          );
          if (attempt == 0) {
            expect(find.text('导航回归活动 $id'), findsOneWidget);
            await tester.tap(find.byTooltip('返回活动列表'));
          } else {
            await tester.binding.handlePopRoute();
          }
          await pumpFrames(tester);
          expect(find.byType(ActivityDetailPage), findsNothing);
          expect(page, findsOneWidget);
          expect(router.routeInformationProvider.value.uri.path, expectedPath);
          expect(tester.state<ScrollableState>(scrollable), same(scrollState));
          expect(scrollState.position.pixels, offset);
          expect(listRequests, requestsBefore);
          if (isMyActivities) {
            // My-activities is a full-screen page above the shell, so it
            // has no branch navigation of its own.
            expect(
              width < AppBreakpoints.medium
                  ? find.byType(AppNavigation)
                  : find.byType(NavigationRail),
              findsNothing,
            );
          } else {
            final selectedIndex = width < AppBreakpoints.medium
                ? tester
                      .widget<AppNavigation>(find.byType(AppNavigation))
                      .selectedIndex
                : tester
                      .widget<NavigationRail>(find.byType(NavigationRail))
                      .selectedIndex;
            expect(selectedIndex, 0);
          }
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('activity loading and empty states reflow without overflow', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    final activityPageReply = Completer<ResponseBody>();
    var activityRequests = 0;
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
          activityRequests++;
          if (activityRequests == 1) {
            return activityPageReply.future;
          }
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
    await mount(tester);
    container.read(appRouterProvider).go('/activity');
    await tester.pump();
    expect(find.byType(ActivityPage), findsOneWidget);
    expect(find.byType(ActivityPlaceholder), findsOneWidget);

    const sizes = [
      Size(390, 844),
      Size(768, 1024),
      Size(1024, 768),
      Size(1280, 720),
      Size(1920, 1080),
      Size(3840, 2160),
    ];
    for (final size in sizes) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(tester.takeException(), isNull);
    }

    activityPageReply.complete(
      jsonResponse({
        'code': 0,
        'message': '成功',
        'data': {'records': <Object?>[], 'current': 1, 'pages': 0, 'total': 0},
      }),
    );
    await pumpFrames(tester);
    expect(find.text('暂无符合条件的活动'), findsOneWidget);
    // 新版下拉刷新是 AppPullRefresh（下拉 ≥60px 触发）：在列表上往下拉 120px。
    await tester.drag(
      find.byKey(const Key('activityList')),
      const Offset(0, 120),
    );
    await pumpFrames(tester);
    expect(activityRequests, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('activity error state retries without an implicit request loop', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    var activityRequests = 0;
    apiClient.dio.httpClientAdapter = StubAdapter((request) {
      if (request.path == ApiEndpoints.userInfo) {
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'id': 1,
            'userId': 1001,
            'schoolId': 6,
            'name': '测试用户',
            'labelList': <Object?>[],
            'roles': <Object?>[],
          },
        });
      }
      if (request.path == ApiEndpoints.activityList) {
        activityRequests++;
        if (activityRequests == 1) {
          return jsonResponse({'code': 1, 'message': '活动服务暂不可用', 'data': null});
        }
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
      }
      return jsonResponse({'code': 0, 'message': '成功', 'data': <Object?>[]});
    });
    await mount(tester);
    container.read(appRouterProvider).go('/activity');
    await pumpFrames(tester);
    expect(find.text('活动加载失败'), findsOneWidget);
    expect(activityRequests, 1);

    await tester.tap(find.text('重新加载'));
    await pumpFrames(tester);
    expect(find.text('暂无符合条件的活动'), findsOneWidget);
    expect(activityRequests, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'activity branch preserves query scroll and data without extra requests',
    (tester) async {
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      var activityRequests = 0;
      apiClient.dio.httpClientAdapter = StubAdapter((request) {
        if (request.path == ApiEndpoints.userInfo) {
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'id': 1,
              'userId': 1001,
              'schoolId': 6,
              'name': '测试用户',
              'labelList': <Object?>[],
              'roles': <Object?>[],
            },
          });
        }
        if (request.path == ApiEndpoints.activityList) {
          activityRequests++;
          final keyword = (request.data as Map<String, dynamic>)['keyword'];
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'records': List.generate(
                24,
                (index) => {
                  'id': 50000 + index,
                  'name': '${keyword == '' ? '首页' : keyword}活动 $index',
                  'siteName': '活动地点',
                  'beginTime': '2026-09-26 19:00:00',
                  'enrollBeginTime': '2026-09-23 12:00:00',
                  'enrollEndTime': '2026-09-25 18:00:00',
                  'organizerList': [
                    {'name': '测试主办单位'},
                  ],
                  'totalNumber': 100,
                  'applicantsNumber': index,
                  'labelList': [
                    {'name': '志愿服务'},
                    {'name': '校园文化'},
                  ],
                },
              ),
              'current': 1,
              'pages': 1,
              'total': 24,
            },
          });
        }
        return jsonResponse({'code': 0, 'message': '成功', 'data': <Object?>[]});
      });
      await mount(tester);
      // Mount lands on the activity square, which requests its first page
      // immediately (the old "0 requests after mount" assumption belonged
      // to the pre-debed7f landing on /home).
      expect(activityRequests, 1);

      container.read(appRouterProvider).go('/activity');
      await pumpFrames(tester);
      expect(activityRequests, 1);
      await tester.enterText(find.byType(TextField).first, '志愿');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await pumpFrames(tester);
      expect(activityRequests, 2);
      expect(find.text('志愿活动 0'), findsWidgets);

      final activityList = find.descendant(
        of: find.byKey(const Key('activityList')),
        matching: find.byType(Scrollable),
      );
      await tester.drag(
        find.byKey(const Key('activityList')),
        const Offset(0, -700),
      );
      await tester.pump();
      final offsetBefore = tester
          .state<ScrollableState>(activityList.first)
          .position
          .pixels;
      expect(offsetBefore, greaterThan(0));

      container.read(appRouterProvider).go('/home');
      await pumpFrames(tester);
      container.read(appRouterProvider).go('/profile');
      await pumpFrames(tester);
      container.read(appRouterProvider).go('/activity');
      await pumpFrames(tester);

      expect(activityRequests, 2);
      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/activity',
      );
      expect(find.byType(ActivityPage), findsOneWidget);
      expect(find.byType(ActivityPlaceholder), findsNothing);
      // IndexedStack 保留滚动偏移：先核对偏移仍在，再回顶读首张卡片
      //（懒加载列表只建可见卡片，偏移处的首张卡片不在树里）。
      expect(
        tester.state<ScrollableState>(activityList.first).position.pixels,
        offsetBefore,
      );
      tester.state<ScrollableState>(activityList.first).position.jumpTo(0);
      await tester.pump();
      expect(find.text('志愿活动 0', skipOffstage: false), findsWidgets);

      // 已在上面回顶：直接下拉触发 AppPullRefresh。
      await tester.drag(
        find.byKey(const Key('activityList')),
        const Offset(0, 120),
      );
      await pumpFrames(tester);
      expect(activityRequests, 3);
      expect(tester.takeException(), isNull);
    },
  );

  for (final expired in [false, true]) {
    final sessionStatus = expired ? 'expired' : 'valid';
    testWidgets(
      'resumes with settings dialog and $sessionStatus session',
      (tester) async {
        await storage.saveToken(
          jwtToken: 'test-jwt',
          openId: 'x',
          littleOpenId: '',
        );
        await mount(tester);
        final router = container.read(appRouterProvider);
        router.go('/profile');
        await pumpFrames(tester);
        unawaited(router.push('/profile/settings'));
        await pumpFrames(tester);
        final logout = find.byKey(const Key('logoutSettingsItem'));
        await tester.scrollUntilVisible(logout, 200);
        await tester.tap(logout);
        await pumpFrames(tester);
        expect(find.text('确认退出'), findsOneWidget);

        final initialAdapter = apiClient.dio.httpClientAdapter;
        final userReply = Completer<void>();
        var profileRequests = 0;
        apiClient.dio.httpClientAdapter = StubAdapter((request) async {
          if (request.path == ApiEndpoints.userInfo) {
            profileRequests++;
            await userReply.future;
            if (expired) {
              return jsonResponse({'code': 4001, 'message': '需要登录'});
            }
          }
          return initialAdapter.fetch(request, null, null);
        });
        final currentUser = container.read(currentUserProvider.notifier);
        final refresh = currentUser.refresh(force: true);
        await pumpFrames(tester);
        expect(profileRequests, 1);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(hours: 2));
        userReply.complete();
        await pumpFrames(tester);
        await refresh;
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await pumpFrames(tester);

        expect(tester.takeException(), isNull);
        expect(find.byType(ErrorWidget, skipOffstage: false), findsNothing);
        if (expired) {
          expect(find.byType(LoginPage), findsOneWidget);
          expect(find.text('确认退出'), findsNothing);
          expect(await storage.getToken(), isNull);
        } else {
          expect(find.text('确认退出'), findsOneWidget);
          await tester.tap(find.text('取消'));
          await pumpFrames(tester);
          expect(find.byType(SettingsPage), findsOneWidget);
          expect(await storage.getToken(), 'test-jwt');
        }
      },
    );
  }

  for (final code in [4001, 4005]) {
    testWidgets(
      'business expiration $code returns the active session to login',
      (tester) async {
        await storage.saveToken(
          jwtToken: 'test-jwt',
          openId: 'x',
          littleOpenId: '',
        );
        await mount(tester);
        expect(find.byType(ActivityPage), findsOneWidget);
        apiClient.dio.httpClientAdapter = StubAdapter(
          (_) => jsonResponse({'code': code, 'message': '需要登录'}),
        );
        final expiredRequest = apiClient.dio.get('/session-check');
        await pumpFrames(tester);
        await expiredRequest;
        await pumpFrames(tester);
        expect(find.byType(LoginPage), findsOneWidget);
        expect(container.read(authProvider).asData?.value, isNull);
        expect(await storage.getToken(), isNull);
        expect((await storage.getSavedLoginIdentity())?.openId, 'x');
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('protected route redirects an anonymous user to login', (
    tester,
  ) async {
    await mount(tester);
    container.read(appRouterProvider).go('/profile');
    await pumpFrames(tester);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(
      container.read(appRouterProvider).routeInformationProvider.value.uri.path,
      '/login',
    );
  });

  testWidgets('business error is visible and allows retry', (tester) async {
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({'code': 1, 'message': '请检查账号标识'}),
    );
    await mount(tester);
    await tester.enterText(find.byKey(const Key('openIdField')), 'x');
    await tester.enterText(find.byKey(const Key('passwordField')), 'y');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('loginButton')));
    await tester.tap(find.byKey(const Key('loginButton')));
    await pumpFrames(tester);
    expect(find.text('请检查账号标识'), findsOneWidget);
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNotNull,
    );
    expect(await storage.getToken(), isNull);
  });

  testWidgets(
    'editing the remembered identity cannot authenticate a different returned account',
    (tester) async {
      await storage.saveToken(
        jwtToken: 'old-token',
        openId: 'old-open',
        littleOpenId: 'old-little',
      );
      await storage.clearToken();
      var loginRequests = 0;
      dio.httpClientAdapter = StubAdapter((request) {
        if (request.method == 'POST') {
          loginRequests++;
          expect(request.data, {'openId': 'edited-open', 'littleOpenId': ''});
          return jsonResponse({'code': 0, 'data': 'issued-token'});
        }
        expect(request.headers['Authorization'], 'Bearer issued-token');
        return jsonResponse({
          'code': 0,
          'data': {
            'id': 1,
            'userId': 1001,
            'openId': 'old-open',
            'name': '旧账号',
          },
        });
      });
      await mount(tester);
      await tester.enterText(
        find.byKey(const Key('openIdField')),
        'edited-open',
      );
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'edited-little',
      );
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('loginButton')));
      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.tap(find.byKey(const Key('loginButton')));
      await pumpFrames(tester);

      expect(loginRequests, 1);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.textContaining('账号信息异常'), findsOneWidget);
      expect(find.text('旧账号'), findsNothing);
      expect(await storage.getToken(), isNull);
      expect((await storage.getSavedLoginIdentity())?.openId, 'old-open');
      expect(tester.takeException(), isNull);
    },
  );

  for (final data in [
    null,
    '',
    {'id': 1, 'openId': 'x', 'classId': ''},
  ]) {
    testWidgets('invalid saved-account profile still permits logout: $data', (
      tester,
    ) async {
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'x',
        littleOpenId: 'y',
      );
      apiClient.dio.httpClientAdapter = StubAdapter(
        (request) => request.path == ApiEndpoints.userInfo
            ? jsonResponse({'code': 0, 'data': data})
            : jsonResponse({
                'code': 0,
                'data': {'records': [], 'pages': 0},
              }),
      );
      await mount(tester);
      container.read(appRouterProvider).go('/profile');
      await pumpFrames(tester);
      expect(find.byType(AppErrorState), findsOneWidget);
      for (var width = 320; width <= 1600; width += 40) {
        tester.view.physicalSize = Size(width.toDouble(), 720);
        await tester.pump();
        expect(
          tester.takeException(),
          isNull,
          reason: 'profile error at $width',
        );
      }
      await tester.scrollUntilVisible(find.byTooltip('设置'), 200);
      await tester.tap(find.byTooltip('设置'));
      await pumpFrames(tester);
      expect(find.byType(SettingsPage), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('logoutSettingsItem')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(SettingsPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await pumpFrames(tester);
      await tester.tap(find.byKey(const Key('logoutSettingsItem')));
      await pumpFrames(tester);
      await tester.tap(find.text('确认退出'));
      await pumpFrames(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(await storage.getSession(), isNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('profile displays refreshed documented user fields', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    await mount(tester);
    await tester.tap(find.text('我的').last);
    await pumpFrames(tester);
    expect(find.text('测试用户'), findsOneWidget);
    expect(find.text('测试学校'), findsAtLeastNWidgets(1));
    // 批 5：旧页的「暂无活动记录」卡片已改为总览卡（指标 +「查看全部」）；
    // 校园/账号资料行已移到「查看资料」弹窗（G4）。
    expect(find.text('我的活动'), findsOneWidget);
    expect(find.text('查看全部'), findsOneWidget);
    await tester.tap(find.text('查看资料'));
    await pumpFrames(tester);
    expect(find.text('校园资料'), findsOneWidget);
    expect(find.text('账号资料'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('student profile opens a score route above the navigation shell', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: '',
    );
    final defaultAdapter = apiClient.dio.httpClientAdapter as StubAdapter;
    apiClient.dio.httpClientAdapter = StubAdapter((request) {
      final data = switch (request.path) {
        ApiEndpoints.userInfo => {
          'id': 1,
          'userId': 1001,
          'name': '测试用户',
          'openId': 'x',
          'type': 1,
        },
        ApiEndpoints.scoresOverview => {
          'perfectionTotal': 0,
          'createTotal': 0,
          'courseTotal': 0,
          'perfectionVo': {'isFilling': 1},
          'createVo': {'isFilling': 1},
        },
        ApiEndpoints.questionnaireStatus => {'isFilling': 1},
        ApiEndpoints.scoresFitness => {'list': []},
        ApiEndpoints.scoresPerfectionSummary => {
          'id': 1,
          'total': 0,
          'list': [],
        },
        ApiEndpoints.scoresPerfectionDetail =>
          {'total': 0, 'records': []},
        _ => null,
      };
      return data == null
          ? defaultAdapter.reply(request)
          : jsonResponse({'code': 0, 'data': data});
    });
    await mount(tester);
    await tester.tap(find.text('我的').last);
    await pumpFrames(tester);
    expect(find.text('积分与体测'), findsOneWidget);
    await tester.ensureVisible(find.text('完满积分'));
    await tester.tap(find.text('完满积分'));
    await pumpFrames(tester);
    expect(find.text('累计积分'), findsOneWidget);
    expect(find.text('暂无积分记录'), findsOneWidget);
    expect(find.text('积分与体测'), findsNothing);
    await tester.tap(find.byTooltip('返回我的'));
    await pumpFrames(tester);
    expect(find.text('积分与体测'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile opens nearby sign-in and returns without locating', (
    tester,
  ) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    await mount(tester);
    await tester.tap(find.text('我的').last);
    await pumpFrames(tester);
    await tester.scrollUntilVisible(find.text('定位签到'), 200);
    await tester.tap(find.text('定位签到'));
    await pumpFrames(tester);
    expect(find.text('查找附近活动'), findsOneWidget);
    expect(find.text('使用当前位置发现可签到的活动。'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await pumpFrames(tester);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('settings opens about and license pages', (tester) async {
    await storage.saveToken(
      jwtToken: 'test-jwt',
      openId: 'x',
      littleOpenId: 'y',
    );
    await mount(tester);
    await tester.tap(find.text('我的').last);
    await pumpFrames(tester);
    expect(find.text('发现活动'), findsNothing);
    expect(find.text('关于'), findsNothing);
    // 批 5：我的页总览卡标题就是「我的活动」，不再断言它不存在。
    await tester.scrollUntilVisible(find.byTooltip('设置'), 200);
    await tester.tap(find.byTooltip('设置'));
    await pumpFrames(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('wechatVersionSettingsItem')),
      200,
    );
    expect(find.text('设备信息模拟'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wechatVersionSettingsItem')));
    await pumpFrames(tester);
    expect(find.byKey(const Key('wechatVersionField')), findsOneWidget);
    await tester.tap(find.text('取消'));
    await pumpFrames(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('aboutSettingsItem')),
      200,
    );
    await tester.tap(find.byKey(const Key('aboutSettingsItem')));
    await pumpFrames(tester);
    expect(find.byType(AboutPage), findsOneWidget);
    expect(find.text('版本 v1.26.11.1+126111'), findsOneWidget);
    await tester.tap(find.byKey(const Key('openSourceLicensesItem')));
    await pumpFrames(tester);
    expect(find.byType(OpenSourceLicensesPage), findsOneWidget);
    expect(find.text('许可信息加载失败'), findsNothing);
  });

  testWidgets('login reflows across mobile and Windows widths', (tester) async {
    await mount(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final openId = find.byKey(const Key('openIdField'));
    final password = find.byKey(const Key('passwordField'));
    final field = find
        .ancestor(of: openId, matching: find.byType(Container))
        .first;
    final help = find.text('如何获取?');
    final helpButton = find.widgetWithText(TextButton, '如何获取?');
    expect(
      tester.widget<TextButton>(helpButton).style?.splashFactory,
      same(NoSplash.splashFactory),
    );
    final eye = find.byWidgetPredicate(
      (widget) => widget is ProtoIcon && widget.name == 'eye',
    );
    final helpRow = find
        .ancestor(
          of: helpButton,
          matching: find.byType(Row),
        )
        .first;
    final divider = find.descendant(
      of: helpRow,
      matching: find.byWidgetPredicate(
        (widget) => widget is Container && widget.constraints?.maxWidth == 1,
      ),
    );
    const sizes = [
      Size(320, 640),
      Size(390, 844),
      Size(900, 700),
      Size(1280, 720),
      Size(1920, 1080),
    ];
    for (final size in sizes) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(
        tester.getRect(field).right - tester.getRect(help).right,
        closeTo(13, 1),
        reason: 'The guide link follows the field’s right inset at $size',
      );
      expect(
        tester.getRect(eye).right,
        closeTo(tester.getRect(help).right, 0.1),
        reason: 'The eye and the guide link share a right edge at $size',
      );
      expect(
        tester.getRect(help).left - tester.getRect(divider).right,
        closeTo(5, 0.1),
        reason: 'The divider is 5 dp from the guide link at $size',
      );
      expect(
        tester.getRect(divider).left - tester.getRect(openId).right,
        closeTo(7, 0.1),
        reason: 'The editable area is 7 dp from the divider at $size',
      );
      expect(
        tester.getRect(eye).left - tester.getRect(password).right,
        closeTo(0, 0.1),
        reason: 'The eye starts at the password input edge at $size',
      );
      expect(tester.takeException(), isNull);
    }
    // 批 2 登录重建删除了旧版品牌 hero（「指尖派Pro，校园活动…」语义标签），
    // 该断言随之删除；五档 reflow 与字段/按钮检查保留。
    await tester.enterText(find.byKey(const Key('openIdField')), 'open');
    await tester.pump();
    // 只填账号、密码为空时按钮仍禁用（三条件把关；隐私已预先同意）。
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const Key('passwordField')), 'little');
    await tester.pump();
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNotNull,
    );
  });

  testWidgets('focused login fields scroll above the keyboard inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FingertipPiePro(),
      ),
    );
    await pumpFrames(tester);
    await tester.tap(find.byKey(const Key('passwordField')));
    tester.view.viewInsets = const FakeViewPadding(bottom: 400);
    await tester.pump(const Duration(milliseconds: 300));
    final fieldBottom = tester.getBottomRight(
      find.byKey(const Key('passwordField')),
    );
    expect(fieldBottom.dy, lessThan(444));
  });

  testWidgets(
    'login succeeds and profile dialog displays masked openId when getUserInfo omits openId',
    (tester) async {
      const openId = 'test-openid-1234';
      final encodedPayload = base64Url
          .encode(
            utf8.encode(
              jsonEncode({
                'auth': {'openId': openId, 'userId': 1001},
              }),
            ),
          )
          .replaceAll('=', '');
      final issuedJwt = 'eyJhbGciOiJub25lIn0.$encodedPayload.signature';
      var getUserInfoRequests = 0;

      apiClient.dio.httpClientAdapter = StubAdapter((request) {
        switch (request.path) {
          case ApiEndpoints.login:
            return jsonResponse({'code': 0, 'data': issuedJwt});
          case ApiEndpoints.userInfo:
            getUserInfoRequests++;
            expect(request.headers['Authorization'], 'Bearer $issuedJwt');
            return jsonResponse({
              'code': 0,
              'message': '成功',
              'data': {
                'id': 1,
                'userId': 1001,
                'schoolId': 6,
                'name': '测试用户',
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
              'data': {'records': <Object?>[], 'pages': 0, 'total': 0},
            });
          default:
            return jsonResponse({'code': 0, 'data': <Object?>[]});
        }
      });
      container.dispose();
      container = createContainer(AuthRepository(apiClient.dio, storage));

      await mount(tester);
      await tester.enterText(find.byKey(const Key('openIdField')), openId);
      await tester.enterText(find.byKey(const Key('passwordField')), 'pass123');
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('loginButton')));
      await tester.tap(find.byKey(const Key('loginButton')));
      await pumpFrames(tester);

      expect(container.read(appRouterProvider).state.uri.path, '/activity');
      expect(getUserInfoRequests, 1);
      expect(find.byType(ActivityPage), findsOneWidget);

      await tester.tap(find.text('我的').last);
      await pumpFrames(tester);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('测试用户'), findsOneWidget);
      expect(getUserInfoRequests, 1);

      await tester.tap(find.text('查看资料'));
      await pumpFrames(tester);
      expect(find.text('账号资料'), findsOneWidget);
      expect(find.text('测试用户'), findsAtLeastNWidgets(1));
      expect(find.text('test••••1234'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
