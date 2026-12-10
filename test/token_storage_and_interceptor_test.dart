import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/network/auth_interceptor.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('damaged saved session is removed and returns logged out', () async {
    FlutterSecureStorage.setMockInitialValues({
      TokenStorage.sessionKey: '{broken',
    });
    expect(await storage.getSession(), isNull);
    expect(
      await const FlutterSecureStorage().read(key: TokenStorage.sessionKey),
      isNull,
    );
  });

  test('stable storage keys preserve login data when the data container is retained', () async {
    expect(TokenStorage.sessionKey, 'zhijianpai.auth.session.v1');
    expect(TokenStorage.savedIdentityKey, 'zhijianpai.auth.last_identity.v1');
    FlutterSecureStorage.setMockInitialValues({
      TokenStorage.sessionKey:
          '{"openId":"A","littleOpenId":"B","jwtToken":"test-jwt"}',
      TokenStorage.savedIdentityKey: '{"openId":"A","littleOpenId":"B"}',
    });

    final session = await storage.getSession();
    final identity = await storage.getSavedLoginIdentity();

    expect(session?.jwtToken, 'test-jwt');
    expect(session?.openId, 'A');
    expect(session?.littleOpenId, 'B');
    expect(identity?.openId, 'A');
    expect(identity?.littleOpenId, 'B');
  });

  test('clearing a session keeps the last successful identity', () async {
    await storage.saveToken(
      jwtToken: 'test-token',
      openId: 'last-open',
      littleOpenId: 'last-little',
    );

    await storage.clearToken();

    expect(await storage.getSession(), isNull);
    final identity = await storage.getSavedLoginIdentity();
    expect(identity?.openId, 'last-open');
    expect(identity?.littleOpenId, 'last-little');
  });

  test('damaged saved identity is removed without affecting login', () async {
    FlutterSecureStorage.setMockInitialValues({
      TokenStorage.savedIdentityKey: '{broken',
    });

    expect(await storage.getSavedLoginIdentity(), isNull);
    expect(
      await const FlutterSecureStorage().read(
        key: TokenStorage.savedIdentityKey,
      ),
      isNull,
    );
  });

  test('interceptor reads current token on each call, skips login, and respects logout', () async {
    final client = DioClient(storage);
    addTearDown(client.close);
    final headers = <String?>[];
    client.dio.httpClientAdapter = StubAdapter((request) {
      headers.add(request.headers['Authorization'] as String?);
      expect(request.headers['user-sign'], isA<String>());
      return jsonResponse({'ok': true});
    });
    await client.dio.get('/test');
    await storage.saveToken(
      jwtToken: 'test-token-1',
      openId: 'x',
      littleOpenId: 'y',
    );
    await client.dio.get('/test');
    await client.dio.post(
      '/login',
      options: Options(extra: {AuthInterceptor.requiresAuthKey: false}),
    );
    await storage.saveToken(
      jwtToken: 'test-token-2',
      openId: 'x',
      littleOpenId: 'y',
    );
    await client.dio.get('/test');
    await storage.clearToken();
    await client.dio.get('/test');
    expect(headers, [
      null,
      'Bearer test-token-1',
      null,
      'Bearer test-token-2',
      null,
    ]);
  });
  test(
    'a 401 clears the saved session and broadcasts one unauthorized event',
    () async {
      await storage.saveToken(
        jwtToken: 'expired',
        openId: 'x',
        littleOpenId: 'y',
      );
      final client = DioClient(storage);
      addTearDown(client.close);
      var unauthorizedEvents = 0;
      client.unauthorized.addListener(() => unauthorizedEvents++);
      client.dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 401, 'message': '令牌过期'}, status: 401),
      );
      await expectLater(
        client.dio.get('/protected'),
        throwsA(isA<DioException>()),
      );
      expect(await storage.getSession(), isNull);
      expect(unauthorizedEvents, 1);
    },
  );
}
