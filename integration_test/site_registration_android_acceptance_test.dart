import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/activity/domain/site_registration_qr.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_scan_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/site_registration_page.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';

import '../test/support/stub_adapter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('site QR, confirmation and simulated submission on Android', (
    tester,
  ) async {
    const session = AuthSession(
      openId: 'test',
      littleOpenId: '',
      jwtToken: 'token',
    );
    final client = DioClient(const TokenStorage(FlutterSecureStorage()));
    client.dio.interceptors.clear();
    var posts = 0;
    client.dio.httpClientAdapter = StubAdapter((r) {
      if (r.path == ApiEndpoints.beforeSiteRegistration) {
        return jsonResponse({
          'code': 0,
          'data': {'isSiteRegistration': 1, 'siteOnRegistrationStatus': 1},
        });
      }
      if (r.path == ApiEndpoints.enrollType) {
        return jsonResponse({
          'code': 0,
          'data': {
            'plate': 2,
            'examined': 0,
            'ruleVoList': [
              {'role': 2, 'type': 1},
            ],
          },
        });
      }
      if (r.path == ApiEndpoints.verifyEnroll) {
        return jsonResponse({
          'code': 0,
          'data': {'expectedScore': 2, 'expectedReduceScore': -3},
        });
      }
      expect(r.path, ApiEndpoints.siteRegistration);
      expect(r.data, {'activityId': '10', 'role': 2, 'enrollWay': 1});
      posts++;
      return jsonResponse({'code': 0});
    });
    addTearDown(client.close);
    final container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild((_, _) async => session),
        currentUserProvider.overrideWithBuild(
          (_, _) async => const UserModel(openId: 'test', userId: 10),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.future);
    final raw = ActivityQrCipher().encrypt(
      jsonEncode({'type': 2, 'activityId': '10'}),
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
    await tester.pumpAndSettle();
    await tester.tap(find.text('模拟扫码'));
    await tester.pumpAndSettle();
    expect(find.text('活动编号：10'), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('预计扣分：3'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(posts, 0);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认报名'));
    await tester.pumpAndSettle();
    expect(find.text('现场报名提交成功。'), findsOneWidget);
    expect(posts, 1);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'closed registration can retry; uncertain result prevents resubmission',
    (tester) async {
      const session = AuthSession(
        openId: 'test',
        littleOpenId: '',
        jwtToken: 'token',
      );
      final client = DioClient(const TokenStorage(FlutterSecureStorage()));
      client.dio.interceptors.clear();
      var open = false;
      var posts = 0;
      client.dio.httpClientAdapter = StubAdapter((r) {
        if (r.path == ApiEndpoints.beforeSiteRegistration) {
          return jsonResponse({
            'code': 0,
            'data': {
              'isSiteRegistration': 1,
              'siteOnRegistrationStatus': open ? 1 : 0,
            },
          });
        }
        if (r.path == ApiEndpoints.enrollType) {
          return jsonResponse({
            'code': 0,
            'data': {
              'plate': 3,
              'ruleVoList': [
                {'role': 2, 'type': 1},
              ],
            },
          });
        }
        expect(r.path, ApiEndpoints.siteRegistration);
        posts++;
        return jsonResponse({'code': 123, 'message': '结果待确认'});
      });
      addTearDown(client.close);
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild((_, _) async => session),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      final qr = SiteRegistrationQr.decode(
        ActivityQrCipher().encrypt(jsonEncode({'type': 2, 'activityId': 10})),
      );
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
      expect(find.text('现场报名已关闭，请联系组织者。'), findsOneWidget);
      expect(posts, 0);
      open = true;
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('结果待确认'), findsOneWidget);
      expect(posts, 1);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
