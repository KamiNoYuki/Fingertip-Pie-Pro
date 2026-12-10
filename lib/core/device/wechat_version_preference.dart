import 'package:shared_preferences/shared_preferences.dart';

/// Version advertised in the activity service's device-info header.
class WechatVersionPreference {
  WechatVersionPreference({SharedPreferencesAsync? preferences})
    : _injectedPreferences = preferences;

  static const defaultVersion = '8.0.80';
  static const key = 'settings.device_info.wechat_version';
  static final _validVersion = RegExp(r'^\d+(?:\.\d+){1,5}$');
  final SharedPreferencesAsync? _injectedPreferences;
  late final SharedPreferencesAsync _preferences =
      _injectedPreferences ?? SharedPreferencesAsync();

  static bool isValid(String value) =>
      value.length <= 40 && _validVersion.hasMatch(value);

  Future<String> read() async {
    try {
      final value = (await _preferences.getString(key))?.trim();
      return value != null && isValid(value) ? value : defaultVersion;
    } catch (_) {
      return defaultVersion;
    }
  }

  Future<void> write(String value) {
    final normalized = value.trim();
    if (!isValid(normalized)) throw const FormatException('请输入正确的版本号');
    return _preferences.setString(key, normalized);
  }
}
