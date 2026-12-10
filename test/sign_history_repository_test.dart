import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/features/activity/data/repositories/sign_history_repository.dart';

import 'support/stub_adapter.dart';

void main() {
  test('history sends page and parses personal batch counts', () async {
    final dio = Dio();
    dio.httpClientAdapter = StubAdapter((request) {
      expect(request.path, ApiEndpoints.signHistoryPage);
      expect(request.data, {'current': 2, 'size': 10});
      return jsonResponse({
        'code': 0,
        'data': {
          'total': 11,
          'records': [
            {
              'activityId': 12,
              'name': '活动',
              'signedNumber': 2,
              'signNumber': 3,
              'signOutNumber': 1,
            },
          ],
        },
      });
    });
    final records = await SignHistoryRepository(dio).history(2);
    expect(records.records.single.activityId, 12);
    expect(records.records.single.signedNumber, 2);
    expect(records.records.single.signNumber, 3);
    expect(records.records.single.signOutNumber, 1);
    expect(records.total, 11);
    dio.close();
  });
  test('history ignores missing, malformed or inconsistent total', () async {
    final dio = Dio();
    final repository = SignHistoryRepository(dio);
    for (final total in [null, -1, '10', 10]) {
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {
            'records': [
              {'activityId': 12},
            ],
            'total': total,
          },
        }),
      );
      expect((await repository.history(2)).total, isNull);
    }
    dio.close();
  });
  test(
    'batch request uses endpoint-specific type and preserves status text',
    () async {
      final dio = Dio();
      dio.httpClientAdapter = StubAdapter((request) {
        expect(request.data, {'activityId': 12, 'type': 2});
        return jsonResponse({
          'code': 0,
          'data': [
            {'name': '签退', 'signStatus': 0, 'signStatusName': '未签退'},
          ],
        });
      });
      final items = await SignHistoryRepository(dio).batches(12, 2);
      expect(items.single.statusName, '未签退');
      dio.close();
    },
  );
  test(
    'string status is available for display without widening recovery evidence',
    () {
      final batch = SignBatch.fromJson({
        'signStatus': ' 1 ',
        'signStatusName': '',
      });
      expect(batch.displaySignStatus, 1);
      expect(batch.signStatus, isNull);
      expect(
        SignBatch.fromJson({'signStatus': 'invalid'}).displaySignStatus,
        isNull,
      );
    },
  );
  test('errors, malformed records and empty lists stay distinct', () async {
    final dio = Dio();
    final repository = SignHistoryRepository(dio);
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({'code': 3, 'message': '请求失败'}),
    );
    await expectLater(
      repository.history(1),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 3)),
    );
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({
        'code': 0,
        'data': {
          'records': [{}],
        },
      }),
    );
    await expectLater(repository.history(1), throwsA(isA<ApiException>()));
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({'code': 0, 'data': []}),
    );
    expect(await repository.batches(12, 1), isEmpty);
    dio.close();
  });
}
