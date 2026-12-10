import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';

import 'support/stub_adapter.dart';

void main() {
  test(
    'uses current school and endpoint-specific filter with pagination',
    () async {
      final dio = Dio();
      dio.httpClientAdapter = StubAdapter((request) {
        expect(request.path, ApiEndpoints.pendingSignOut);
        expect(request.data, {
          'size': 10,
          'current': 2,
          'buttonStatus': 3,
          'schoolId': 6,
        });
        return jsonResponse({
          'code': 0,
          'data': {
            'total': 12,
            'records': [
              {'id': 5, 'name': '活动', 'isOrganized': false},
              {'id': 6, 'name': '组织活动', 'isOrganized': true},
            ],
          },
        });
      });
      final result = await ActivityRepository(dio)
          .fetchPendingSignOut(schoolId: 6, buttonStatus: 3, current: 2);
      expect(result, isA<Success<PendingSignOutPage>>());
      final page = (result as Success<PendingSignOutPage>).data;
      expect(page.total, 12);
      expect(page.rawCount, 2);
      expect(page.records.map((e) => e.isOrganized), [false, true]);
      dio.close();
    },
  );
  test('empty, malformed and business failures stay distinct', () async {
    final dio = Dio();
    final repo = ActivityRepository(dio);
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({
        'code': 0,
        'data': {'total': 0, 'records': []},
      }),
    );
    expect(
      (await repo.fetchPendingSignOut(
        schoolId: 6,
        buttonStatus: 2,
        current: 1,
      ) as Success<PendingSignOutPage>).data.records,
      isEmpty,
    );
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({
        'code': 0,
        'data': {
          'total': 1,
          'records': [{}],
        },
      }),
    );
    expect(
      await repo.fetchPendingSignOut(schoolId: 6, buttonStatus: 2, current: 1),
      isA<Failure>(),
    );
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({'code': 99, 'message': '失败'}),
    );
    final result = await repo.fetchPendingSignOut(
      schoolId: 6,
      buttonStatus: 2,
      current: 1,
    );
    expect((result as Failure).exception.code, 99);
    expect(
      await repo.fetchPendingSignOut(schoolId: 6, buttonStatus: 1, current: 1),
      isA<Failure>(),
    );
    dio.close();
  });
}
