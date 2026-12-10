import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/auth_interceptor.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/network/inspector/network_inspector_store.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'preview sends only observed route identifiers and no invented defaults',
    () {
      final preview = SignOutEvaluationRuleQuery.preview(
        activityId: 123,
        signId: 456,
      );
      expect(preview.toQueryParameters(), {'activityId': 123, 'signId': 456});
      expect(
        () => SignOutEvaluationRuleQuery.preview(activityId: 0, signId: 1),
        throwsArgumentError,
      );
    },
  );
  final query = SignOutEvaluationRuleQuery(
    activityId: 123,
    signId: 456,
    latitude: '',
    longitude: '',
    isEnrolled: 0,
    fileUrl: '',
    fileName: '',
    type: 1,
    isSignOuted: 0,
    checkOutType: 1,
  );
  test(
    'sends explicit query and preserves known and unknown rule data',
    () async {
      final dio = Dio();
      bool guard(String? token) => token == 'session';
      dio.httpClientAdapter = StubAdapter((request) {
        expect(request.method, 'GET');
        expect(
          request.path,
          ApiEndpoints.evaluateRules,
        );
        expect(request.queryParameters, {
          'activityId': 123,
          'signId': 456,
          'latitude': '',
          'longitude': '',
          'isEnrolled': 0,
          'fileUrl': '',
          'fileName': '',
          'type': 1,
          'isSignOuted': 0,
          'checkOutType': 1,
        });
        expect(request.extra[AuthInterceptor.tokenGuardKey], same(guard));
        return jsonResponse({
          'code': 0,
          'data': [
            {
              'id': 57,
              'itemName': '现场签到秩序',
              'plate': 1,
              'schoolId': 6,
              'type': 1,
            },
            {
              'id': 58,
              'itemName': '未知项目',
              'type': 99,
              'extra': {
                'values': [1, 2],
              },
            },
          ],
        });
      });
      final result = await ActivityRepository(dio)
          .fetchSignOutEvaluationRules(query, tokenGuard: guard);
      final rules = (result as Success<List<SignOutEvaluationRule>>).data;
      expect(rules.map((e) => e.type), [1, 99]);
      expect(rules.first.fields['schoolId'], 6);
      expect(rules.last.fields['extra'], {
        'values': [1, 2],
      });
      expect(() => rules.add(rules.first), throwsUnsupportedError);
      expect(() => rules.last.fields['new'] = 1, throwsUnsupportedError);
      final nested = rules.last.fields['extra'] as Map;
      expect(() => (nested['values'] as List).add(3), throwsUnsupportedError);
      dio.close();
    },
  );
  test(
    'empty rules are accepted; invalid response or a failed request is not',
    () async {
      final dio = Dio();
      final repo = ActivityRepository(dio);
      Future<ApiResult<List<SignOutEvaluationRule>>> run() =>
          repo.fetchSignOutEvaluationRules(query, tokenGuard: (_) => true);
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 0, 'data': []}),
      );
      expect(
        (await run() as Success<List<SignOutEvaluationRule>>).data,
        isEmpty,
      );
      for (final body in [
        {'code': 0},
        {'code': 0, 'data': {}},
        {
          'code': 0,
          'data': [null],
        },
        {
          'code': 0,
          'data': [
            {'id': 1, 'type': 1},
          ],
        },
        {
          'code': 0,
          'data': [
            {'id': 0, 'itemName': 'x', 'type': 1},
          ],
        },
        {'code': '0', 'data': []},
      ]) {
        dio.httpClientAdapter = StubAdapter((_) => jsonResponse(body));
        expect(await run(), isA<Failure>());
      }
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 123, 'message': '失败'}),
      );
      expect((await run() as Failure).exception.code, 123);
      dio.httpClientAdapter = StubAdapter(
        (r) => throw DioException(
          requestOptions: r,
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(await run(), isA<Failure>());
      dio.close();
    },
  );
  test('invalid ids are rejected before constructing a query', () {
    expect(
      () => SignOutEvaluationRuleQuery(
        activityId: 0,
        signId: 1,
        latitude: '',
        longitude: '',
        isEnrolled: 0,
        fileUrl: '',
        fileName: '',
        type: 1,
        isSignOuted: 0,
        checkOutType: 1,
      ),
      throwsArgumentError,
    );
  });
  test(
    'the shared auth interceptor prevents a stale session from sending',
    () async {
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
        return jsonResponse({'code': 0, 'data': []});
      });
      final result = await ActivityRepository(client.dio)
          .fetchSignOutEvaluationRules(
            query,
            tokenGuard: (token) => token == 'old-token',
          );
      expect(result, isA<Failure>());
      expect(calls, 0);
      client.close();
    },
  );
  test('a cancelled query does not reach the adapter', () async {
    final dio = Dio();
    var calls = 0;
    dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      return jsonResponse({'code': 0, 'data': []});
    });
    final cancel = CancelToken()..cancel();
    final result = await ActivityRepository(dio).fetchSignOutEvaluationRules(
      query,
      tokenGuard: (_) => true,
      cancelToken: cancel,
    );
    expect(result, isA<Failure>());
    expect(calls, 0);
    dio.close();
  });
  test(
    'coordinates in the query are redacted by the network inspector',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      final store = NetworkInspectorStore();
      final client = DioClient(storage, networkInspectorStore: store);
      client.dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 0, 'data': []}),
      );
      final withLocation = SignOutEvaluationRuleQuery(
        activityId: 123,
        signId: 456,
        latitude: '29.12345',
        longitude: '106.54321',
        isEnrolled: 0,
        fileUrl: '',
        fileName: '',
        type: 1,
        isSignOuted: 0,
        checkOutType: 1,
      );
      final result = await ActivityRepository(client.dio)
          .fetchSignOutEvaluationRules(
            withLocation,
            tokenGuard: (token) => token == 'token',
          );
      expect(result, isA<Success<List<SignOutEvaluationRule>>>());
      final record = store.records.single;
      expect(record.url, isNot(contains('29.12345')));
      expect(record.url, isNot(contains('106.54321')));
      expect(record.queryParameters['latitude'], '******');
      expect(record.queryParameters['longitude'], '******');
      client.close();
      store.dispose();
    },
  );
}
