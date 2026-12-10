import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/inspector/network_inspector_store.dart';
import 'package:fingertip_pie/core/network/inspector/network_request_record.dart';
import 'package:fingertip_pie/core/network/interceptors/network_inspector_interceptor.dart';
import 'package:fingertip_pie/features/network_inspector/presentation/providers/network_inspector_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../support/stub_adapter.dart';

void main() {
  group('NetworkInspectorInterceptor', () {
    test(
      'captures a complete lifecycle without changing request data',
      () async {
        final store = NetworkInspectorStore();
        addTearDown(store.dispose);
        final dio = Dio(BaseOptions(baseUrl: 'https://example.com'));
        dio.interceptors.add(NetworkInspectorInterceptor(store));
        late RequestOptions sent;
        dio.httpClientAdapter = StubAdapter((request) {
          sent = request;
          return jsonResponse({
            'code': 0,
            'data': 'header.payload.signature',
            'phone': '13800138000',
          });
        });

        await dio.post<Map<String, dynamic>>(
          ApiEndpoints.login,
          queryParameters: {'openId': 'query-open-id', 'page': 1},
          data: {'password': 'plain-password', 'name': 'tester'},
          options: Options(
            headers: {
              'Authorization': 'Bearer header123.payload123.signature123',
              'user-sign': 'real-sign',
              'device-info': '123456789012342*Phone-X*8.0.80*Android 12',
              'cookie': 'session=private',
            },
          ),
        );

        expect(
          sent.headers['Authorization'],
          'Bearer header123.payload123.signature123',
        );
        expect(
          (sent.data as Map<String, dynamic>)['password'],
          'plain-password',
        );
        final record = store.records.single;
        expect(record.status, NetworkRequestStatus.success);
        expect(record.statusCode, 200);
        expect(record.success, isTrue);
        expect(record.completedAt, isNotNull);
        expect(record.duration, isNotNull);
        expect(
          record.requestHeaders['Authorization'],
          'Bearer header123.payload123.signature123',
        );
        expect(record.requestHeaders['user-sign'], 'real-sign');
        expect(
          record.requestHeaders['device-info'],
          '123456789012342*Phone-X*8.0.80*Android 12',
        );
        expect(record.requestHeaders['cookie'], '******');
        expect(record.queryParameters['openId'], '******');
        expect(record.url, isNot(contains('query-open-id')));
        expect(record.url, contains('openId=%2A%2A%2A%2A%2A%2A'));
        expect(jsonDecode(record.requestBody.content), {
          'password': '******',
          'name': 'tester',
        });
        expect(jsonDecode(record.responseBody.content), {
          'code': 0,
          'data': '******',
          'phone': '******',
        });
        expect(
          record.responseHeaders['content-type'],
          contains('application/json'),
        );
      },
    );

    test('records HTTP failures with response details', () async {
      final store = NetworkInspectorStore();
      addTearDown(store.dispose);
      final dio = Dio(BaseOptions(baseUrl: 'https://example.com'));
      dio.interceptors.add(NetworkInspectorInterceptor(store));
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'message': 'failed'}, status: 500),
      );

      await expectLater(
        dio.get<void>('/failure'),
        throwsA(isA<DioException>()),
      );

      final record = store.records.single;
      expect(record.status, NetworkRequestStatus.httpError);
      expect(record.statusCode, 500);
      expect(record.success, isFalse);
      expect(record.responseBody.content, contains('failed'));
      expect(record.errorType, DioExceptionType.badResponse.name);
    });
  });

  group('NetworkInspectorStore', () {
    test('reveals only the selected header names regardless of case', () {
      final store = NetworkInspectorStore();
      addTearDown(store.dispose);
      final options = RequestOptions(
        baseUrl: 'https://example.com',
        path: '/headers',
        headers: {
          'AUTHORIZATION': 'raw-course-token',
          'User-Sign': 'signature-value',
          'Device-Info': 'device-value',
          'proxy-authorization': 'Bearer private',
        },
        queryParameters: {'authorization': 'private-query'},
        data: {'authorization': 'private-body'},
      );
      store.begin(options);
      store.complete(
        Response<dynamic>(
          requestOptions: options,
          statusCode: 200,
          headers: Headers.fromMap({
            'Authorization': ['Bearer header123.payload123.signature123'],
            'Set-Cookie': ['session=private'],
          }),
        ),
      );

      final record = store.records.single;
      expect(record.requestHeaders['AUTHORIZATION'], 'raw-course-token');
      expect(record.requestHeaders['User-Sign'], 'signature-value');
      expect(record.requestHeaders['Device-Info'], 'device-value');
      expect(record.requestHeaders['proxy-authorization'], '******');
      expect(record.queryParameters['authorization'], '******');
      expect(jsonDecode(record.requestBody.content)['authorization'], '******');
      expect(
        record.responseHeaders['Authorization'],
        'Bearer header123.payload123.signature123',
      );
      expect(record.responseHeaders['Set-Cookie'], '******');
    });

    test('keeps only the newest records and clears independently', () {
      final store = NetworkInspectorStore(maxRecords: 2);
      addTearDown(store.dispose);

      for (var index = 0; index < 3; index++) {
        store.begin(
          RequestOptions(
            baseUrl: 'https://example.com',
            path: '/request/$index',
          ),
        );
      }

      expect(store.records.map((record) => record.path), [
        '/request/1',
        '/request/2',
      ]);
      store.clear();
      expect(store.records, isEmpty);
    });

    test('truncates large payloads', () {
      final store = NetworkInspectorStore(maxPayloadBytes: 16);
      addTearDown(store.dispose);

      store.begin(
        RequestOptions(
          baseUrl: 'https://example.com',
          path: '/large',
          data: {'content': 'abcdefghijklmnopqrstuvwxyz'},
        ),
      );

      expect(store.records.single.requestBody.truncated, isTrue);
      expect(
        utf8.encode(store.records.single.requestBody.content).length,
        lessThanOrEqualTo(16),
      );
    });

    test('classifies timeout cancellation parsing and connection errors', () {
      final store = NetworkInspectorStore();
      addTearDown(store.dispose);
      final cases = <DioExceptionType, NetworkRequestStatus>{
        DioExceptionType.connectionTimeout: NetworkRequestStatus.timeout,
        DioExceptionType.cancel: NetworkRequestStatus.cancelled,
        DioExceptionType.connectionError: NetworkRequestStatus.networkError,
        DioExceptionType.unknown: NetworkRequestStatus.parseError,
      };

      for (final entry in cases.entries) {
        final options = RequestOptions(
          baseUrl: 'https://example.com',
          path: '/${entry.key.name}',
        );
        store.begin(options);
        store.fail(
          DioException(
            requestOptions: options,
            type: entry.key,
            error: entry.key == DioExceptionType.unknown
                ? const FormatException('invalid JSON')
                : null,
          ),
        );
        expect(store.records.last.status, entry.value);
      }
    });

    test('correlates rapid requests by unique request ID', () {
      final store = NetworkInspectorStore(maxRecords: 30);
      addTearDown(store.dispose);
      final options = List.generate(
        20,
        (index) => RequestOptions(
          baseUrl: 'https://example.com',
          path: '/concurrent/$index',
        ),
      );

      for (final request in options) {
        store.begin(request);
      }
      for (final request in options.reversed) {
        store.complete(
          Response<dynamic>(
            requestOptions: request,
            statusCode: 200,
            data: 'ok',
          ),
        );
      }

      expect(store.records.map((record) => record.id).toSet(), hasLength(20));
      expect(
        store.records.every(
          (record) => record.status == NetworkRequestStatus.success,
        ),
        isTrue,
      );
    });
  });

  test('Riverpod notifier filters records locally', () {
    final store = NetworkInspectorStore();
    addTearDown(store.dispose);
    final container = ProviderContainer(
      overrides: [networkInspectorStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    container.read(networkInspectorProvider);
    final getOptions = RequestOptions(
      baseUrl: 'https://example.com',
      path: '/users',
      method: 'GET',
    );
    store.begin(getOptions);
    store.complete(
      Response<dynamic>(
        requestOptions: getOptions,
        statusCode: 200,
        data: {'ok': true},
      ),
    );
    store.begin(
      RequestOptions(
        baseUrl: 'https://example.com',
        path: '/activities',
        method: 'POST',
      ),
    );

    final notifier = container.read(networkInspectorProvider.notifier);
    expect(container.read(networkInspectorProvider).records, hasLength(2));
    notifier.setSearchQuery('users');
    expect(
      container.read(networkInspectorProvider).records.single.path,
      '/users',
    );
    notifier.setSearchQuery('');
    notifier.setMethod('POST');
    expect(
      container.read(networkInspectorProvider).records.single.path,
      '/activities',
    );
    notifier.setMethod(null);
    notifier.setStatusFilter(NetworkStatusFilter.success);
    expect(
      container.read(networkInspectorProvider).records.single.path,
      '/users',
    );
  });
}
