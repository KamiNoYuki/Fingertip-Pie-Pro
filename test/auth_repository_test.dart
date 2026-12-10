import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/constants/app_constants.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';

import 'support/stub_adapter.dart';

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
}
