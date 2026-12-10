import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/config/app_config.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_qr.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_in_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/qr_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_in_runner.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

import 'activity_sign_qr_test.dart' show signVector, outVector;
import 'support/stub_adapter.dart';

String get ordinaryVector => ActivityQrCipher().encrypt(
  jsonEncode({
    'type': 1,
    'activityId': 123,
    'signId': 456,
    'buttonType': 1,
    'isHide': 0,
    'currentTime': 1700000000000,
    'refreshTime': 60,
  }),
);

class FakeQrLocation implements SignInLocationSource {
  FakeQrLocation(this.result);
  final Future<SignInLocation> Function() result;
  @override
  Future<SignInLocation> current() => result();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DioClient client;
  late ProviderContainer container;
  var now = 1700000000000;
  Future<SignInLocation> Function() locate = () async =>
      SignInLocation.gcj02(29, 106);
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    client = DioClient(storage);
    now = 1700000000000;
    locate = () async => SignInLocation.gcj02(29, 106);
    container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'open',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
        qrSignInRunnerProvider.overrideWith(
          (ref) => QrSignInRunner(ref, nowMs: () => now),
        ),
        signInLocationSourceProvider.overrideWithValue(
          FakeQrLocation(() => locate()),
        ),
      ],
    );
    await container.read(authProvider.future);
  });
  tearDown(() {
    container.dispose();
    client.close();
  });
  final qrBase = AppConfig.activityQrBaseUrl;
  final qrHost = AppConfig.activityQrHost;
  final signQrPath = AppConfig.activityQrAllowedPaths.firstWhere(
    (path) => path != AppConfig.activityQrBaseUri.path,
    orElse: () => '${AppConfig.activityQrBaseUri.path}/sign',
  );
  Future<SignInResult> run({
    String? scan,
    bool Function()? active,
    bool permission = false,
  }) => container
      .read(qrSignInRunnerProvider)
      .begin(
        scan: scan ?? signVector,
        entry: ActivityQrEntry.scanner,
        timeDistanceMs: 0,
        isActive: active ?? () => true,
        requestLocationPermission: () async => permission,
      );
  test('valid location QR submits through existing guard', () async {
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((r) {
      calls++;
      expect(r.path, ApiEndpoints.signInSave);
      expect((r.data as Map)['type'], 3);
      expect((r.data as Map)['latitude'], 29.0);
      expect(r.headers['Authorization'], 'Bearer token');
      return jsonResponse({'code': 0, 'data': {}});
    });
    final result = await run(permission: true);
    expect(result.kind, SignInResultKind.succeeded);
    expect(calls, 1);
  });
  test('a QR without a timestamp reaches the server once', () async {
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((r) {
      calls++;
      expect(r.path, ApiEndpoints.signInSave);
      return jsonResponse({'code': 0, 'data': {}});
    });
    final code = ActivityQrCipher().encrypt(
      jsonEncode({
        'type': 1,
        'activityId': 123,
        'signId': 456,
        'buttonType': 1,
      }),
    );
    final result = await run(
      scan: 'https://$qrHost$signQrPath?code=$code',
    );
    expect(result.kind, SignInResultKind.succeeded);
    expect(calls, 1);
  });
  test(
    'expired, unverifiable, sign-out and missing location never send',
    () async {
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((_) {
        calls++;
        return jsonResponse({'code': 0});
      });
      expect((await run()).kind, SignInResultKind.blocked);
      expect((await run(scan: outVector)).kind, SignInResultKind.blocked);
      now = 1700000060001;
      expect((await run(permission: true)).kind, SignInResultKind.blocked);
      now = 1699999999999;
      expect((await run(permission: true)).kind, SignInResultKind.blocked);
      expect(calls, 0);
    },
  );
  test('detail QR for another activity and inactive page are blocked', () async {
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({'code': 0});
    });
    final url = '$qrBase?code=${Uri.encodeComponent(signVector)}';
    final result = await container
        .read(qrSignInRunnerProvider)
        .begin(
          scan: url,
          entry: ActivityQrEntry.detail,
          expectedActivityId: '999',
          timeDistanceMs: 0,
          requestLocationPermission: () async => true,
          isActive: () => true,
        );
    expect(result.kind, SignInResultKind.blocked);
    expect((await run(active: () => false)).kind, SignInResultKind.blocked);
    expect(calls, 0);
  });
  test('detail uses live button mode when QR field conflicts', () async {
    var reads = 0;
    var writes = 0;
    client.dio.httpClientAdapter = StubAdapter((request) {
      if (request.path == ApiEndpoints.signButtonsByActivity) {
        reads++;
        return jsonResponse({
          'code': 0,
          'data': {'id': 456, 'buttonType': 1, 'buttonStatus': 2, 'isHide': 2},
        });
      }
      writes++;
      expect((request.data as Map)['type'], 3);
      expect((request.data as Map)['latitude'], 29.0);
      return jsonResponse({'code': 0});
    });
    var permissions = 0;
    final result = await container
        .read(qrSignInRunnerProvider)
        .begin(
          scan: '$qrBase?code=${Uri.encodeComponent(ordinaryVector)}',
          entry: ActivityQrEntry.detail,
          expectedActivityId: '123',
          timeDistanceMs: 0,
          isActive: () => true,
          requestLocationPermission: () async {
            permissions++;
            return true;
          },
        );
    expect(result.kind, SignInResultKind.succeeded);
    expect(reads, 2);
    expect(writes, 1);
    expect(permissions, 1);
  });

  test('detail ordinary mode ignores QR location flag', () async {
    var permissions = 0;
    client.dio.httpClientAdapter = StubAdapter((request) {
      if (request.path == ApiEndpoints.signButtonsByActivity) {
        return jsonResponse({
          'code': 0,
          'data': {'id': 456, 'buttonType': 1, 'buttonStatus': 2, 'isHide': 1},
        });
      }
      expect((request.data as Map)['type'], 1);
      expect((request.data as Map).containsKey('latitude'), isFalse);
      return jsonResponse({'code': 0});
    });
    final result = await container
        .read(qrSignInRunnerProvider)
        .begin(
          scan: '$qrBase?code=${Uri.encodeComponent(signVector)}',
          entry: ActivityQrEntry.detail,
          expectedActivityId: '123',
          timeDistanceMs: 0,
          isActive: () => true,
          requestLocationPermission: () async {
            permissions++;
            return true;
          },
        );
    expect(result.kind, SignInResultKind.succeeded);
    expect(permissions, 0);
  });

  test('detail blocks changed, unavailable, unknown and failed button states', () async {
    for (final states in [
      [
        {'id': 456, 'buttonType': 1, 'buttonStatus': 2, 'isHide': 1},
        {'id': 456, 'buttonType': 1, 'buttonStatus': 2, 'isHide': 2},
      ],
      [
        {'id': 457, 'buttonType': 1, 'buttonStatus': 2, 'isHide': 1},
      ],
      [
        {'id': 456, 'buttonType': 1, 'buttonStatus': 3, 'isHide': 1},
      ],
      [
        {'id': 456, 'buttonType': 1, 'buttonStatus': 2, 'isHide': 99},
      ],
      [
        {'id': 456, 'buttonType': 2, 'buttonStatus': 2, 'isHide': 1},
      ],
      <Map<String, int>>[],
    ]) {
      var reads = 0;
      var writes = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        if (request.path != ApiEndpoints.signButtonsByActivity) {
          writes++;
          return jsonResponse({'code': 0});
        }
        if (states.isEmpty) return jsonResponse({'code': 42, 'message': '失败'});
        return jsonResponse({'code': 0, 'data': states[reads++]});
      });
      final result = await container
          .read(qrSignInRunnerProvider)
          .begin(
            scan: '$qrBase?code=${Uri.encodeComponent(ordinaryVector)}',
            entry: ActivityQrEntry.detail,
            expectedActivityId: '123',
            timeDistanceMs: 0,
            isActive: () => true,
            requestLocationPermission: () async => true,
          );
      expect(result.kind, SignInResultKind.blocked);
      expect(writes, 0);
    }
  });
  test('expiration at the token interceptor prevents sending', () async {
    var ticks = 0;
    var expired = true;
    container.dispose();
    container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'open',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
        qrSignInRunnerProvider.overrideWith(
          (ref) => QrSignInRunner(
            ref,
            nowMs: () =>
                ++ticks >= 6 && expired ? 1700000060001 : 1700000000000,
          ),
        ),
        signInLocationSourceProvider.overrideWithValue(
          FakeQrLocation(() => locate()),
        ),
      ],
    );
    await container.read(authProvider.future);
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({'code': 0});
    });
    final result = await run(permission: true);
    expect(result.kind, SignInResultKind.blocked);
    expect(result.message, '二维码已失效，请重新扫码。');
    expect(container.read(activitySignInProvider), isEmpty);
    expect(calls, 0);
    expired = false;
    expect((await run(permission: true)).kind, SignInResultKind.succeeded);
    expect(calls, 1);
  });
  test('duplicate and late logout do not issue another request', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      started.complete();
      return response.future;
    });
    final first = run(permission: true);
    await started.future;
    expect((await run(permission: true)).kind, SignInResultKind.blocked);
    container.read(authProvider.notifier).invalidateSession('token');
    response.complete(jsonResponse({'code': 0, 'data': {}}));
    expect((await first).kind, SignInResultKind.blocked);
    expect(calls, 1);
  });

  test(
    'location is requested once and expiration during location blocks write',
    () async {
      final point = Completer<SignInLocation>();
      var locationCalls = 0;
      var networkCalls = 0;
      locate = () {
        locationCalls++;
        return point.future;
      };
      client.dio.httpClientAdapter = StubAdapter((_) {
        networkCalls++;
        return jsonResponse({'code': 0});
      });
      final first = run(permission: true);
      await Future<void>.delayed(Duration.zero);
      expect((await run(permission: true)).kind, SignInResultKind.blocked);
      now = 1700000060001;
      point.complete(SignInLocation.gcj02(29, 106));
      expect((await first).kind, SignInResultKind.blocked);
      expect(locationCalls, 1);
      expect(networkCalls, 0);
    },
  );

  test('ordinary scan does not request permission or location', () async {
    var permissionCalls = 0;
    var locationCalls = 0;
    locate = () async {
      locationCalls++;
      return SignInLocation.gcj02(29, 106);
    };
    client.dio.httpClientAdapter = StubAdapter((request) {
      expect((request.data as Map)['type'], 1);
      expect((request.data as Map).containsKey('latitude'), isFalse);
      return jsonResponse({'code': 0});
    });
    final result = await container
        .read(qrSignInRunnerProvider)
        .begin(
          scan: ordinaryVector,
          entry: ActivityQrEntry.scanner,
          timeDistanceMs: 0,
          isActive: () => true,
          requestLocationPermission: () async {
            permissionCalls++;
            return true;
          },
        );
    expect(result.kind, SignInResultKind.succeeded);
    expect(permissionCalls, 0);
    expect(locationCalls, 0);
  });

  test('expiration while awaiting permission prevents location', () async {
    final permission = Completer<bool>();
    var locationCalls = 0;
    locate = () async {
      locationCalls++;
      return SignInLocation.gcj02(29, 106);
    };
    final pending = container
        .read(qrSignInRunnerProvider)
        .begin(
          scan: signVector,
          entry: ActivityQrEntry.scanner,
          timeDistanceMs: 0,
          isActive: () => true,
          requestLocationPermission: () => permission.future,
        );
    now = 1700000060001;
    permission.complete(true);
    expect((await pending).kind, SignInResultKind.blocked);
    expect(locationCalls, 0);
  });

  test('permission denial, location failure and logout never send', () async {
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({'code': 0});
    });
    locate = () async => throw StateError('location unavailable');
    expect((await run()).kind, SignInResultKind.blocked);
    expect((await run(permission: true)).kind, SignInResultKind.blocked);
    final point = Completer<SignInLocation>();
    locate = () => point.future;
    final pending = run(permission: true);
    await Future<void>.delayed(Duration.zero);
    container.read(authProvider.notifier).invalidateSession('token');
    point.complete(SignInLocation.gcj02(29, 106));
    expect((await pending).kind, SignInResultKind.blocked);
    expect(calls, 0);
  });

  test(
    'location timeout blocks the write even if a position arrives later',
    () async {
      final point = Completer<SignInLocation>();
      var calls = 0;
      locate = () => point.future;
      client.dio.httpClientAdapter = StubAdapter((_) {
        calls++;
        return jsonResponse({'code': 0});
      });
      container.dispose();
      container = ProviderContainer(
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
            FakeQrLocation(() => locate()),
          ),
          qrSignInRunnerProvider.overrideWith(
            (ref) => QrSignInRunner(
              ref,
              nowMs: () => now,
              locationTimeout: const Duration(milliseconds: 1),
            ),
          ),
        ],
      );
      await container.read(authProvider.future);
      expect((await run(permission: true)).message, '获取定位超时，请重新扫码。');
      point.complete(SignInLocation.gcj02(29, 106));
      await Future<void>.delayed(Duration.zero);
      expect(calls, 0);
    },
  );
}
