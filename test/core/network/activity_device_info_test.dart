import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/config/app_config.dart';
import 'package:fingertip_pie/core/device/wechat_version_preference.dart';
import 'package:fingertip_pie/core/device/activity_device_info_service.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/network/inspector/network_inspector_store.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';

import '../../support/stub_adapter.dart';

// ignore: must_be_immutable
class MemoryVersions implements SharedPreferencesAsync {
  String? value;
  @override
  Future<String?> getString(String key) async => value;
  @override
  Future<void> setString(String key, String value) async {
    this.value = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  late MemoryVersions values;
  setUp(() => values = MemoryVersions());

  ActivityDeviceInfoService service() => ActivityDeviceInfoService(
    wechatVersion: WechatVersionPreference(preferences: values).read,
    timestamp: () => 1234567890123,
    random: () => 42,
    platformInfo: () async => ('Phone—X', 'Android 12'),
  );

  test('ID generation, concurrent requests, persistence and logout', () async {
    final s = service();
    final results = await Future.wait(
      List.generate(8, (_) => s.getDeviceInfo()),
    );
    expect(results.toSet(), {'123456789012342*Phone-X*8.0.80*Android 12'});
    await const TokenStorage(FlutterSecureStorage()).clearToken();
    expect(await service().getDeviceInfo(), results.first);
  });

  test(
    'saved version takes effect immediately and survives a new service',
    () async {
      final s = service();
      final pref = WechatVersionPreference(preferences: values);
      expect(await s.getDeviceInfo(), contains('*8.0.80*'));
      await pref.write('8.0.81.1234');
      expect(await s.getDeviceInfo(), contains('*8.0.81.1234*'));
      expect(await service().getDeviceInfo(), contains('*8.0.81.1234*'));
      expect(() => pref.write('8.0*bad'), throwsFormatException);
      expect(await s.getDeviceInfo(), contains('*8.0.81.1234*'));
    },
  );
  test('updated version is used by the next outgoing request', () async {
    final client = DioClient(
      const TokenStorage(FlutterSecureStorage()),
      activityDeviceInfoService: service(),
    );
    addTearDown(client.close);
    final headers = <String>[];
    client.dio.httpClientAdapter = StubAdapter((request) {
      headers.add(request.headers['device-info'] as String);
      return jsonResponse({'code': 0, 'data': {}});
    });
    await client.dio.get(ApiEndpoints.myApplicantInfo);
    await WechatVersionPreference(preferences: values).write('8.0.81');
    await client.dio.get(ApiEndpoints.activityDetail);
    expect(headers[0], contains('*8.0.80*'));
    expect(headers[1], contains('*8.0.81*'));
    expect(headers[0].split('*').first, headers[1].split('*').first);
  });
  test('original model cleanup handles mojibake and non-ASCII', () {
    expect(ActivityDeviceInfoService.cleanModel('A—B中文'), 'A-B');
    expect(ActivityDeviceInfoService.cleanModel('cafÃ©'), 'caf');
    expect(ActivityDeviceInfoService.cleanModel('A\r\nB'), 'AB');
  });

  test('activity requests get header; course and unrelated hosts do not; inspector captures it', () async {
    final store = NetworkInspectorStore();
    final client = DioClient(
      const TokenStorage(FlutterSecureStorage()),
      activityDeviceInfoService: service(),
      networkInspectorStore: store,
    );
    addTearDown(client.close);
    client.dio.httpClientAdapter = StubAdapter((request) {
      if (request.uri.host == AppConfig.activityApiHost) {
        expect(
          request.headers['device-info'],
          '123456789012342*Phone-X*8.0.80*Android 12',
        );
      } else {
        expect(request.headers.containsKey('device-info'), false);
      }
      return jsonResponse({'code': 0, 'data': {}});
    });
    await client.dio.get(ApiEndpoints.myApplicantInfo);
    await client.dio.get(ApiEndpoints.activityDetail);
    await client.dio.get('${AppConfig.courseApiBaseUrl}/schedule');
    await client.dio.get('https://example.com/');
    expect(
      store.records.any(
        (r) =>
            r.requestHeaders['device-info'] ==
            '123456789012342*Phone-X*8.0.80*Android 12',
      ),
      isTrue,
    );
  });
}
