import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';

import 'support/stub_adapter.dart';

void main() {
  test(
    'sign-out check uses the activity id and preserves missing batch names',
    () async {
      final dio = Dio();
      dio.httpClientAdapter = StubAdapter((request) {
        expect(request.method, 'GET');
        expect(
          request.path,
          ApiEndpoints.signNotInButtons,
        );
        expect(request.queryParameters, {'activityId': '123'});
        return jsonResponse({
          'code': 0,
          'data': {
            'judgeSignOut': 2,
            'buttonList': ['签到一', '签到二'],
          },
        });
      });
      final repo = ActivityRepository(dio);
      final result = await repo.checkActivitySignOut('123');
      expect((result as Success).data.missingNames, ['签到一', '签到二']);
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {'judgeSignOut': 1},
        }),
      );
      expect(
        (await repo.checkActivitySignOut('123') as Success).data.judgeSignOut,
        1,
      );
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {
            'judgeSignOut': 2,
            'buttonList': [12],
          },
        }),
      );
      expect(await repo.checkActivitySignOut('123'), isA<Failure>());
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {'buttonList': []},
        }),
      );
      expect(await repo.checkActivitySignOut('123'), isA<Failure>());
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 403, 'message': '检查失败'}),
      );
      expect(
        (await repo.checkActivitySignOut('123') as Failure).exception.code,
        403,
      );
      dio.close();
    },
  );
  test('button query keeps button status in its own endpoint domain', () async {
    final dio = Dio();
    dio.httpClientAdapter = StubAdapter((request) {
      expect(
        request.path,
        ApiEndpoints.signButtonsByActivity,
      );
      expect(request.queryParameters['activityId'], '123');
      return jsonResponse({
        'code': 0,
        'data': {
          'name': '签退',
          'buttonType': 2,
          'buttonStatus': 2,
          'handleStatus': 1,
          'missSignNum': 3,
        },
      });
    });
    final result = await ActivityRepository(dio).fetchSignButton('123');
    final data = (result as Success).data;
    expect(data.buttonType, 2);
    expect(data.handleStatus, 1);
    expect(data.missSignNum, 3);
    dio.close();
  });
  test(
    'records use signInStatus and reject malformed results and business errors',
    () async {
      final dio = Dio();
      final repository = ActivityRepository(dio);
      dio.httpClientAdapter = StubAdapter((request) {
        expect(
          request.path,
          ApiEndpoints.signMissButtons,
        );
        return jsonResponse({
          'code': 0,
          'data': {
            'buttonList': [
              {
                'buttonName': '签到',
                'signInStatus': 3,
                'signInDate': '2026/11/05',
              },
            ],
          },
        });
      });
      final result = await repository.fetchActivitySignRecords('123');
      expect((result as Success).data.single.status, 3);
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {'buttonList': []},
        }),
      );
      expect(
        (await repository.fetchActivitySignRecords('123') as Success).data,
        isEmpty,
      );
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {
            'buttonList': [null],
          },
        }),
      );
      expect(await repository.fetchActivitySignRecords('123'), isA<Failure>());
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 100, 'message': '失败'}),
      );
      expect(
        (await repository.fetchSignButton('123') as Failure).exception.code,
        100,
      );
      dio.close();
    },
  );
}
