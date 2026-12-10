import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

enum UserAgentPlatform { android, ios, windows, web, unsupported }

class UserAgentDeviceInfo {
  const UserAgentDeviceInfo({
    required this.platform,
    this.androidVersion,
    this.androidModel,
    this.androidBuild,
    this.iosVersion,
    this.browserUserAgent,
  });

  final UserAgentPlatform platform;
  final String? androidVersion;
  final String? androidModel;
  final String? androidBuild;
  final String? iosVersion;
  final String? browserUserAgent;
}

abstract interface class DeviceInfoProvider {
  Future<UserAgentDeviceInfo> getDeviceInfo();
}

class DeviceInfoService implements DeviceInfoProvider {
  DeviceInfoService({DeviceInfoPlugin? plugin})
    : _plugin = plugin ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _plugin;
  Future<UserAgentDeviceInfo>? _cachedInfo;

  @override
  Future<UserAgentDeviceInfo> getDeviceInfo() =>
      _cachedInfo ??= _loadDeviceInfo();

  Future<UserAgentDeviceInfo> _loadDeviceInfo() async {
    try {
      if (kIsWeb) {
        final info = await _plugin.webBrowserInfo;
        return UserAgentDeviceInfo(
          platform: UserAgentPlatform.web,
          browserUserAgent: info.userAgent,
        );
      }
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final info = await _plugin.androidInfo;
          return UserAgentDeviceInfo(
            platform: UserAgentPlatform.android,
            androidVersion: info.version.release,
            androidModel: info.model,
            androidBuild: info.display,
          );
        case TargetPlatform.iOS:
          final info = await _plugin.iosInfo;
          return UserAgentDeviceInfo(
            platform: UserAgentPlatform.ios,
            iosVersion: info.systemVersion,
          );
        case TargetPlatform.windows:
          return const UserAgentDeviceInfo(platform: UserAgentPlatform.windows);
        case TargetPlatform.macOS:
        case TargetPlatform.linux:
        case TargetPlatform.fuchsia:
          return const UserAgentDeviceInfo(
            platform: UserAgentPlatform.unsupported,
          );
      }
    } catch (_) {
      return UserAgentDeviceInfo(platform: _currentPlatform());
    }
  }

  UserAgentPlatform _currentPlatform() {
    if (kIsWeb) return UserAgentPlatform.web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => UserAgentPlatform.android,
      TargetPlatform.iOS => UserAgentPlatform.ios,
      TargetPlatform.windows => UserAgentPlatform.windows,
      _ => UserAgentPlatform.unsupported,
    };
  }
}
