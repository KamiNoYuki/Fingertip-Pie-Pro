import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_authorization_runner.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DioClient client;
  late ProviderContainer container;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    client = DioClient(storage);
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
      ],
    );
    await container.read(authProvider.future);
  });
  tearDown(() {
    container.dispose();
    client.close();
  });

  test(
    'explicit repeated reads return fresh observations and failure separately',
    () async {
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        expect(request.headers['Authorization'], 'Bearer token');
        expect(request.queryParameters, {'signId': 456});
        calls++;
        return jsonResponse(
          calls == 3
              ? {'code': 42, 'message': '查询失败'}
              : {
                  'code': 0,
                  'data': {'isAuthorization': calls == 2},
                },
        );
      });
      final runner = container.read(signAuthorizationRunnerProvider);
      Future<SignAuthorizationQueryResult> query() =>
          runner.query(signId: 456, isActive: () => true);
      final first = await query();
      final second = await query();
      final third = await query();
      expect(first.kind, SignAuthorizationQueryKind.observed);
      expect(first.observation!.authorizedBranch, false);
      expect(second.observation!.authorizedBranch, true);
      expect(third.kind, SignAuthorizationQueryKind.failed);
      expect(third.observation, isNull);
      expect(calls, 3);
    },
  );

  test('duplicate query and leaving discard a late response', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    var calls = 0;
    var active = true;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      started.complete();
      return response.future;
    });
    final runner = container.read(signAuthorizationRunnerProvider);
    final first = runner.query(signId: 456, isActive: () => active);
    await started.future;
    expect(
      (await runner.query(signId: 456, isActive: () => active)).kind,
      SignAuthorizationQueryKind.blocked,
    );
    active = false;
    response.complete(
      jsonResponse({
        'code': 0,
        'data': {'isAuthorization': true},
      }),
    );
    final result = await first;
    expect(result.kind, SignAuthorizationQueryKind.blocked);
    expect(result.observation, isNull);
    expect(calls, 1);
  });

  test('logout and cancellation discard in-flight observations', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    client.dio.httpClientAdapter = StubAdapter((_) {
      started.complete();
      return response.future;
    });
    final runner = container.read(signAuthorizationRunnerProvider);
    final pending = runner.query(signId: 456, isActive: () => true);
    await started.future;
    container.read(authProvider.notifier).invalidateSession('token');
    response.complete(
      jsonResponse({
        'code': 0,
        'data': {'isAuthorization': true},
      }),
    );
    expect((await pending).kind, SignAuthorizationQueryKind.blocked);
    final cancel = CancelToken()..cancel();
    expect(
      (await runner.query(
        signId: 456,
        isActive: () => true,
        cancelToken: cancel,
      )).kind,
      SignAuthorizationQueryKind.blocked,
    );
  });

  test(
    'cancelled in-flight request and invalid batch cannot return observation',
    () async {
      final started = Completer<void>();
      final response = Completer<ResponseBody>();
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((_) {
        calls++;
        started.complete();
        return response.future;
      });
      final runner = container.read(signAuthorizationRunnerProvider);
      expect(
        (await runner.query(signId: 0, isActive: () => true)).kind,
        SignAuthorizationQueryKind.blocked,
      );
      final cancel = CancelToken();
      final pending = runner.query(
        signId: 456,
        isActive: () => true,
        cancelToken: cancel,
      );
      await started.future;
      cancel.cancel();
      response.complete(
        jsonResponse({
          'code': 0,
          'data': {'isAuthorization': true},
        }),
      );
      final result = await pending;
      expect(result.kind, SignAuthorizationQueryKind.blocked);
      expect(result.observation, isNull);
      expect(calls, 1);
    },
  );
}
