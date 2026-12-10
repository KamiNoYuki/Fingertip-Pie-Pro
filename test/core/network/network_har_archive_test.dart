import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/core/network/inspector/network_har_archive.dart';
import 'package:fingertip_pie/core/network/inspector/network_inspector_store.dart';
import 'package:fingertip_pie/core/network/inspector/network_request_record.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'archives complete responses after the visible list evicts requests',
    () {
      final snapshots = <NetworkRequestRecord>[];
      final store = NetworkInspectorStore(
        maxRecords: 1,
        maxPayloadBytes: null,
        onRecord: snapshots.add,
      );
      addTearDown(store.dispose);
      final first = RequestOptions(
        baseUrl: 'https://example.com',
        path: '/sign',
        queryParameters: {'page': '1', 'openId': 'private'},
        headers: {'Authorization': 'Bearer example-token'},
      );
      store.begin(first);
      store.begin(
        RequestOptions(baseUrl: 'https://example.com', path: '/other'),
      );
      final largeResponse = 'x' * 70000;
      store.complete(
        Response<dynamic>(
          requestOptions: first,
          statusCode: 200,
          data: {'description': largeResponse, 'phone': 'private'},
          headers: Headers.fromMap({
            'content-type': ['application/json'],
          }),
        ),
      );

      expect(store.records.single.path, '/other');
      final record = snapshots.last;
      expect(record.status, NetworkRequestStatus.success);
      expect(record.responseBody.truncated, isFalse);
      final har = harForRecord(record);
      final log = har['log'] as Map<String, Object?>;
      final entry = (log['entries'] as List).single as Map<String, Object?>;
      final request = entry['request'] as Map<String, Object?>;
      final response = entry['response'] as Map<String, Object?>;
      expect(request['url'], contains('openId=%2A%2A%2A%2A%2A%2A'));
      expect(
        request['headers'],
        [{'name': 'Authorization', 'value': 'Bearer example-token'}],
      );
      expect(response['status'], 200);
      final content = response['content'] as Map<String, Object?>;
      expect(jsonDecode(content['text'] as String), {
        'description': largeResponse,
        'phone': '******',
      });
    },
  );

  test(
    'writes pending and final HAR in order even after a write error',
    () async {
      const channel = MethodChannel('test/network-har');
      final calls = <Map<Object?, Object?>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.arguments as Map<Object?, Object?>);
            if (calls.length == 1) throw PlatformException(code: 'disk_full');
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final archive = NetworkHarArchive(channel: channel);
      final store = NetworkInspectorStore(onRecord: archive.record);
      addTearDown(store.dispose);
      final options = RequestOptions(baseUrl: 'https://example.com', path: '/');
      store.begin(options);
      store.fail(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );
      await archive.pending;
      expect(calls, hasLength(2));
      expect(calls.first['id'], calls.last['id']);
      final har =
          jsonDecode(calls.last['content'] as String) as Map<String, dynamic>;
      expect(har['log']['entries'][0]['_inspector']['status'], 'networkError');
    },
  );
}
