import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_scan_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/qr_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/qr_sign_out_runner.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_qr.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

class _NoSignIn extends QrSignInRunner {
  _NoSignIn(super.ref);
  @override
  Future<SignInResult> begin({
    required String scan,
    required ActivityQrEntry entry,
    required int timeDistanceMs,
    required bool Function() isActive,
    String? expectedActivityId,
    Future<bool> Function()? requestLocationPermission,
  }) async =>
      const SignInResult(SignInResultKind.blocked, message: '测试环境不提交签到');
}

class _NoSignOut extends QrSignOutRunner {
  _NoSignOut(super.ref);
  @override
  Future<QrSignOutResult> begin({
    required String scan,
    required ActivityQrEntry entry,
    required int timeDistanceMs,
    required bool Function() isActive,
    String? expectedActivityId,
    QrMissingConfirmation? confirmed,
    Future<bool> Function()? requestLocationPermission,
  }) async =>
      const QrSignOutResult(QrSignOutKind.blocked, message: '测试环境不提交签退');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android camera opens only on demand and stops on background', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'test',
              littleOpenId: '',
              jwtToken: 'test',
            ),
          ),
          qrSignInRunnerProvider.overrideWith((ref) => _NoSignIn(ref)),
          qrSignOutRunnerProvider.overrideWith((ref) => _NoSignOut(ref)),
        ],
        child: const MaterialApp(home: SignScanPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MobileScanner), findsNothing);
    await tester.tap(find.text('打开相机扫码'));
    await tester.pump();
    expect(find.byType(MobileScanner), findsOneWidget);
    final scanner = tester.widget<MobileScanner>(find.byType(MobileScanner));
    var running = false;
    for (var attempt = 0; attempt < 30; attempt++) {
      await tester.pump(const Duration(milliseconds: 300));
      if (scanner.controller?.value.isRunning == true) {
        running = true;
        break;
      }
      if (scanner.controller?.value.error != null) break;
    }
    expect(running, isTrue, reason: '${scanner.controller?.value.error}');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MobileScanner), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('打开相机扫码'), findsOneWidget);
  });
}
