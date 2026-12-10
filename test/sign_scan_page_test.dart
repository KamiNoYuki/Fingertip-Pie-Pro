import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_qr.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_scan_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/qr_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/qr_sign_out_runner.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

class _Runner extends QrSignInRunner {
  _Runner(super.ref);
  int calls = 0;
  ActivityQrEntry? entry;
  @override
  Future<SignInResult> begin({
    required String scan,
    required ActivityQrEntry entry,
    required int timeDistanceMs,
    required bool Function() isActive,
    String? expectedActivityId,
    Future<bool> Function()? requestLocationPermission,
  }) async {
    calls++;
    this.entry = entry;
    return const SignInResult(SignInResultKind.succeeded);
  }
}

class _SignOutRunner extends QrSignOutRunner {
  _SignOutRunner(super.ref);
  int calls = 0;
  @override
  Future<QrSignOutResult> begin({
    required String scan,
    required ActivityQrEntry entry,
    required int timeDistanceMs,
    required bool Function() isActive,
    String? expectedActivityId,
    QrMissingConfirmation? confirmed,
    Future<bool> Function()? requestLocationPermission,
  }) async {
    calls++;
    return const QrSignOutResult(
      QrSignOutKind.blocked,
      activityId: 1,
      message: '签退检查未通过',
    );
  }
}

void main() {
  late DioClient client;
  late _Runner runner;
  late _SignOutRunner outRunner;
  late String scan;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    client = DioClient(const TokenStorage(FlutterSecureStorage()));
    scan = ActivityQrCipher().encrypt(
      jsonEncode({
        'type': 1,
        'activityId': 1,
        'signId': 2,
        'buttonType': 1,
        'currentTime': DateTime.now().millisecondsSinceEpoch,
        'refreshTime': 60,
      }),
    );
  });
  tearDown(() => client.close());
  Future<void> mount(WidgetTester tester, {String? activityId}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          qrSignInRunnerProvider.overrideWith((ref) => runner = _Runner(ref)),
          qrSignOutRunnerProvider.overrideWith(
            (ref) => outRunner = _SignOutRunner(ref),
          ),
        ],
        child: MaterialApp(
          home: SignScanPage(
            activityId: activityId,
            scannerBuilder: (onScan) => TextButton(
              onPressed: () {
                onScan(scan);
                onScan(scan);
              },
              child: const Text('模拟扫码'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'camera starts only on demand; duplicate detections submit once',
    (tester) async {
      await mount(tester);
      expect(find.text('模拟扫码'), findsNothing);
      await tester.tap(find.text('打开相机扫码'));
      // 扫描线动画在相机打开后永不停，pumpAndSettle 永远超时，
      // 此处用有界 pump（同登录雾光的处理）。
      await tester.pump();
      await tester.tap(find.text('模拟扫码'));
      await tester.pumpAndSettle();
      expect(find.text('签到成功。'), findsOneWidget);
      expect(runner.calls, 1);
      expect(runner.entry, ActivityQrEntry.scanner);
      expect(find.text('模拟扫码'), findsNothing);
    },
  );
  testWidgets('invalid code does not start sign-in', (tester) async {
    scan = 'invalid';
    await mount(tester);
    await tester.tap(find.text('打开相机扫码'));
    // 扫描线动画在相机打开后永不停，pumpAndSettle 永远超时，
    // 此处用有界 pump（同登录雾光的处理）。
    await tester.pump();
    await tester.tap(find.text('模拟扫码'));
    await tester.pumpAndSettle();
    expect(find.text('无法解析签到二维码。'), findsOneWidget);
  });
  testWidgets('a sign-out code is identified without sending a sign-in', (
    tester,
  ) async {
    scan = ActivityQrCipher().encrypt(
      jsonEncode({
        'type': 1,
        'activityId': 1,
        'signId': 2,
        'buttonType': 2,
        'currentTime': DateTime.now().millisecondsSinceEpoch,
        'refreshTime': 60,
      }),
    );
    await mount(tester);
    await tester.tap(find.text('打开相机扫码'));
    // 扫描线动画在相机打开后永不停，pumpAndSettle 永远超时，
    // 此处用有界 pump（同登录雾光的处理）。
    await tester.pump();
    await tester.tap(find.text('模拟扫码'));
    await tester.pumpAndSettle();
    expect(find.text('签退检查未通过'), findsOneWidget);
    expect(outRunner.calls, 1);
    expect(find.text('查看活动详情'), findsOneWidget);
  });
  testWidgets('background closes camera and requires another explicit start', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.text('打开相机扫码'));
    // 扫描线动画在相机打开后永不停，pumpAndSettle 永远超时，
    // 此处用有界 pump（同登录雾光的处理）。
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('模拟扫码'), findsNothing);
    expect(find.text('打开相机扫码'), findsOneWidget);
  });

  testWidgets(
    'covering the page closes the camera and returning does not restart it',
    (tester) async {
      await mount(tester);
      await tester.tap(find.text('打开相机扫码'));
      // 扫描线动画在相机打开后永不停，pumpAndSettle 永远超时，
      // 此处用有界 pump（同登录雾光的处理）。
      await tester.pump();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('其他页面')),
        ),
      );
      await tester.pumpAndSettle();
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('模拟扫码'), findsNothing);
      expect(find.text('打开相机扫码'), findsOneWidget);
    },
  );
}
