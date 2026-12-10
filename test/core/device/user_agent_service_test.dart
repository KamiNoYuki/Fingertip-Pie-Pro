import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/device/device_info_service.dart';
import 'package:fingertip_pie/core/device/network_info_service.dart';
import 'package:fingertip_pie/core/device/user_agent_config.dart';
import 'package:fingertip_pie/core/device/user_agent_service.dart';

class FakeDeviceInfo implements DeviceInfoProvider {
  FakeDeviceInfo(this.info);

  final UserAgentDeviceInfo info;
  int calls = 0;

  @override
  Future<UserAgentDeviceInfo> getDeviceInfo() async {
    calls++;
    return info;
  }
}

class FakeNetworkInfo implements NetworkInfoProvider {
  FakeNetworkInfo(this.netType);

  String netType;
  bool disposed = false;

  @override
  Future<String> getNetType() async => netType;

  @override
  void dispose() {
    disposed = true;
  }
}

const config = UserAgentConfig(
  chrome: '140.0.7339.214',
  xweb: '1400333',
  mmwebsdkDate: '20260901',
  mmwebId: 'verified-id',
  revision: 'verified-revision',
  windowsWechatHex: '0x3A001234',
  unifiedPcHex: '0xF0012345',
);

void main() {
  test(
    'Android template replaces every variable and refreshes only NET',
    () async {
      final device = FakeDeviceInfo(
        const UserAgentDeviceInfo(
          platform: UserAgentPlatform.android,
          androidVersion: '16',
          androidModel: 'Pixel 10',
          androidBuild: 'BP3A.260901.001',
        ),
      );
      final network = FakeNetworkInfo('WIFI');
      final service = UserAgentService(
        deviceInfo: device,
        networkInfo: network,
        config: config,
        localeProvider: () => 'zh-CN',
      );
      addTearDown(service.dispose);

      final wifi = await service.getUserAgent();
      network.netType = 'MOBILE';
      final mobile = await service.getUserAgent();

      expect(
        wifi,
        contains('Linux; Android 16; Pixel 10 Build/BP3A.260901.001; wv'),
      );
      expect(wifi, contains('AppleWebKit/537.36'));
      expect(wifi, contains('Chrome/140.0.7339.214'));
      expect(wifi, contains('XWEB/1400333'));
      expect(wifi, contains('MMWEBSDK/20260901'));
      expect(wifi, contains('MMWEBID/verified-id'));
      expect(wifi, contains('REV/verified-revision'));
      expect(wifi, contains('MicroMessenger/8.0.78.3180'));
      expect(wifi, contains('WeChat/arm64 Weixin'));
      expect(wifi, contains('NetType/WIFI Language/zh_CN'));
      expect(wifi, contains('ABI/arm64 MiniProgramEnv/android'));
      expect(mobile, contains('NetType/MOBILE'));
      expect(device.calls, 1);
      expect(wifi, isNot(contains(RegExp(r'\{[^}]+\}'))));
    },
  );

  test('iOS template converts the system version and locale format', () async {
    final network = FakeNetworkInfo('WIFI');
    final service = UserAgentService(
      deviceInfo: FakeDeviceInfo(
        const UserAgentDeviceInfo(
          platform: UserAgentPlatform.ios,
          iosVersion: '18.6.1',
        ),
      ),
      networkInfo: network,
      config: config,
      localeProvider: () => 'en-US',
    );
    addTearDown(service.dispose);

    final ua = await service.getUserAgent();

    expect(ua, contains('iPhone; CPU iPhone OS 18_6_1 like Mac OS X'));
    expect(ua, contains('AppleWebKit/605.1.15'));
    expect(ua, contains('MicroMessenger/8.0.78'));
    expect(ua, contains('NetType/WIFI Language/en_US'));
    expect(ua, contains('MiniProgramEnv/iOS'));
    expect(ua, isNot(contains(RegExp(r'\{[^}]+\}'))));
  });

  test('Windows template replaces every configured protocol value', () async {
    final network = FakeNetworkInfo('ETHERNET');
    final service = UserAgentService(
      deviceInfo: FakeDeviceInfo(
        const UserAgentDeviceInfo(platform: UserAgentPlatform.windows),
      ),
      networkInfo: network,
      config: config,
      localeProvider: () => 'zh-CN',
    );
    addTearDown(service.dispose);

    final ua = await service.getUserAgent();

    expect(ua, contains('Windows NT 10.0; Win64; x64'));
    expect(ua, contains('AppleWebKit/537.36'));
    expect(ua, contains('Chrome/140.0.7339.214 Safari/537.36'));
    expect(ua, contains('MicroMessenger/7.0.20.1781'));
    expect(ua, contains('NetType/ETHERNET'));
    expect(ua, contains('MiniProgramEnv/Windows WindowsWechat/WMPF'));
    expect(ua, contains('WindowsWechat(0x3A001234)'));
    expect(ua, contains('UnifiedPCWindowsWechat(0xF0012345)'));
    expect(ua, contains('XWEB/1400333'));
    expect(ua, isNot(contains(RegExp(r'\{[^}]+\}'))));
  });

  test('Web keeps the browser supplied User-Agent', () async {
    final network = FakeNetworkInfo('WIFI');
    final service = UserAgentService(
      deviceInfo: FakeDeviceInfo(
        const UserAgentDeviceInfo(
          platform: UserAgentPlatform.web,
          browserUserAgent: 'Browser supplied UA',
        ),
      ),
      networkInfo: network,
      localeProvider: () => 'zh-CN',
    );
    addTearDown(service.dispose);

    expect(await service.getUserAgent(), 'Browser supplied UA');
  });
}
