import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_in_runner.dart';

import 'support/stub_adapter.dart';

class FakeLocation implements SignInLocationSource {
  FakeLocation(this.response);
  final Future<SignInLocation> response;
  @override
  Future<SignInLocation> current() => response;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());
  late DioClient client;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    client = DioClient(storage);
  });
  tearDown(() => client.close());
  ProviderContainer container([SignInLocationSource? location]) =>
      ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          if (location != null)
            signInLocationSourceProvider.overrideWithValue(location),
        ],
      );
  test('unsupported device fails without network request', () async {
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({});
    });
    final c = container();
    addTearDown(c.dispose);
    await c.read(authProvider.future);
    final result = await c
        .read(directSignInRunnerProvider)
        .begin(activityId: 10, isActive: () => true);
    expect(result.kind, SignInResultKind.blocked);
    expect(calls, 0);
  });
  test(
    'fresh button is checked after obtaining location before one submission',
    () async {
      final seen = <String>[];
      client.dio.httpClientAdapter = StubAdapter((request) {
        seen.add(request.path);
        expect(request.headers['Authorization'], 'Bearer token');
        if (request.path == ApiEndpoints.signButtonsByActivity) {
          return jsonResponse({
            'code': 0,
            'data': {'id': 20, 'buttonType': 1, 'buttonStatus': 2, 'isHide': 0},
          });
        }
        expect(request.data, {
          'activityId': 10,
          'signId': 20,
          'buttonType': 1,
          'type': 2,
          'latitude': 29.0,
          'longitude': 106.0,
        });
        return jsonResponse({'code': 0, 'data': {}});
      });
      final c = container(
        FakeLocation(Future.value(SignInLocation.gcj02(29, 106))),
      );
      addTearDown(c.dispose);
      await c.read(authProvider.future);
      final result = await c
          .read(directSignInRunnerProvider)
          .begin(activityId: 10, isActive: () => true);
      expect(result.kind, SignInResultKind.succeeded);
      expect(seen, [
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signInSave,
      ]);
    },
  );
  test('closed, unknown, or scan-only button never submits', () async {
    for (final data in [
      {'id': 20, 'buttonType': 1, 'buttonStatus': 3, 'isHide': 0},
      {'id': 20, 'buttonType': 1, 'buttonStatus': 2, 'isHide': 1},
      {'id': 20, 'buttonType': 1, 'buttonStatus': 2},
      {'id': 20, 'buttonType': 2, 'buttonStatus': 2, 'isHide': 0},
    ]) {
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        calls++;
        return jsonResponse({'code': 0, 'data': data});
      });
      final c = container(
        FakeLocation(Future.value(SignInLocation.gcj02(29, 106))),
      );
      await c.read(authProvider.future);
      final result = await c
          .read(directSignInRunnerProvider)
          .begin(activityId: 10, isActive: () => true);
      expect(result.kind, SignInResultKind.blocked);
      expect(calls, 1);
      c.dispose();
    }
  });
  test('repeated taps or leaving while locating cannot send', () async {
    final location = Completer<SignInLocation>();
    var active = true;
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({});
    });
    final c = container(FakeLocation(location.future));
    addTearDown(c.dispose);
    await c.read(authProvider.future);
    final runner = c.read(directSignInRunnerProvider);
    final first = runner.begin(activityId: 10, isActive: () => active);
    expect(
      (await runner.begin(activityId: 10, isActive: () => active)).kind,
      SignInResultKind.blocked,
    );
    active = false;
    location.complete(SignInLocation.gcj02(29, 106));
    expect((await first).kind, SignInResultKind.blocked);
    expect(calls, 0);
  });

  test(
    'logging out while locating prevents the button query and write',
    () async {
      final location = Completer<SignInLocation>();
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((_) {
        calls++;
        return jsonResponse({});
      });
      final c = container(FakeLocation(location.future));
      addTearDown(c.dispose);
      await c.read(authProvider.future);
      final pending = c
          .read(directSignInRunnerProvider)
          .begin(activityId: 10, isActive: () => true);
      c.read(authProvider.notifier).invalidateSession('token');
      location.complete(SignInLocation.gcj02(29, 106));
      expect((await pending).kind, SignInResultKind.blocked);
      expect(calls, 0);
    },
  );

  test('location timeout prevents a later position from sending', () async {
    final location = Completer<SignInLocation>();
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({});
    });
    final c = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'open',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
        signInLocationSourceProvider.overrideWithValue(
          FakeLocation(location.future),
        ),
        directSignInRunnerProvider.overrideWith(
          (ref) => DirectSignInRunner(
            ref,
            locationTimeout: const Duration(milliseconds: 1),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(authProvider.future);
    final result = await c
        .read(directSignInRunnerProvider)
        .begin(activityId: 10, isActive: () => true);
    expect(result.kind, SignInResultKind.blocked);
    expect(result.message, '获取定位超时，请重试。');
    location.complete(SignInLocation.gcj02(29, 106));
    await Future<void>.delayed(Duration.zero);
    expect(calls, 0);
  });
}
