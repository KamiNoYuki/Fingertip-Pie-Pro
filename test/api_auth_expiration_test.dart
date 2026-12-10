import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/network/auth_interceptor.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

import 'support/stub_adapter.dart';

class _GatedTokenStorage extends TokenStorage {
  _GatedTokenStorage() : super(const FlutterSecureStorage());
  bool gate = false;
  final readStarted = Completer<void>();
  final release = Completer<void>();

  @override
  Future<String?> getToken() async {
    final token = await super.getToken();
    if (gate) {
      gate = false;
      readStarted.complete();
      await release.future;
    }
    return token;
  }
}

class _TestAuth extends Auth {
  @override
  Future<AuthSession?> build() async =>
      const AuthSession(openId: 'old', littleOpenId: '', jwtToken: 'old-token');

  void beginLogin() => state = const AsyncLoading();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> save(String token) =>
      storage.saveToken(jwtToken: token, openId: 'account', littleOpenId: '');

  for (final code in [4001, 4005, 401]) {
    final status = code == 401 ? 401 : 200;
    test(
      'authenticated $status/$code invalidates once and keeps identity',
      () async {
        await save('old-token');
        final client = DioClient(storage);
        addTearDown(client.close);
        var events = 0;
        client.unauthorized.addListener(() => events++);
        client.dio.httpClientAdapter = StubAdapter(
          (_) =>
              jsonResponse({'code': code, 'message': '需要登录'}, status: status),
        );
        if (status == 401) {
          await expectLater(
            client.dio.get('/protected'),
            throwsA(isA<DioException>()),
          );
        } else {
          final response = await client.dio.get('/protected');
          expect(response.data['code'], code);
        }
        expect(await storage.getToken(), isNull);
        expect((await storage.getSavedLoginIdentity())?.openId, 'account');
        expect(events, 1);
        expect(client.unauthorizedToken, 'old-token');
      },
    );

    test(
      'candidate token or login $status/$code cannot clear existing login',
      () async {
        await save('old-token');
        final client = DioClient(storage);
        addTearDown(client.close);
        client.dio.httpClientAdapter = StubAdapter(
          (_) => jsonResponse({'code': code}, status: status),
        );
        for (final headers in [
          <String, dynamic>{},
          {'Authorization': 'Bearer candidate'},
        ]) {
          final request = client.dio.get(
            '/candidate',
            options: Options(
              extra: {AuthInterceptor.requiresAuthKey: false},
              headers: headers,
            ),
          );
          if (status == 401) {
            await expectLater(request, throwsA(isA<DioException>()));
          } else {
            await request;
          }
        }
        expect(await storage.getToken(), 'old-token');
        expect(client.unauthorized.value, 0);
      },
    );

    test(
      'late $status/$code from old token cannot clear a newer login',
      () async {
        await save('old-token');
        final client = DioClient(storage);
        addTearDown(client.close);
        final started = Completer<void>();
        final reply = Completer<ResponseBody>();
        client.dio.httpClientAdapter = StubAdapter((request) {
          expect(request.headers['Authorization'], 'Bearer old-token');
          started.complete();
          return reply.future;
        });
        final request = client.dio.get('/old');
        final observed = request.then<Object?>(
          (response) => response,
          onError: (Object error) => error,
        );
        await started.future;
        await save('new-token');
        reply.complete(jsonResponse({'code': code}, status: status));
        await observed;
        expect(await storage.getToken(), 'new-token');
        expect(client.unauthorized.value, 0);
      },
    );
  }

  test('concurrent expiration responses only notify once', () async {
    await save('old-token');
    final client = DioClient(storage);
    addTearDown(client.close);
    final bothStarted = Completer<void>();
    final replies = Completer<void>();
    var count = 0;
    client.dio.httpClientAdapter = StubAdapter((_) async {
      if (++count == 2) bothStarted.complete();
      await replies.future;
      return jsonResponse({'code': 4005});
    });
    final requests = [client.dio.get('/one'), client.dio.get('/two')];
    await bothStarted.future;
    replies.complete();
    await Future.wait(requests);
    expect(client.unauthorized.value, 1);
    expect(await storage.getToken(), isNull);
  });

  test(
    'conditional deletion and a new login write cannot interleave',
    () async {
      final gated = _GatedTokenStorage();
      await gated.saveToken(
        jwtToken: 'old-token',
        openId: 'old',
        littleOpenId: '',
      );
      gated.gate = true;
      final invalidate = gated.clearTokenIfMatches('old-token');
      await gated.readStarted.future;
      final login = gated.saveToken(
        jwtToken: 'new-token',
        openId: 'new',
        littleOpenId: '',
      );
      gated.release.complete();
      expect(await invalidate, isTrue);
      await login;
      expect(await gated.getToken(), 'new-token');
      expect((await gated.getSavedLoginIdentity())?.openId, 'new');
    },
  );

  test('normal business responses do not end a session', () async {
    await save('old-token');
    final client = DioClient(storage);
    addTearDown(client.close);
    for (final code in [0, 1001, 100500, null]) {
      client.dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': code}),
      );
      await client.dio.get('/protected');
    }
    expect(await storage.getToken(), 'old-token');
    expect(client.unauthorized.value, 0);
  });

  test(
    'a rejected session cannot replace a newer or in-flight auth state',
    () async {
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(_TestAuth.new)],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      final auth = container.read(authProvider.notifier) as _TestAuth;
      auth.invalidateSession('another-token');
      expect(container.read(authProvider).requireValue?.jwtToken, 'old-token');
      auth.beginLogin();
      auth.invalidateSession('old-token');
      expect(container.read(authProvider).isLoading, isTrue);
    },
  );
}
