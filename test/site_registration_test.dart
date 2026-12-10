import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/activity/domain/site_registration_qr.dart';
import 'package:fingertip_pie/features/activity/domain/site_registration_result.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/site_registration_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_scan_page.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const session = AuthSession(
    openId: 'open',
    littleOpenId: '',
    jwtToken: 'token',
  );
  late DioClient client;
  late ProviderContainer container;
  late SiteRegistrationQr qr;
  var open = true;
  var plate = 2;
  var uncertain = false;
  late List<String> calls;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    client = DioClient(const TokenStorage(FlutterSecureStorage()));
    client.dio.interceptors.clear();
    qr = SiteRegistrationQr.decode(
      ActivityQrCipher().encrypt(
        jsonEncode({'type': 2, 'activityId': '10', 'ticket': 'x'}),
      ),
    );
    open = true;
    plate = 2;
    uncertain = false;
    calls = [];
    client.dio.httpClientAdapter = StubAdapter((r) {
      calls.add(r.path);
      if (r.path == ApiEndpoints.beforeSiteRegistration) {
        expect(r.queryParameters['ticket'], 'x');
        return jsonResponse({
          'code': 0,
          'data': {
            'isSiteRegistration': '1',
            'siteOnRegistrationStatus': open ? 1 : 0,
          },
        });
      }
      if (r.path == ApiEndpoints.enrollType) {
        return jsonResponse({
          'code': 0,
          'data': {
            'plate': plate,
            'examined': 0,
            'ruleVoList': [
              {'role': 2, 'type': 1},
            ],
          },
        });
      }
      if (r.path == ApiEndpoints.verifyEnroll) {
        expect(r.data, {
          'activityId': '10',
          'role': 2,
          'enrollWay': 1,
          'userId': 123,
          'plate': 2,
        });
        return jsonResponse({
          'code': 0,
          'data': {'expectedScore': 2, 'expectedReduceScore': -3},
        });
      }
      expect(r.path, ApiEndpoints.siteRegistration);
      expect(r.data, {'activityId': '10', 'role': 2, 'enrollWay': 1});
      return jsonResponse(
        uncertain ? {'code': 123, 'message': '结果待确认'} : {'code': 0},
      );
    });
    container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild((_, _) async => session),
        currentUserProvider.overrideWithBuild(
          (_, _) async => const UserModel(openId: 'open', userId: 123),
        ),
      ],
    );
    await container.read(authProvider.future);
  });
  tearDown(() {
    container.dispose();
    client.close();
  });
  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: SiteRegistrationPage(
            context: SiteRegistrationContext(qr, session),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('site QR validates type and activity', () {
    expect(qr.activityId, 10);
    expect(
      () => SiteRegistrationQr.decode(
        ActivityQrCipher().encrypt('{"type":1,"activityId":10}'),
      ),
      throwsFormatException,
    );
    expect(
      () => SiteRegistrationQr.decode(ActivityQrCipher().encrypt('{"type":2}')),
      throwsFormatException,
    );
  });
  test(
    'site writes reject a mismatched stored token before dispatch',
    () async {
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'other',
        openId: 'open',
        littleOpenId: '',
      );
      final guardedClient = DioClient(storage);
      var sent = 0;
      guardedClient.dio.httpClientAdapter = StubAdapter((r) {
        sent++;
        expect(r.headers['Authorization'], 'Bearer token');
        return jsonResponse({'code': 0});
      });
      addTearDown(guardedClient.close);
      final repo = ActivityRepository(guardedClient.dio);
      Future<SiteRegistrationResult> submit() => repo.submitSiteRegistration(
        activityId: 10,
        role: 2,
        enrollWay: 1,
        tokenGuard: (token) => token == 'token',
      );
      expect((await submit()).kind, SiteRegistrationResultKind.blocked);
      expect(sent, 0);
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      expect((await submit()).kind, SiteRegistrationResultKind.succeeded);
      expect(sent, 1);
    },
  );
  testWidgets(
    'confirmation cancellation never submits; confirmation sends once',
    (tester) async {
      await mount(tester);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('预计扣分：3'),
        findsOneWidget,
        reason:
            'calls=$calls; texts=${tester.widgetList<Text>(find.byType(Text)).map((e) => e.data).toList()}',
      );
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(calls, isNot(contains(ApiEndpoints.siteRegistration)));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认报名'));
      await tester.pumpAndSettle();
      expect(find.text('现场报名提交成功。'), findsOneWidget);
      expect(calls.where((c) => c == ApiEndpoints.siteRegistration).length, 1);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
    },
  );
  testWidgets('closed pre-check prevents loading rules and submission', (
    tester,
  ) async {
    open = false;
    await mount(tester);
    expect(find.text('现场报名已关闭，请联系组织者。'), findsOneWidget);
    expect(calls, [ApiEndpoints.beforeSiteRegistration]);
  });
  testWidgets('ambiguous response stays guarded and cannot be resubmitted', (
    tester,
  ) async {
    plate = 3;
    uncertain = true;
    await mount(tester);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(
      find.text('结果待确认'),
      findsOneWidget,
      reason:
          'calls=$calls; texts=${tester.widgetList<Text>(find.byType(Text)).map((e) => e.data).toList()}',
    );
    expect(calls.where((c) => c == ApiEndpoints.siteRegistration).length, 1);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });
  testWidgets('changing rules during confirmation prevents submission', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    plate = 3;
    await tester.tap(find.text('确认报名'));
    await tester.pumpAndSettle();
    expect(find.text('报名规则已变化，请刷新后重试。'), findsOneWidget);
    expect(calls, isNot(contains(ApiEndpoints.siteRegistration)));
  });
  testWidgets('logout closes the confirmation without submitting', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    container.read(authProvider.notifier).invalidateSession('token');
    await tester.pumpAndSettle();
    expect(find.text('确认现场报名'), findsNothing);
    expect(calls, isNot(contains(ApiEndpoints.siteRegistration)));
  });
  testWidgets('site page and confirmation reflow with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: SiteRegistrationPage(
            context: SiteRegistrationContext(qr, session),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    for (var width = 1280.0; width >= 320; width -= 80) {
      tester.view.physicalSize = Size(width, 700);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
  });
  testWidgets('scanning a site QR opens the guarded registration page', (
    tester,
  ) async {
    final raw = ActivityQrCipher().encrypt(
      jsonEncode({'type': 2, 'activityId': '10', 'ticket': 'x'}),
    );
    final router = GoRouter(
      initialLocation: '/profile/scan-sign',
      routes: [
        GoRoute(
          path: '/profile/scan-sign',
          builder: (_, _) => SignScanPage(
            scannerBuilder: (onScan) => TextButton(
              onPressed: () => onScan(raw),
              child: const Text('模拟扫码'),
            ),
          ),
        ),
        GoRoute(
          path: '/profile/site-registration',
          builder: (_, state) => SiteRegistrationPage(
            context: state.extra! as SiteRegistrationContext,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('打开相机扫码'));
    // 扫描线动画在相机打开后永不停（2.8s repeat reverse），此处用有界 pump；
    // 扫到码后 _scan 会停掉控制器，后面的 pumpAndSettle 能正常收敛。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('模拟扫码'));
    await tester.pumpAndSettle();
    expect(find.text('活动编号：10'), findsOneWidget);
    expect(
      calls.where((c) => c == ApiEndpoints.beforeSiteRegistration).length,
      2,
    );
    expect(calls, isNot(contains(ApiEndpoints.siteRegistration)));
  });
}
