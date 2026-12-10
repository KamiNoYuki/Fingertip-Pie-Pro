import 'dart:async';

import 'package:dio/dio.dart';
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
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_in_provider.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('location request preserves mini-app field differences and rejects invalid values', () {
    final point = SignInLocation.gcj02(29, 106);
    expect(
      LocationSignInRequest.detail(
        activityId: 1,
        signId: 2,
        location: point,
      ).toJson(),
      {
        'activityId': 1,
        'signId': 2,
        'buttonType': 1,
        'type': 2,
        'latitude': 29.0,
        'longitude': 106.0,
      },
    );
    expect(
      LocationSignInRequest.radar(
        activityId: 1,
        signId: 2,
        location: point,
      ).toJson().containsKey('buttonType'),
      false,
    );
    expect(() => SignInLocation.gcj02(double.nan, 0), throwsArgumentError);
    expect(() => SignInLocation.gcj02(91, 0), throwsArgumentError);
    expect(
      () => LocationSignInRequest.detail(
        activityId: 0,
        signId: 2,
        location: point,
      ),
      throwsArgumentError,
    );
  });
  test(
    'only one request is sent, and an unknown result stays blocked',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      final started = Completer<void>();
      final response = Completer<ResponseBody>();
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        calls++;
        expect(request.path, ApiEndpoints.signInSave);
        expect(request.headers['Authorization'], 'Bearer token');
        started.complete();
        return response.future;
      });
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final runner = container.read(activitySignInProvider.notifier);
      final request = LocationSignInRequest.detail(
        activityId: 1,
        signId: 2,
        location: SignInLocation.gcj02(29, 106),
      );
      final first = runner.submit(request);
      await started.future;
      expect((await runner.submit(request)).kind, SignInResultKind.blocked);
      response.complete(jsonResponse({'code': 'unexpected'}));
      expect((await first).kind, SignInResultKind.uncertain);
      expect((await runner.submit(request)).kind, SignInResultKind.blocked);
      expect(calls, 1);
    },
  );
  test('location failure is distinguishable and user can retry after explicit rejection', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    final client = DioClient(storage);
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse(
        calls == 1
            ? {'code': 101094, 'message': '位置未通过'}
            : {
                'code': 0,
                'data': {
                  'buttonList': ['签到一'],
                },
              },
      );
    });
    final container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'open',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
      ],
    );
    addTearDown(() {
      container.dispose();
      client.close();
    });
    await container.read(authProvider.future);
    final runner = container.read(activitySignInProvider.notifier);
    final request = LocationSignInRequest.radar(
      activityId: 1,
      signId: 2,
      location: SignInLocation.gcj02(29, 106),
    );
    expect(
      (await runner.submit(request)).kind,
      SignInResultKind.locationRejected,
    );
    final result = await runner.submit(request);
    expect(result.kind, SignInResultKind.succeeded);
    expect(result.missingNames, ['签到一']);
    expect((await runner.submit(request)).kind, SignInResultKind.blocked);
    expect(calls, 2);
  });
  test('a mismatched stored token never sends the request', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'another-token',
      openId: 'other',
      littleOpenId: '',
    );
    final client = DioClient(storage);
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({'code': 0});
    });
    final container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'open',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
      ],
    );
    addTearDown(() {
      container.dispose();
      client.close();
    });
    await container.read(authProvider.future);
    final result = await container
        .read(activitySignInProvider.notifier)
        .submit(
          LocationSignInRequest.detail(
            activityId: 1,
            signId: 2,
            location: SignInLocation.gcj02(29, 106),
          ),
        );
    expect(result.kind, SignInResultKind.blocked);
    expect(container.read(activitySignInProvider), isEmpty);
    expect(calls, 0);
  });

  test(
    'dispatch guard prevents sending after a page becomes inactive',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((_) {
        calls++;
        return jsonResponse({'code': 0});
      });
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final result = await container
          .read(activitySignInProvider.notifier)
          .submit(
            LocationSignInRequest.detail(
              activityId: 1,
              signId: 2,
              location: SignInLocation.gcj02(29, 106),
            ),
            canSend: () => false,
          );
      expect(result.kind, SignInResultKind.blocked);
      expect(container.read(activitySignInProvider), isEmpty);
      expect(calls, 0);
    },
  );

  test(
    'a late success after logout stays associated with its original account',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      final started = Completer<void>();
      final reply = Completer<ResponseBody>();
      client.dio.httpClientAdapter = StubAdapter((_) {
        started.complete();
        return reply.future;
      });
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final request = LocationSignInRequest.detail(
        activityId: 1,
        signId: 2,
        location: SignInLocation.gcj02(29, 106),
      );
      final pending = container
          .read(activitySignInProvider.notifier)
          .submit(request);
      await started.future;
      container.read(authProvider.notifier).invalidateSession('token');
      reply.complete(jsonResponse({'code': 0}));
      expect((await pending).kind, SignInResultKind.blocked);
      expect(
        container.read(activitySignInProvider)[('open', 1, 2)],
        SignInResultKind.succeeded,
      );
    },
  );

  test(
    'connection failure leaves the write outcome uncertain and blocks retries',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        calls++;
        throw DioException(
          requestOptions: request,
          type: DioExceptionType.receiveTimeout,
        );
      });
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final runner = container.read(activitySignInProvider.notifier);
      final request = LocationSignInRequest.radar(
        activityId: 1,
        signId: 2,
        location: SignInLocation.gcj02(29, 106),
      );
      expect((await runner.submit(request)).kind, SignInResultKind.uncertain);
      expect((await runner.submit(request)).kind, SignInResultKind.blocked);
      expect(calls, 1);
    },
  );
}
