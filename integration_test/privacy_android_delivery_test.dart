import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/data/models/saved_login_identity.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/features/privacy/presentation/privacy_pages.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StoredSession extends AuthRepository {
  _StoredSession() : super(Dio(), const TokenStorage(FlutterSecureStorage()));

  int reads = 0;

  @override
  Future<AuthSession?> restoreSession() async {
    reads++;
    return const AuthSession(
      openId: 'native-test',
      littleOpenId: '',
      jwtToken: 'mock',
    );
  }

  @override
  Future<SavedLoginIdentity?> restoreSavedLoginIdentity() async => null;
}

ProviderContainer _start(_StoredSession session) => ProviderContainer(
  overrides: [authRepositoryProvider.overrideWithValue(session)],
);

Future<void> _verifyTestPackage() async {
  final package = await PackageInfo.fromPlatform();
  if (package.packageName != 'com.sho.fingertip.pie.pro.deliverytest') {
    throw StateError('The privacy test requires the isolated Android package.');
  }
}

Future<String> _verifyPrivacyRestart() async {
  await _verifyTestPackage();
  const key = 'privacy.deliverytest.restart_stage';
  final preferences = SharedPreferencesAsync();
  final privacy = PrivacyRepository();
  final phase = await preferences.getString(key);
  if (phase == null) await privacy.withdrawPolicy();

  final session = _StoredSession();
  final container = _start(session);
  try {
    final restored = await container.read(authProvider.future);
    final shouldRestore = phase == 'accepted';
    if (restored?.openId != (shouldRestore ? 'native-test' : null) ||
        session.reads != (shouldRestore ? 1 : 0)) {
      throw StateError('Unexpected session restore at phase $phase.');
    }
    switch (phase) {
      case null:
        await privacy.acceptPolicy();
        await preferences.setString(key, 'accepted');
      case 'accepted':
        await privacy.withdrawPolicy();
        await preferences.setString(key, 'withdrawn');
      case 'withdrawn':
        await preferences.remove(key);
      default:
        throw StateError('Unexpected restart phase $phase.');
    }
    final marker = 'PrivacyRestart: ${phase ?? 'missing'}';
    debugPrint(marker);
    return marker;
  } finally {
    container.dispose();
  }
}

void main() {
  if (const bool.fromEnvironment('FINGERTIP_PRIVACY_RESTART')) {
    WidgetsFlutterBinding.ensureInitialized();
    final result = Future<String>.delayed(Duration.zero, _verifyPrivacyRestart);
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: FutureBuilder<String>(
              future: result,
              builder: (_, snapshot) {
                if (snapshot.hasError) {
                  debugPrint('PrivacyRestartFailure: ${snapshot.error}');
                  return const Text('隐私同意重启测试失败');
                }
                return Text(snapshot.data ?? '正在测试隐私同意重启');
              },
            ),
          ),
        ),
      ),
    );
    return;
  }

  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var verifiedPackage = false;
  setUp(() async {
    verifiedPackage = false;
    await _verifyTestPackage();
    verifiedPackage = true;
    await PrivacyRepository().withdrawPolicy();
  });
  tearDown(() async {
    if (verifiedPackage) await PrivacyRepository().withdrawPolicy();
  });

  testWidgets('Android consent persists across fresh auth containers', (
    _,
  ) async {
    final session = _StoredSession();

    Future<AuthSession?> restore() async {
      final container = _start(session);
      try {
        return await container.read(authProvider.future);
      } finally {
        container.dispose();
      }
    }

    expect(await restore(), isNull);
    expect(session.reads, 0);

    await PrivacyRepository().acceptPolicy();
    expect((await restore())?.openId, 'native-test');
    expect(session.reads, 1);

    await PrivacyRepository().withdrawPolicy();
    expect(await restore(), isNull);
    expect(session.reads, 1);
  });
  testWidgets('Android privacy choices and native permission status', (
    tester,
  ) async {
    final container = _start(_StoredSession());
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const FingertipPiePro(),
      ),
    );
    // 登录页雾光动画永不 settle，用有界 pump 不用 pumpAndSettle。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoginPage), findsOneWidget);
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNull,
    );
    await tester.tap(find.text('我已阅读并同意《隐私政策与第三方SDK》'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PrivacyPolicyPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('login-consent')));
    for (var attempt = 0; attempt < 10; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      (await container.read(privacyRepositoryProvider).read()).policy,
      isTrue,
    );
    // 填好账号密码后按钮可用；不点登录（集成测试不发真实登录请求）。
    await tester.enterText(find.byKey(const Key('openIdField')), 'open');
    await tester.enterText(find.byKey(const Key('passwordField')), 'secret');
    await tester.pump();
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const ValueKey('login-consent')));
    for (var attempt = 0; attempt < 10; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      (await container.read(privacyRepositoryProvider).read()).policy,
      isFalse,
    );
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNull,
    );
    final service = container.read(androidLocationServiceProvider);
    expect(service.supported, isTrue);
    await service.status();
    await expectLater(service.current(), throwsA(anything));
  });
}
