import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_sign_status_section.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';

import 'support/stub_adapter.dart';

class _Location extends AndroidLocationService {
  _Location(super.ref);
  @override
  bool get supported => true;
  @override
  Future<AndroidLocationStatus> status() async =>
      const AndroidLocationStatus(fine: true, coarse: true, enabled: true);
  @override
  Future<void> cancel() async {}
}

class _Source implements SignInLocationSource {
  _Source(this.future);
  final Future<SignInLocation> future;
  int calls = 0;
  @override
  Future<SignInLocation> current() {
    calls++;
    return future;
  }
}

void main() {
  const session = AuthSession(
    openId: 'open',
    littleOpenId: '',
    jwtToken: 'token',
  );
  late DioClient client;
  late _Source source;
  late List<String> paths;
  late List<String> missing;
  late bool accepted;
  late bool authorized;
  late int checkOutType;
  SignOutEvaluationRouteContext? received;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    client = DioClient(storage);
    client.dio.interceptors.clear();
    source = _Source(Future.value(SignInLocation.gcj02(29, 106)));
    paths = [];
    missing = [];
    accepted = true;
    authorized = false;
    checkOutType = 0;
    received = null;
    client.dio.httpClientAdapter = StubAdapter((request) {
      paths.add(request.path);
      if (request.path == ApiEndpoints.signButtonsByActivity) {
        return jsonResponse({
          'code': 0,
          'data': {
            'id': 20,
            'buttonType': 2,
            'buttonStatus': 2,
            'handleStatus': 0,
            'buttonAuthorization': authorized,
          },
        });
      }
      if (request.path == ApiEndpoints.signNotInButtons) {
        return jsonResponse({
          'code': 0,
          'data': {
            'judgeSignOut': 2,
            'checkOutType': checkOutType,
            'buttonList': missing,
            'expectedReduceScore': -4,
          },
        });
      }
      expect(request.path, ApiEndpoints.signOutBefore);
      return jsonResponse({
        'code': 0,
        'data': accepted,
        'message': accepted ? '' : '位置不符',
      });
    });
  });
  tearDown(() => client.close());

  Future<void> mount(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/activity/1',
      routes: [
        GoRoute(
          path: '/profile/scan-sign',
          builder: (_, state) => Scaffold(body: Text('扫码活动 ${state.extra}')),
        ),
        GoRoute(
          path: '/activity/:id',
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(
              child: ActivitySignStatusSection(activityId: '1'),
            ),
          ),
          routes: [
            GoRoute(
              path: 'evaluation-preview',
              builder: (_, state) {
                received = state.extra as SignOutEvaluationRouteContext;
                return const Scaffold(body: Text('评价预览'));
              },
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild((_, _) async => session),
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async => const PrivacyChoices(policy: true, location: true),
          ),
          androidLocationServiceProvider.overrideWith((ref) => _Location(ref)),
          signInLocationSourceProvider.overrideWithValue(source),
          activitySignButtonProvider('1').overrideWith(
            (ref) async => ActivitySignButton(
              id: 20,
              name: '签退',
              buttonType: 2,
              buttonStatus: 2,
              handleStatus: 0,
              authorizedBranch: authorized,
            ),
          ),
          activitySignOutCheckProvider('1').overrideWith(
            (ref) async => ActivitySignOutCheck(
              judgeSignOut: 2,
              checkOutType: checkOutType,
              missingNames: const [],
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ActivitySignStatusSection)),
    );
    await container.read(privacyChoicesProvider.future);
    await container.read(authProvider.future);
    await tester.tap(find.text('查看签退情况'));
    await tester.pumpAndSettle();
    if (authorized) {
      expect(find.text('定位检查'), findsNothing);
      await tester.tap(find.text('评价并签退（已授权）'));
    } else if (checkOutType != 0) {
      await tester.tap(find.text('扫描签退二维码'));
    } else {
      expect(find.text('可先检查位置；此步骤不会完成签退。'), findsOneWidget);
      await tester.tap(find.text('定位检查'));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('QR sign-out starts the scanner for the current activity', (
    tester,
  ) async {
    checkOutType = 2;
    await mount(tester);
    expect(find.text('扫码活动 1'), findsOneWidget);
    expect(source.calls, 0);
  });

  testWidgets(
    'authorized branch checks live state and opens evaluation without location',
    (tester) async {
      authorized = true;
      await mount(tester);
      expect(find.text('评价预览'), findsOneWidget);
      expect(received!.query.toQueryParameters(), {
        'activityId': 1,
        'signId': 20,
      });
      expect(received!.query.initialType, 2);
      expect(source.calls, 0);
      expect(paths, [
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
      ]);
    },
  );

  testWidgets(
    'location check leads to preview with the freshly checked batch',
    (tester) async {
      await mount(tester);
      expect(find.text('评价预览'), findsOneWidget);
      expect(received!.query.toQueryParameters(), {
        'activityId': 1,
        'signId': 20,
      });
      expect(received!.query.initialType, 1);
      expect(identical(received!.session, session), isTrue);
      expect(paths, [
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
        ApiEndpoints.signOutBefore,
      ]);
    },
  );

  testWidgets(
    'missing signs require confirmation; cancel never locates or submits',
    (tester) async {
      missing = List.generate(12, (i) => '第${i + 1}次签到');
      await mount(tester);
      expect(find.text('确认漏签情况'), findsOneWidget);
      expect(find.textContaining('扣除 4 积分'), findsOneWidget);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (var width = 1280.0; width >= 320; width -= 80) {
        tester.view.physicalSize = Size(width, 700);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(source.calls, 0);
      expect(paths, [
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
      ]);
      expect(received, isNull);
    },
  );

  testWidgets('confirmed missing signs proceed to pre-check', (tester) async {
    missing = ['第一场'];
    await mount(tester);
    await tester.tap(find.text('继续检查'));
    await tester.pumpAndSettle();
    expect(find.text('评价预览'), findsOneWidget);
    expect(source.calls, 1);
      expect(
        paths.where((path) => path == ApiEndpoints.signOutBefore).length,
        1,
      );
  });

  testWidgets('changes during location require a new confirmation', (
    tester,
  ) async {
    missing = ['第一场'];
    final point = Completer<SignInLocation>();
    source = _Source(point.future);
    await mount(tester);
    await tester.tap(find.text('继续检查'));
    await tester.pumpAndSettle();
    expect(source.calls, 1);
    missing = ['第一场', '第二场'];
    point.complete(SignInLocation.gcj02(29, 106));
    await tester.pumpAndSettle();
    expect(find.text('确认漏签情况'), findsOneWidget);
    expect(find.textContaining('第二场'), findsOneWidget);
    expect(paths, isNot(contains(ApiEndpoints.signOutBefore)));
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(received, isNull);
  });

  testWidgets('account invalidation closes the confirmation without locating', (
    tester,
  ) async {
    missing = ['第一场'];
    await mount(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ActivitySignStatusSection)),
    );
    container.read(authProvider.notifier).invalidateSession('token');
    await tester.pumpAndSettle();
    expect(find.text('确认漏签情况'), findsNothing);
    expect(source.calls, 0);
    expect(paths, [
      ApiEndpoints.signButtonsByActivity,
      ApiEndpoints.signNotInButtons,
    ]);
    expect(received, isNull);
  });

  testWidgets(
    'location rejection stays on the page and displays the server message',
    (tester) async {
      accepted = false;
      await mount(tester);
      expect(find.text('位置不符'), findsOneWidget);
      expect(received, isNull);
    },
  );

  testWidgets(
    'backgrounding during location prevents the pre-check even after resume',
    (tester) async {
      final point = Completer<SignInLocation>();
      source = _Source(point.future);
      await mount(tester);
      expect(source.calls, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      point.complete(SignInLocation.gcj02(29, 106));
      await tester.pumpAndSettle();
      expect(paths, [
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
      ]);
      expect(received, isNull);
    },
  );
}
