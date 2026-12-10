import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/auth_interceptor.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('queries each time and returns the observed client branch and optional names', () async {
    final dio = Dio();
    var calls = 0;
    bool guard(String? token) => token == 'token';
    dio.httpClientAdapter = StubAdapter((request) {
      calls++;
      expect(request.method, 'GET');
      expect(
        request.path,
        ApiEndpoints.signAuthButtons,
      );
      expect(request.queryParameters, {'signId': 456});
      expect(request.extra[AuthInterceptor.tokenGuardKey], same(guard));
      return jsonResponse({
        'code': 0,
        'data': {
          'isAuthorization': calls == 1 ? 0 : 1,
          'buttonList': ['第一批'],
        },
      });
    });
    final repository = ActivityRepository(dio);
    final first = await repository.fetchSignAuthorization(
      456,
      tokenGuard: guard,
    ) as Success<SignAuthorizationObservation>;
    final second = await repository.fetchSignAuthorization(
      456,
      tokenGuard: guard,
    ) as Success<SignAuthorizationObservation>;
    expect(first.data.authorizedBranch, false);
    expect(second.data.authorizedBranch, true);
    expect(second.data.missingNames, ['第一批']);
    expect(() => second.data.missingNames!.add('x'), throwsUnsupportedError);
    expect(calls, 2);
    dio.close();
  });

  test(
    'truthiness follows the observed JS branch, with no fixed server enum',
    () {
      for (final value in [null, false, 0, '']) {
        expect(
          SignAuthorizationObservation.fromJson({'isAuthorization': value})
              .authorizedBranch,
          false,
        );
      }
      for (final value in [true, 1, '0', <Object>[], <String, Object>{}]) {
        expect(
          SignAuthorizationObservation.fromJson({'isAuthorization': value})
              .authorizedBranch,
          true,
        );
      }
    },
  );

  test(
    'malformed, empty, business error, timeout and invalid id do not authorize',
    () async {
      final dio = Dio();
      final repository = ActivityRepository(dio);
      var calls = 0;
      Future<ApiResult<SignAuthorizationObservation>> run() =>
          repository.fetchSignAuthorization(1, tokenGuard: (_) => true);
      for (final body in [
        <String, Object?>{},
        {'code': 0},
        {'code': 0, 'data': []},
        {'code': 0, 'data': {}},
        {
          'code': 0,
          'data': {
            'isAuthorization': true,
            'buttonList': [1],
          },
        },
        {
          'code': '0',
          'data': {'isAuthorization': true},
        },
      ]) {
        dio.httpClientAdapter = StubAdapter((_) {
          calls++;
          return jsonResponse(body);
        });
        expect(await run(), isA<Failure>());
      }
      expect(
        await repository.fetchSignAuthorization(0, tokenGuard: (_) => true),
        isA<Failure>(),
      );
      expect(calls, 6);
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 42, 'message': '失败'}),
      );
      expect((await run() as Failure).exception.code, 42);
      dio.httpClientAdapter = StubAdapter(
        (request) => throw DioException(
          requestOptions: request,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(await run(), isA<Failure>());
      dio.close();
    },
  );

  test(
    'stale credentials and cancellation never reach network adapter',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'new',
        openId: 'account',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((_) {
        calls++;
        return jsonResponse({
          'code': 0,
          'data': {'isAuthorization': true},
        });
      });
      final repo = ActivityRepository(client.dio);
      expect(
        await repo.fetchSignAuthorization(
          1,
          tokenGuard: (token) => token == 'old',
        ),
        isA<Failure>(),
      );
      final cancel = CancelToken()..cancel();
      expect(
        await repo.fetchSignAuthorization(
          1,
          tokenGuard: (token) => token == 'new',
          cancelToken: cancel,
        ),
        isA<Failure>(),
      );
      expect(calls, 0);
      client.close();
    },
  );
}
