import 'dart:ui';

import 'device_info_service.dart';
import 'network_info_service.dart';
import 'user_agent_config.dart';

class UserAgentService {
  UserAgentService({
    DeviceInfoProvider? deviceInfo,
    NetworkInfoProvider? networkInfo,
    this.config = const UserAgentConfig(),
    String Function()? localeProvider,
  }) : _deviceInfo = deviceInfo ?? DeviceInfoService(),
       _networkInfo = networkInfo ?? NetworkInfoService(),
       _localeProvider = localeProvider ?? _systemLocale;

  final DeviceInfoProvider _deviceInfo;
  final NetworkInfoProvider _networkInfo;
  final UserAgentConfig config;
  final String Function() _localeProvider;
  Future<UserAgentDeviceInfo>? _cachedDeviceInfo;

  Future<String> getUserAgent() async {
    final device = await (_cachedDeviceInfo ??= _deviceInfo.getDeviceInfo());
    final net = _safe(await _networkInfo.getNetType());
    final language = _safe(_localeProvider().replaceAll('-', '_'));
    return switch (device.platform) {
      UserAgentPlatform.android => _android(device, net, language),
      UserAgentPlatform.ios => _ios(device, net, language),
      UserAgentPlatform.windows => _windows(net),
      UserAgentPlatform.web => _safe(device.browserUserAgent),
      UserAgentPlatform.unsupported =>
        'FingerfitPiePro (Unsupported Platform; NetType/$net; Language/$language)',
    };
  }

  String _android(UserAgentDeviceInfo device, String net, String language) {
    return 'Mozilla/5.0 (Linux; Android ${_safe(device.androidVersion)}; '
        '${_safe(device.androidModel)} Build/${_safe(device.androidBuild)}; wv) '
        'AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 '
        'Chrome/${_safe(config.chrome)} Mobile Safari/537.36 '
        'XWEB/${_safe(config.xweb)} '
        'MMWEBSDK/${_safe(config.mmwebsdkDate)} '
        'MMWEBID/${_safe(config.mmwebId)} REV/${_safe(config.revision)} '
        'MicroMessenger/8.0.78.3180(0x28004E32) WeChat/arm64 Weixin '
        'NetType/$net Language/$language ABI/arm64 MiniProgramEnv/android';
  }

  String _ios(UserAgentDeviceInfo device, String net, String language) {
    final version = _safe(device.iosVersion).replaceAll('.', '_');
    return 'Mozilla/5.0 (iPhone; CPU iPhone OS $version like Mac OS X) '
        'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 '
        'MicroMessenger/8.0.78(0x18004E29) NetType/$net '
        'Language/$language MiniProgramEnv/iOS';
  }

  String _windows(String net) {
    return 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
        'AppleWebKit/537.36 (KHTML, like Gecko) '
        'Chrome/${_safe(config.chrome)} Safari/537.36 '
        'MicroMessenger/7.0.20.1781(0x6700143B) NetType/$net '
        'MiniProgramEnv/Windows WindowsWechat/WMPF '
        'WindowsWechat(${_safe(config.windowsWechatHex)}) '
        'UnifiedPCWindowsWechat(${_safe(config.unifiedPcHex)}) '
        'XWEB/${_safe(config.xweb)}';
  }

  static String _systemLocale() =>
      PlatformDispatcher.instance.locale.toLanguageTag();

  static String _safe(String? value) {
    final sanitized = value?.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    return sanitized == null || sanitized.isEmpty ? 'UNAVAILABLE' : sanitized;
  }

  void dispose() => _networkInfo.dispose();
}
