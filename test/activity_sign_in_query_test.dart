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
  test('a query cannot use another account token', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    final client = DioClient(storage);
    var reads = 0;
    client.dio.httpClientAdapter = StubAdapter((request) {
      if (request.path == ApiEndpoints.signInSave) {
        throw DioException(
          requestOptions: request,
          type: DioExceptionType.receiveTimeout,
        );
      }
      reads++;
      return jsonResponse({
        'code': 0,
        'data': [
          {'id': 2, 'signStatus': 1},
        ],
      });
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
    expect((await runner.submit(request)).kind, SignInResultKind.uncertain);
    await storage.saveToken(
      jwtToken: 'other',
      openId: 'other',
      littleOpenId: '',
    );
    expect(
      (await runner.queryUncertain(activityId: 1, signId: 2)).kind,
      SignInResultKind.uncertain,
    );
    expect(
      container.read(activitySignInProvider)[('open', 1, 2)],
      SignInResultKind.uncertain,
    );
    expect(reads, 0);
  });
  test(
    'matching completed batch is evidence but leaves the outcome guarded',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      var writes = 0;
      var reads = 0;
      Object? rows = [];
      client.dio.httpClientAdapter = StubAdapter((request) {
        if (request.path == ApiEndpoints.signInSave) {
          writes++;
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          );
        }
        reads++;
        expect(request.path, ApiEndpoints.signHistoryButtons);
        expect(request.data, {'activityId': 1, 'type': 1});
        expect(request.headers['Authorization'], 'Bearer token');
        return jsonResponse({'code': 0, 'data': rows});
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
      final req = LocationSignInRequest.detail(
        activityId: 1,
        signId: 2,
        location: SignInLocation.gcj02(29, 106),
      );
      expect((await runner.submit(req)).kind, SignInResultKind.uncertain);
      for (final value in [
        <Object>[],
        [
          {'id': 9, 'signStatus': 1},
        ],
        [
          {'id': 2, 'signStatus': 0},
        ],
        [
          {'id': 2, 'signStatus': '1'},
        ],
        [
          {'id': 2, 'signStatus': 1},
          {'id': 2, 'signStatus': 0},
        ],
        [null],
      ]) {
        rows = value;
        expect(
          (await runner.queryUncertain(activityId: 1, signId: 2)).kind,
          SignInResultKind.uncertain,
        );
        expect((await runner.submit(req)).kind, SignInResultKind.blocked);
      }
      rows = [
        {'id': 2, 'signStatus': 1, 'signStatusName': '已签到'},
      ];
      final confirmed = await runner.queryUncertain(activityId: 1, signId: 2);
      expect(confirmed.kind, SignInResultKind.recordObserved);
      expect(confirmed.message, '查询到相同编号的已签到记录，本次提交结果仍需核实。');
      expect(
        container.read(activitySignInProvider)[('open', 1, 2)],
        SignInResultKind.uncertain,
      );
      expect((await runner.submit(req)).kind, SignInResultKind.blocked);
      expect(writes, 1);
      expect(reads, 7);
    },
  );
  test(
    'late read after logout cannot change the original uncertain state',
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
      client.dio.httpClientAdapter = StubAdapter((request) {
        if (request.path == ApiEndpoints.signInSave) {
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          );
        }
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
      final runner = container.read(activitySignInProvider.notifier);
      expect(
        (await runner.submit(
          LocationSignInRequest.radar(
            activityId: 1,
            signId: 2,
            location: SignInLocation.gcj02(29, 106),
          ),
        )).kind,
        SignInResultKind.uncertain,
      );
      final query = runner.queryUncertain(activityId: 1, signId: 2);
      await started.future;
      expect(
        (await runner.queryUncertain(activityId: 1, signId: 2)).kind,
        SignInResultKind.blocked,
      );
      container.read(authProvider.notifier).invalidateSession('token');
      reply.complete(
        jsonResponse({
          'code': 0,
          'data': [
            {'id': 2, 'signStatus': 1},
          ],
        }),
      );
      expect((await query).kind, SignInResultKind.blocked);
      expect(
        container.read(activitySignInProvider)[('open', 1, 2)],
        SignInResultKind.uncertain,
      );
    },
  );
}
