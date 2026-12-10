import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/auth_interceptor.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_out.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final request = SignOutLocationRequest(
    activityId: 123,
    signId: 456,
    location: SignInLocation.gcj02(29, 106),
  );
  test('pre-check sends the documented fields and session guard', () async {
    final dio = Dio();
    bool guard(String? token) => token == 'session';
    dio.httpClientAdapter = StubAdapter((options) {
      expect(options.method, 'POST');
      expect(options.path, ApiEndpoints.signOutBefore);
      expect(options.data, request.toJson());
      expect(options.extra[AuthInterceptor.tokenGuardKey], same(guard));
      return jsonResponse({'code': 0, 'data': true});
    });
    final result = await ActivityRepository(dio)
        .checkSignOutLocation(request, tokenGuard: guard);
    expect((result as Success<SignOutLocationCheck>).data.mayContinue, isTrue);
    dio.close();
  });
  test('a changed session is blocked before sending', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'new-token',
      openId: 'new',
      littleOpenId: '',
    );
    final client = DioClient(storage);
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({'code': 0, 'data': true});
    });
    final result = await ActivityRepository(client.dio).checkSignOutLocation(
      request,
      tokenGuard: (token) => token == 'old-token',
    );
    expect(result, isA<Failure>());
    expect(calls, 0);
    client.close();
  });
  test(
    'pre-check respects mini app JSON truthiness without claiming sign-out',
    () {
      for (final value in [null, false, 0, '']) {
        expect(SignOutLocationCheck.fromJsonValue(value).mayContinue, isFalse);
      }
      for (final value in [true, 1, '0', <Object>[], <String, Object>{}]) {
        expect(SignOutLocationCheck.fromJsonValue(value).mayContinue, isTrue);
      }
      expect(
        () => SignOutLocationCheck.fromJsonValue(Object()),
        throwsFormatException,
      );
      expect(
        () => SignOutLocationRequest(
          activityId: 0,
          signId: 1,
          location: request.location,
        ),
        throwsArgumentError,
      );
    },
  );
  test(
    'business errors, missing data, and network failures do not pass',
    () async {
      final dio = Dio();
      final repo = ActivityRepository(dio);
      Future<ApiResult<SignOutLocationCheck>> run() =>
          repo.checkSignOutLocation(request, tokenGuard: (_) => true);
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 0, 'data': false, 'message': '位置不符'}),
      );
      final rejected = (await run() as Success<SignOutLocationCheck>).data;
      expect(rejected.mayContinue, isFalse);
      expect(rejected.message, '位置不符');
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 123, 'message': '失败'}),
      );
      expect((await run() as Failure).exception.code, 123);
      dio.httpClientAdapter = StubAdapter((_) => jsonResponse({'code': 0}));
      expect(await run(), isA<Failure>());
      dio.httpClientAdapter = StubAdapter(
        (options) => throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(await run(), isA<Failure>());
      dio.close();
    },
  );
}
