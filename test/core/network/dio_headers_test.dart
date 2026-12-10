import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/device/device_info_service.dart';
import 'package:fingertip_pie/core/device/network_info_service.dart';
import 'package:fingertip_pie/core/device/user_agent_config.dart';
import 'package:fingertip_pie/core/device/user_agent_service.dart';
import 'package:fingertip_pie/core/network/auth_interceptor.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';

import '../../support/stub_adapter.dart';

class FixedDeviceInfo implements DeviceInfoProvider {
  @override
  Future<UserAgentDeviceInfo> getDeviceInfo() async =>
      const UserAgentDeviceInfo(platform: UserAgentPlatform.windows);
}

class FixedNetworkInfo implements NetworkInfoProvider {
  @override
  Future<String> getNetType() async => 'WIFI';

  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  UserAgentService userAgentService() => UserAgentService(
    deviceInfo: FixedDeviceInfo(),
    networkInfo: FixedNetworkInfo(),
    config: const UserAgentConfig(
      chrome: '140.0.0.0',
      xweb: 'verified-xweb',
      windowsWechatHex: 'verified-windows-hex',
      unifiedPcHex: 'verified-unified-hex',
    ),
    localeProvider: () => 'zh-CN',
  );

  test('GET POST PUT and DELETE receive User-Agent and user-sign', () async {
    final client = DioClient(storage, userAgentService: userAgentService());
    addTearDown(client.close);
    final methods = <String>[];
    client.dio.httpClientAdapter = StubAdapter((request) {
      methods.add(request.method);
      expect(request.headers['User-Agent'], contains('MiniProgramEnv/Windows'));
      expect(request.headers['user-sign'], isNotEmpty);
      return jsonResponse({'ok': true});
    });

    await client.dio.get('/headers');
    await client.dio.post('/headers');
    await client.dio.put('/headers');
    await client.dio.delete('/headers');

    expect(methods, ['GET', 'POST', 'PUT', 'DELETE']);
  });

  test(
    'login omits Authorization while authenticated requests include it',
    () async {
      await storage.saveToken(
        jwtToken: 'test-jwt',
        openId: 'open',
        littleOpenId: 'little',
      );
      final client = DioClient(storage, userAgentService: userAgentService());
      addTearDown(client.close);
      final authorization = <String?>[];
      client.dio.httpClientAdapter = StubAdapter((request) {
        expect(
          request.headers['User-Agent'],
          contains('MiniProgramEnv/Windows'),
        );
        expect(request.headers['user-sign'], isNotEmpty);
        authorization.add(request.headers['Authorization'] as String?);
        return jsonResponse({'ok': true});
      });

      await client.dio.post(
        ApiEndpoints.login,
        options: Options(extra: {AuthInterceptor.requiresAuthKey: false}),
      );
      await client.dio.get(ApiEndpoints.userInfo);

      expect(authorization, [null, 'Bearer test-jwt']);
    },
  );
}
