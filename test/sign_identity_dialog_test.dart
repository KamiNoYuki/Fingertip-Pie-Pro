import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_authorization_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/sign_identity_dialog.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';

class _Authorization extends SignAuthorizationRunner {
  _Authorization(super.ref);
  int calls = 0;
  bool authorized = false;
  @override
  Future<SignAuthorizationQueryResult> query({
    required int signId,
    required bool Function() isActive,
    CancelToken? cancelToken,
  }) async {
    calls++;
    return SignAuthorizationQueryResult(
      SignAuthorizationQueryKind.observed,
      observation: SignAuthorizationObservation(authorizedBranch: authorized),
    );
  }
}

void main() {
  const session = AuthSession(
    openId: 'open',
    littleOpenId: '',
    jwtToken: 'token',
  );
  late DioClient client;
  late _Authorization runner;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    client = DioClient(const TokenStorage(FlutterSecureStorage()));
  });
  tearDown(() => client.close());

  Future<void> mount(WidgetTester tester, {UserModel? user}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild((_, _) async => session),
          currentUserProvider.overrideWithBuild(
            (_, _) async =>
                user ??
                const UserModel(openId: 'open', userId: 123, name: '测试用户'),
          ),
          signAuthorizationRunnerProvider.overrideWith(
            (ref) => runner = _Authorization(ref),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<SignAuthorizationObservation>(
                  context: context,
                  builder: (_) => const SignIdentityDialog(
                    session: session,
                    signId: 20,
                    message: '位置不符',
                  ),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'identity code contains current user and periodically checks authorization',
    (tester) async {
      await mount(tester);
      expect(find.text('位置不符'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (var width = 1280.0; width >= 320; width -= 80) {
        tester.view.physicalSize = Size(width, 700);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
      await tester.pump(const Duration(seconds: 3));
      expect(runner.calls, 1);
      await tester.tap(find.text('关闭'));
      await tester.pump();
      final calls = runner.calls;
      await tester.pump(const Duration(seconds: 6));
      expect(runner.calls, calls);
    },
  );

  testWidgets('different identity never produces a code', (tester) async {
    await mount(
      tester,
      user: const UserModel(openId: 'other', userId: 123, name: '其他用户'),
    );
    expect(find.byType(QrImageView), findsNothing);
    expect(find.textContaining('无法确认当前用户身份'), findsOneWidget);
  });
  testWidgets('successful authorization closes the code and stops checking', (
    tester,
  ) async {
    await mount(tester);
    await tester.pump(const Duration(seconds: 3));
    runner.authorized = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);
    final calls = runner.calls;
    await tester.pump(const Duration(seconds: 6));
    expect(runner.calls, calls);
  });

  testWidgets('account invalidation closes identity code and stops queries', (
    tester,
  ) async {
    await mount(tester);
    await tester.pump(const Duration(seconds: 3));
    final calls = runner.calls;
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SignIdentityDialog)),
    );
    container.read(authProvider.notifier).invalidateSession('token');
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    expect(runner.calls, calls);
  });

  testWidgets('background closes the code and stops authorization checks', (
    tester,
  ) async {
    await mount(tester);
    await tester.pump(const Duration(seconds: 3));
    final calls = runner.calls;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    expect(runner.calls, calls);
  });
}
