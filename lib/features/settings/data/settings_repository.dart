import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/device/wechat_version_preference.dart';

class SettingsRepository {
  SettingsRepository({SharedPreferencesAsync? preferences})
    : _injectedPreferences = preferences;
  final SharedPreferencesAsync? _injectedPreferences;
  late final SharedPreferencesAsync _preferences =
      _injectedPreferences ?? SharedPreferencesAsync();
  Future<String> getWechatVersion() =>
      WechatVersionPreference(preferences: _injectedPreferences).read();

  Future<void> setWechatVersion(String value) =>
      WechatVersionPreference(preferences: _injectedPreferences).write(value);

  static const _themeKey = 'settings.theme_mode';
  final Set<String> _readRegistrationGuides = {};

  static String _registrationGuideKey(String accountId) =>
      'settings.registration_guide.v1.${SHA256Digest().process(utf8.encode(accountId)).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join()}';

  Future<bool> hasReadRegistrationGuide(String accountId) async {
    final key = _registrationGuideKey(accountId);
    if (_readRegistrationGuides.contains(key)) return true;
    try {
      return await _preferences.getBool(key) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> markRegistrationGuideRead(String accountId) async {
    final key = _registrationGuideKey(accountId);
    _readRegistrationGuides.add(key);
    try {
      await _preferences.setBool(key, true);
    } catch (_) {
      // A failed preference write must not block signup or repeat this session.
    }
  }

  Future<ThemeMode> getThemeMode() async {
    final value = await _preferences.getString(_themeKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _preferences.setString(_themeKey, mode.name);
}
