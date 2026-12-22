import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/constants/app_constants.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/security/jwt_claims.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';

import 'support/stub_adapter.dart';

String makeJwt(Map<String, dynamic> payload) {
  final encoded = base64Url
      .encode(utf8.encode(jsonEncode(payload)))
      .replaceAll('=', '');
  return 'eyJhbGciOiJub25lIn0.$encoded.signature';
}

ResponseBody accountResponse(String openId) => jsonResponse({
  'code': 0,
  'data': {'id': 1, 'userId': 1001, 'openId': openId},
});

class FailingStorage extends TokenStorage {
  FailingStorage() : super(const FlutterSecureStorage());
  @override
  Future<void> saveToken({
    required String jwtToken,
    required String openId,
    required String littleOpenId,
    String password = '',
    String? courseToken,
  }) async {
    throw PlatformException(code: 'storage_unavailable');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TokenStorage storage;
  late Dio dio;
  late AuthRepository repository;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    storage = const TokenStorage(FlutterSecureStorage());
    dio = Dio(BaseOptions(baseUrl: AppConstants.apiBaseUrl));
    repository = AuthRepository(dio, storage);
  });
  tearDown(() => dio.close(force: true));

  test('successful login posts trimmed identifiers and persists the complete session', () async {
    dio.httpClientAdapter = StubAdapter((request) {
      if (request.method == 'GET') {
        expect(request.path, ApiEndpoints.userInfo);
        expect(request.headers['Authorization'], 'Bearer test-jwt');
        return accountResponse('test-open');
      }
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        '${AppConstants.apiBaseUrl}${AppConstants.loginPath}',
      );
      expect(request.data, {
        'openId': 'test-open',
        'littleOpenId': 'test-little',
      });
      expect(request.extra['requiresAuth'], false);
      return jsonResponse({'code': 0, 'message': '成功', 'data': 'test-jwt'});
    });
    final result = await repository.login(
      openId: ' test-open ',
      littleOpenId: ' test-little ',
    );
    expect(result, isA<Success<VerifiedLogin>>());
    final login = (result as Success<VerifiedLogin>).data;
    expect(login.session.jwtToken, 'test-jwt');
    expect(login.user.openId, 'test-open');
    expect(login.user.userId, 1001);
    expect(await storage.getToken(), 'test-jwt');
    expect((await storage.getSession())?.openId, 'test-open');
    expect((await storage.getSession())?.littleOpenId, 'test-little');
    await repository.logout();
    expect(await storage.getSession(), isNull);
    expect((await storage.getSavedLoginIdentity())?.openId, 'test-open');
    expect(
      (await storage.getSavedLoginIdentity())?.littleOpenId,
      'test-little',
    );
  });

  for (final littleOpenId in ['', ' \t ']) {
    test(
      'OpenId-only login persists and restores with littleOpenId=$littleOpenId',
      () async {
        dio.httpClientAdapter = StubAdapter((request) {
          if (request.method == 'GET') {
            expect(request.headers['Authorization'], 'Bearer test-jwt');
            return accountResponse('test-open');
          }
          expect(request.data, {'openId': 'test-open', 'littleOpenId': ''});
          return jsonResponse({'code': 0, 'data': 'test-jwt'});
        });

        final result = await repository.login(
          openId: ' test-open ',
          littleOpenId: littleOpenId,
        );

        expect(result, isA<Success<VerifiedLogin>>());
        expect((await repository.restoreSession())?.openId, 'test-open');
        expect((await repository.restoreSession())?.littleOpenId, '');
        await repository.logout();
        expect(await storage.getToken(), isNull);
        final identity = await repository.restoreSavedLoginIdentity();
        expect(identity?.openId, 'test-open');
        expect(identity?.littleOpenId, '');
      },
    );
  }

  test('business rejection keeps server message and saves nothing', () async {
    await storage.saveToken(
      jwtToken: 'old-token',
      openId: 'old-open',
      littleOpenId: 'old-little',
    );
    await storage.clearToken();
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({'code': 1001, 'message': '标识无效', 'data': null}),
    );
    final result = await repository.login(openId: 'x', littleOpenId: '');
    expect((result as Failure<VerifiedLogin>).exception.message, '标识无效');
    expect(await storage.getToken(), isNull);
    expect((await storage.getSavedLoginIdentity())?.openId, 'old-open');
    expect((await storage.getSavedLoginIdentity())?.littleOpenId, 'old-little');
  });

  test('a later successful account replaces the remembered identity', () async {
    await storage.saveToken(
      jwtToken: 'old-token',
      openId: 'old-open',
      littleOpenId: 'old-little',
    );
    await storage.clearToken();
    dio.httpClientAdapter = StubAdapter(
      (request) => request.method == 'GET'
          ? accountResponse('new-open')
          : jsonResponse({'code': 0, 'message': '成功', 'data': 'new-token'}),
    );

    await repository.login(openId: 'new-open', littleOpenId: 'new-little');
    await repository.logout();

    final identity = await repository.restoreSavedLoginIdentity();
    expect(identity?.openId, 'new-open');
    expect(identity?.littleOpenId, 'new-little');
  });

  for (final payload in [
    {'code': 0, 'message': '成功', 'data': ''},
    {'code': 0, 'message': '成功', 'data': null},
    {'code': '0', 'message': '成功', 'data': 'test-jwt'},
  ]) {
    test('invalid success response is not persisted: $payload', () async {
      dio.httpClientAdapter = StubAdapter((_) => jsonResponse(payload));
      expect(
        await repository.login(openId: 'x', littleOpenId: 'y'),
        isA<Failure<VerifiedLogin>>(),
      );
      expect(await storage.getToken(), isNull);
    });
  }

  test('timeout maps to a friendly failure', () async {
    dio.httpClientAdapter = StubAdapter(
      (request) => throw DioException(
        requestOptions: request,
        type: DioExceptionType.connectionTimeout,
      ),
    );
    final result = await repository.login(openId: 'x', littleOpenId: 'y');
    expect((result as Failure<VerifiedLogin>).exception.message, contains('超时'));
  });

  test('secure storage failure cannot produce a successful login', () async {
    dio.httpClientAdapter = StubAdapter(
      (request) => request.method == 'GET'
          ? accountResponse('x')
          : jsonResponse({'code': 0, 'data': 'test-jwt'}),
    );
    final result = await AuthRepository(
      dio,
      FailingStorage(),
    ).login(openId: 'x', littleOpenId: 'y');
    expect((result as Failure<VerifiedLogin>).exception.message, contains('保存'));
  });

  test('blank input never reaches the network', () async {
    dio.httpClientAdapter = StubAdapter(
      (_) => throw StateError('Network must not be used'),
    );
    expect(
      await repository.login(openId: ' ', littleOpenId: 'y'),
      isA<Failure<VerifiedLogin>>(),
    );
  });

  for (final data in [
    null,
    '',
    <String, dynamic>{},
    {'id': 1, 'userId': 2, 'openId': 'previous-account'},
    {'id': 1, 'userId': 2, 'openId': 'x', 'classId': ''},
    {'id': 1, 'openId': 'x'},
  ]) {
    test(
      'an issued token with invalid account data is never saved: $data',
      () async {
        await storage.saveToken(
          jwtToken: 'previous-token',
          openId: 'previous-account',
          littleOpenId: 'previous-little',
        );
        await storage.clearToken();
        dio.httpClientAdapter = StubAdapter(
          (request) => request.method == 'GET'
              ? jsonResponse({'code': 0, 'data': data})
              : jsonResponse({'code': 0, 'data': 'new-token'}),
        );

        final result = await repository.login(openId: 'x', littleOpenId: '');

        expect(
          (result as Failure<VerifiedLogin>).exception.message,
          contains('账号信息异常'),
        );
        expect(await storage.getToken(), isNull);
        expect(
          (await storage.getSavedLoginIdentity())?.openId,
          'previous-account',
        );
      },
    );
  }

  test(
    'verification uses the new token even when an old session exists',
    () async {
      await storage.saveToken(
        jwtToken: 'old-token',
        openId: 'old-open',
        littleOpenId: 'old-little',
      );
      final client = DioClient(storage);
      addTearDown(client.close);
      client.dio.httpClientAdapter = StubAdapter((request) {
        if (request.method == 'POST') {
          expect(request.headers['Authorization'], isNull);
          return jsonResponse({'code': 0, 'data': 'new-token'});
        }
        expect(request.headers['Authorization'], 'Bearer new-token');
        return accountResponse('new-open');
      });
      expect(
        await AuthRepository(
          client.dio,
          storage,
        ).login(openId: 'new-open', littleOpenId: 'new-little'),
        isA<Success<VerifiedLogin>>(),
      );
      expect(await storage.getToken(), 'new-token');
    },
  );

  test(
    'account verification preserves business errors without saving the token',
    () async {
      dio.httpClientAdapter = StubAdapter(
        (request) => request.method == 'GET'
            ? jsonResponse({'code': 4001, 'message': '请重新登录'})
            : jsonResponse({'code': 0, 'data': 'new-token'}),
      );
      final result = await repository.login(openId: 'x', littleOpenId: 'y');
      expect((result as Failure<VerifiedLogin>).exception.message, '请重新登录');
      expect(result.exception.code, 4001);
      expect(await storage.getSession(), isNull);
    },
  );

  test(
    'verification network failure cannot authenticate an issued token',
    () async {
      dio.httpClientAdapter = StubAdapter((request) {
        if (request.method == 'GET') {
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          );
        }
        return jsonResponse({'code': 0, 'data': 'new-token'});
      });
      final result = await repository.login(openId: 'x', littleOpenId: 'y');
      expect(
        (result as Failure<VerifiedLogin>).exception.message,
        contains('超时'),
      );
      expect(await storage.getSession(), isNull);
    },
  );

  test('expired JWT is cleared during session restoration', () async {
    await storage.saveToken(
      jwtToken: 'eyJhbGciOiJub25lIn0.eyJleHAiOjF9.signature',
      openId: 'x',
      littleOpenId: 'y',
    );
    expect(await repository.restoreSession(), isNull);
    expect(await storage.getSession(), isNull);
  });

  test('JwtClaims extracts openId and integer userId safely', () {
    final nestedToken = makeJwt({
      'auth': {'openId': ' test-open ', 'userId': 1001},
    });
    expect(JwtClaims.openId(nestedToken), 'test-open');
    expect(JwtClaims.userId(nestedToken), 1001);

    final stringIdToken = makeJwt({
      'openId': 'top-open',
      'userId': '2002',
    });
    expect(JwtClaims.openId(stringIdToken), 'top-open');
    expect(JwtClaims.userId(stringIdToken), 2002);

    final nonIntToken = makeJwt({
      'auth': {'openId': '   ', 'userId': 12.5},
    });
    expect(JwtClaims.openId(nonIntToken), isNull);
    expect(JwtClaims.userId(nonIntToken), isNull);

    final nonNumericToken = makeJwt({
      'auth': {'userId': 'abc'},
    });
    expect(JwtClaims.userId(nonNumericToken), isNull);

    for (final invalid in [
      'invalid',
      'a.b',
      'a.!!!.c',
      'a.${base64Url.encode(utf8.encode('[]')).replaceAll('=', '')}.c',
    ]) {
      expect(JwtClaims.openId(invalid), isNull);
      expect(JwtClaims.userId(invalid), isNull);
    }
  });

  for (final profileData in [
    {'id': 1, 'userId': 1001},
    {'id': 1, 'userId': 1001, 'openId': ''},
  ]) {
    test(
      'login succeeds and populates openId when getUserInfo omits openId ($profileData)',
      () async {
        final jwt = makeJwt({
          'auth': {'openId': 'test-open', 'userId': 1001},
        });
        dio.httpClientAdapter = StubAdapter((request) {
          if (request.method == 'GET') {
            expect(request.headers['Authorization'], 'Bearer $jwt');
            return jsonResponse({'code': 0, 'data': profileData});
          }
          return jsonResponse({'code': 0, 'data': jwt});
        });

        final result = await repository.login(
          openId: ' test-open ',
          littleOpenId: '',
        );

        expect(result, isA<Success<VerifiedLogin>>());
        final login = (result as Success<VerifiedLogin>).data;
        expect(login.user.openId, 'test-open');
        expect(login.user.userId, 1001);
        expect(await storage.getToken(), jwt);
        expect((await storage.getSession())?.openId, 'test-open');
      },
    );
  }

  for (final scenario in <({String name, String token, Map<String, dynamic> data})>[
    (
      name: 'omits openId with opaque token',
      token: 'new-token',
      data: {'id': 1, 'userId': 1001},
    ),
    (
      name: 'omits openId with mismatched JWT openId',
      token: makeJwt({
        'auth': {'openId': 'other-open', 'userId': 1001},
      }),
      data: {'id': 1, 'userId': 1001},
    ),
    (
      name: 'omits openId with mismatched JWT userId',
      token: makeJwt({
        'auth': {'openId': 'test-open', 'userId': 9999},
      }),
      data: {'id': 1, 'userId': 1001},
    ),
    (
      name: 'omits openId with missing JWT userId',
      token: makeJwt({
        'auth': {'openId': 'test-open'},
      }),
      data: {'id': 1, 'userId': 1001},
    ),
    (
      name: 'includes matching openId but contradicts JWT openId',
      token: makeJwt({
        'auth': {'openId': 'other-open', 'userId': 1001},
      }),
      data: {'id': 1, 'userId': 1001, 'openId': 'test-open'},
    ),
    (
      name: 'includes matching openId but contradicts JWT userId',
      token: makeJwt({
        'auth': {'openId': 'test-open', 'userId': 9999},
      }),
      data: {'id': 1, 'userId': 1001, 'openId': 'test-open'},
    ),
    (
      name: 'omits openId and returns empty string for numeric field',
      token: makeJwt({
        'auth': {'openId': 'test-open', 'userId': 1001},
      }),
      data: {'id': 1, 'userId': 1001, 'classId': '', 'startYear': ''},
    ),
  ]) {
    test(
      'login rejects invalid identity verification (${scenario.name})',
      () async {
        await storage.saveToken(
          jwtToken: 'previous-token',
          openId: 'previous-account',
          littleOpenId: 'previous-little',
        );
        await storage.clearToken();
        dio.httpClientAdapter = StubAdapter(
          (request) => request.method == 'GET'
              ? jsonResponse({'code': 0, 'data': scenario.data})
              : jsonResponse({'code': 0, 'data': scenario.token}),
        );

        final result = await repository.login(
          openId: 'test-open',
          littleOpenId: '',
        );

        expect(
          (result as Failure<VerifiedLogin>).exception.message,
          contains('账号信息异常'),
        );
        expect(await storage.getToken(), isNull);
        expect(
          (await storage.getSavedLoginIdentity())?.openId,
          'previous-account',
        );
      },
    );
  }
}
