import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/app_config.dart';
import 'package:fingertip_pie/core/network/activity_server_clock.dart';

import '../../support/stub_adapter.dart';

void main() {
  test('only activity response Date updates the mini-app QR offset', () async {
    var now = DateTime.utc(2026, 11, 7, 12).millisecondsSinceEpoch;
    final clock = ActivityServerClock(nowMs: () => now);
    final dio = Dio()..interceptors.add(clock);
    var date = 'Sat, 07 Nov 2026 12:00:05 GMT';
    dio.httpClientAdapter = StubAdapter(
      (_) => ResponseBody.fromString(
        '{}',
        200,
        headers: {
          'date': [date],
          Headers.contentTypeHeader: ['application/json'],
        },
      ),
    );
    final activityTestUrl = '${AppConfig.activityApiBaseUrl}/test';
    expect(clock.offsetMs, 0);
    expect(clock.hasSample, isFalse);
    await dio.get('https://other.example/test');
    expect(clock.hasSample, isFalse);
    await dio.get(activityTestUrl);
    expect(clock.offsetMs, 5000);
    expect(clock.hasSample, isTrue);
    now += 500;
    await dio.get(activityTestUrl);
    expect(clock.offsetMs, 5000);
    now += 1000;
    await dio.get(activityTestUrl);
    expect(clock.offsetMs, 3500);
    date = 'not a date';
    await dio.get(activityTestUrl);
    expect(clock.offsetMs, 3500);
    dio.close();
  });
}
