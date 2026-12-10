import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/core/network/inspector/network_inspector_store.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/data/models/saved_login_identity.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/features/privacy/presentation/privacy_pages.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_sign_status_section.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore: must_be_immutable
class MemoryPrivacyPreferences implements SharedPreferencesAsync {
  final values = <String, String>{};
  bool failWrites = false;
  @override
  Future<String?> getString(String key) async => values[key];
  @override
  Future<void> setString(String key, String value) async {
    if (failWrites) throw StateError('write failed');
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (failWrites) throw StateError('write failed');
    values.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 计数用 Auth 桩：build 只读本地会话（返回无会话），login 只计数不发请求。
class _CountingAuth extends Auth {
  int starts = 0;
  int loginCalls = 0;

  @override
  Future<AuthSession?> build() async {
    starts++;
    return null;
  }

  @override
  Future<bool> login({
    required String openId,
    String littleOpenId = '',
    String password = '',
  }) async {
    loginCalls++;
    state = const AsyncData(null);
    return true;
  }
}

// ignore: must_be_immutable
class _DelayedPrivacyPreferences extends MemoryPrivacyPreferences {
  var write = Completer<void>();
  var writes = 0;

  @override
  Future<void> setString(String key, String value) async {
    writes++;
    await write.future;
    await super.setString(key, value);
  }
}

// #31 选 A 的桩：安全存储里有会话，但恢复只读本地、不发请求；
// 恢复身份也返回空，避免碰安全存储的平台通道。
class _SessionAuthRepository extends AuthRepository {
  _SessionAuthRepository()
    : super(Dio(), const TokenStorage(FlutterSecureStorage()));
  int restoreCalls = 0;

  @override
  Future<AuthSession?> restoreSession() async {
    restoreCalls++;
    return const AuthSession(
      openId: 'test-open',
      littleOpenId: '',
      jwtToken: 'jwt',
    );
  }

  @override
  Future<SavedLoginIdentity?> restoreSavedLoginIdentity() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login waits for persisted consent and supports retry', (
    tester,
  ) async {
    final auth = _CountingAuth();
    final prefs = _DelayedPrivacyPreferences();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => auth),
          savedLoginIdentityProvider.overrideWith((_) async => null),
          privacyRepositoryProvider.overrideWithValue(
            PrivacyRepository(preferences: prefs),
          ),
        ],
        child: const FingertipPiePro(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byKey(const Key('openIdField')), 'mock-openid');
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'mock-password',
    );
    final checkbox = find.byKey(const ValueKey('login-consent'));
    final login = find.byKey(const Key('loginButton'));
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pump();
    await tester.tap(checkbox);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(prefs.writes, 1);
    expect(tester.widget<AppButton>(login).onPressed, isNull);
    expect(auth.loginCalls, 0);

    prefs.write.completeError(StateError('store unavailable'));
    await tester.pump();
    expect(tester.widget<AppButton>(login).onPressed, isNull);
    expect(auth.loginCalls, 0);

    prefs.write = Completer<void>();
    await tester.tap(checkbox);
    await tester.pump();
    prefs.write.complete();
    await tester.pump();
    expect(tester.widget<AppButton>(login).onPressed, isNotNull);
  });
  test('policy and location consent are separate, versioned and withdrawn together', () async {
    final prefs = MemoryPrivacyPreferences();
    final repository = PrivacyRepository(preferences: prefs);
    expect((await repository.read()).policy, false);
    await repository.acceptPolicy();
    expect((await repository.read()).location, false);
    await repository.acceptLocation();
    expect((await repository.read()).location, true);
    prefs.values[PrivacyRepository.policyKey] = 'old';
    expect((await repository.read()).policy, false);
    await repository.withdrawPolicy();
    expect((await repository.read()).location, false);
    expect((await repository.read()).policy, false);
  });

  test('failed writes never report successful consent', () async {
    final prefs = MemoryPrivacyPreferences()..failWrites = true;
    final repository = PrivacyRepository(preferences: prefs);
    await expectLater(repository.acceptPolicy(), throwsStateError);
    expect((await repository.read()).policy, false);
    await expectLater(repository.acceptLocation(), throwsStateError);
    expect((await repository.read()).location, false);
  });

  test(
    'location bridge requires both consents and stops after withdrawal',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const channel = MethodChannel('com.sho.fingertip.pie.pro/location');
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            if (call.method == 'locate') {
              return {'latitude': 29.0, 'longitude': 106.0};
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final prefs = MemoryPrivacyPreferences();
      final container = ProviderContainer(
        overrides: [
          privacyRepositoryProvider.overrideWithValue(
            PrivacyRepository(preferences: prefs),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(privacyChoicesProvider.future);
      final service = container.read(androidLocationServiceProvider);
      await expectLater(service.current(), throwsA(anything));
      expect(calls, isEmpty);
      await container.read(privacyChoicesProvider.notifier).acceptPolicy();
      await expectLater(service.current(), throwsA(anything));
      expect(calls, isEmpty);
      await container.read(privacyChoicesProvider.notifier).acceptLocation();
      expect((await service.current()).latitude, 29.0);
      await container.read(privacyChoicesProvider.notifier).withdrawLocation();
      await expectLater(service.current(), throwsA(anything));
      expect(calls, ['locate']);
    },
  );

  test('coordinates are redacted in query, nested JSON and responses', () {
    final store = NetworkInspectorStore();
    addTearDown(store.dispose);
    final request = RequestOptions(
      baseUrl: 'https://example.com',
      path: '/sign',
      queryParameters: {'latitude': '29.123', 'longitude': '106.123'},
      data: {
        'nested': [
          {'latitude': 29.123, 'longitude': 106.123},
        ],
      },
    );
    store.begin(request);
    store.complete(
      Response<dynamic>(
        requestOptions: request,
        statusCode: 200,
        data: {'latitude': 29.123},
      ),
    );
    final record = store.records.single;
    expect(record.url, isNot(contains('29.123')));
    expect(record.requestBody.content, isNot(contains('106.123')));
    expect(record.responseBody.content, isNot(contains('29.123')));
  });

  testWidgets('unconsented startup lands on login with login blocked', (
    tester,
  ) async {
    // P02 新实现（Gate 已删，用户 2026-11-20）：首屏直进登录页，同意改由
    // 登录页勾选框把关。启动时路由仍会读一次 auth（本地安全存储只读，
    // 无会话时返回 null、不发请求）；同意前唯一网络入口是被禁用的
    // 登录按钮。注意：本测试只覆盖「无会话」情形；有会话、无同意记录
    // 的冷启动见下个测试（决策表 #31，用户 2026-11-20 选 A：启动先
    // 验同意记录，无记录不恢复会话）。
    final prefs = MemoryPrivacyPreferences();
    final auth = _CountingAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          privacyRepositoryProvider.overrideWithValue(
            PrivacyRepository(preferences: prefs),
          ),
          authProvider.overrideWith(() => auth),
        ],
        child: const FingertipPiePro(),
      ),
    );
    // 登录页雾光动画永不 settle，用有界 pump 不用 pumpAndSettle。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('欢迎使用指尖派Pro'), findsNothing);
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNull,
    );
    expect(auth.starts, 1);
    expect(auth.loginCalls, 0);
    await tester.enterText(find.byKey(const Key('openIdField')), 'open');
    await tester.enterText(find.byKey(const Key('passwordField')), 'secret');
    await tester.pump();
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('login-consent')));
    await tester.pump();
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const Key('loginButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(auth.loginCalls, 1);
    expect(find.text('登录成功，欢迎回来。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('session is not restored without a consent record', (
    tester,
  ) async {
    // #31 选 A（用户 2026-11-20）：安全存储里有会话、但同意记录为空
    // （Gate 上线前的老会话、记录被清）时，冷启动不恢复会话、不读
    // 安全存储、不拉用户信息，直接落登录页；用户重新勾选同意后
    // 才能登录（登录按钮随勾选启用）。同意记录走同步 SharedPreferences
    // 读（与 PrivacyRepository 同一个底层存储），mock 值为空即无记录。
    SharedPreferences.setMockInitialValues({});
    final prefs = MemoryPrivacyPreferences();
    final repository = _SessionAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          privacyRepositoryProvider.overrideWithValue(
            PrivacyRepository(preferences: prefs),
          ),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: const FingertipPiePro(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoginPage), findsOneWidget);
    expect(repository.restoreCalls, 0);
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const Key('openIdField')), 'open');
    await tester.enterText(find.byKey(const Key('passwordField')), 'secret');
    await tester.pump();
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('login-consent')));
    await tester.pump();
    expect(
      tester.widget<AppButton>(find.byKey(const Key('loginButton'))).onPressed,
      isNotNull,
    );
    expect(repository.restoreCalls, 0);
    expect(tester.takeException(), isNull);
  });

  test('session restores only with a consent record', () async {
    // #31 选 A 的门控本身：有同意记录才恢复会话，无记录不读安全存储。
    final repository = _SessionAuthRepository();

    final prefs = MemoryPrivacyPreferences();
    final privacy = PrivacyRepository(preferences: prefs);
    await privacy.acceptPolicy();
    final consented = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        privacyRepositoryProvider.overrideWithValue(privacy),
      ],
    );
    addTearDown(consented.dispose);
    expect((await consented.read(authProvider.future))?.openId, 'test-open');
    expect(repository.restoreCalls, 1);

    await privacy.withdrawPolicy();
    final bare = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        privacyRepositoryProvider.overrideWithValue(privacy),
      ],
    );
    addTearDown(bare.dispose);
    expect(await bare.read(authProvider.future), isNull);
    expect(repository.restoreCalls, 1);
  });

  testWidgets(
    'login consent and policy remain usable while resizing at large text',
    (tester) async {
      final prefs = MemoryPrivacyPreferences();
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            privacyRepositoryProvider.overrideWithValue(
              PrivacyRepository(preferences: prefs),
            ),
            // 真实 Auth / 身份读取走安全存储，测试环境无 mock 会一直挂起、
            // 路由永远停在 splash；用已登出桩让重定向走到登录页。
            authProvider.overrideWithBuild(
              (_, _) async => null as AuthSession?,
            ),
            currentUserProvider.overrideWithBuild(
              (_, _) async => null as UserModel?,
            ),
            savedLoginIdentityProvider.overrideWith((ref) async => null),
          ],
          child: const FingertipPiePro(),
        ),
      );
      // 登录页雾光动画永不 settle，用有界 pump 不用 pumpAndSettle。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      for (var width = 320.0; width <= 1280; width += 80) {
        tester.view.physicalSize = Size(width, 700);
        await tester.pump();
        expect(
          find.byType(LoginPage),
          findsOneWidget,
          reason: 'login width $width',
        );
        expect(tester.takeException(), isNull, reason: 'login width $width');
      }
      await tester.tap(find.text('我已阅读并同意《隐私政策与第三方SDK》'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PrivacyPolicyPage), findsOneWidget);
      for (var width = 1280.0; width >= 320; width -= 80) {
        tester.view.physicalSize = Size(width, 700);
        await tester.pump();
        expect(
          find.byType(PrivacyPolicyPage),
          findsOneWidget,
          reason: 'policy width $width',
        );
        expect(tester.takeException(), isNull, reason: 'policy width $width');
      }
    },
  );

  testWidgets(
    'refusing consent and approximate permission never start location',
    (tester) async {
      const channel = MethodChannel('com.sho.fingertip.pie.pro/location');
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            if (call.method == 'status' || call.method == 'requestPermission') {
              return {'fine': false, 'coarse': true, 'locationEnabled': true};
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final prefs = MemoryPrivacyPreferences()
        ..values[PrivacyRepository.policyKey] = privacyPolicyVersion;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            privacyRepositoryProvider.overrideWithValue(
              PrivacyRepository(preferences: prefs),
            ),
            authProvider.overrideWithBuild(
              (_, _) async => const AuthSession(
                openId: 'open',
                littleOpenId: '',
                jwtToken: 'jwt',
              ),
            ),
            activitySignButtonProvider('1').overrideWith(
              (ref) async => const ActivitySignButton(
                id: 2,
                name: '签到',
                buttonType: 1,
                buttonStatus: 2,
                isHide: 0,
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ActivitySignStatusSection)),
      );
      await container.read(privacyChoicesProvider.future);
      await container.read(authProvider.future);
      await tester.tap(find.text('定位签到'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('暂不使用'));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      await tester.tap(find.text('定位签到'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('同意并继续'));
      await tester.pumpAndSettle();
      expect(find.text('尚未开启精确位置，暂无法使用定位签到。'), findsOneWidget);
      expect(calls, ['status', 'requestPermission']);
    },
    variant: TargetPlatformVariant({TargetPlatform.android}),
  );
}
