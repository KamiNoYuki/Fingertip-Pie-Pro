import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'wechat_version_preference.dart';

/// Installation identity, not a hardware identifier or the mini-program ID.
class ActivityDeviceInfoService {
  ActivityDeviceInfoService({
    this._storage = const FlutterSecureStorage(),
    Future<(String, String)> Function()? platformInfo,
    int Function()? timestamp,
    int Function()? random,
    Future<String> Function()? wechatVersion,
  }) : _platformInfo = platformInfo ?? _readPlatformInfo,
       _timestamp = timestamp ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? (() => Random.secure().nextInt(10000000)),
       _wechatVersion = wechatVersion ?? WechatVersionPreference().read;

  static const storageKey = 'zhijianpai.device.installation_id.v1';
  static Future<String>? _identityInFlight;
  final FlutterSecureStorage _storage;
  final Future<(String, String)> Function() _platformInfo;
  final int Function() _timestamp;
  final int Function() _random;
  final Future<String> Function() _wechatVersion;
  Future<(String, String, String)>? _cachedDeviceInfo;

  Future<String> getDeviceInfo() async {
    final (id, model, system) = await _deviceParts();
    final version = await _wechatVersion();
    return '$id*$model*$version*$system';
  }

  Future<(String, String, String)> _deviceParts() {
    final cached = _cachedDeviceInfo;
    if (cached != null) return cached;
    late final Future<(String, String, String)> result;
    result =
        (() async {
          final id = await _installationId();
          final (model, system) = await _platformInfo();
          return (id, cleanModel(model), _headerSafe(system));
        })().catchError((Object error, StackTrace stack) {
          if (identical(_cachedDeviceInfo, result)) _cachedDeviceInfo = null;
          Error.throwWithStackTrace(error, stack);
        });
    _cachedDeviceInfo = result;
    return result;
  }

  Future<String> _installationId() {
    final pending = _identityInFlight;
    if (pending != null) return pending;
    late final Future<String> result;
    result =
        (() async {
          final stored = await _storage.read(key: storageKey);
          if (stored != null && stored.isNotEmpty) return stored;
          final id = '${_timestamp()}${_random()}';
          await _storage.write(key: storageKey, value: id);
          return id;
        })().whenComplete(() {
          if (identical(_identityInFlight, result)) _identityInFlight = null;
        });
    _identityInFlight = result;
    return result;
  }

  static String cleanModel(String model) {
    var value = model;
    if (RegExp(r'[\u0080-\u00ff]').hasMatch(value)) {
      try {
        value = utf8.decode(value.codeUnits);
      } on FormatException {
        value = model;
      } on RangeError {
        value = model;
      }
    }
    return value
        .replaceAll(RegExp(r'[‐-‒–—―]'), '-')
        .replaceAll(RegExp(r'[^\x20-\x7e]'), '');
  }

  static String _headerSafe(String value) =>
      value.replaceAll(RegExp(r'[^\x20-\x7e]'), '');

  static Future<(String, String)> _readPlatformInfo() async {
    final plugin = DeviceInfoPlugin();
    if (kIsWeb) return ('Web', 'Web');
    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final info = await plugin.androidInfo;
          return (info.model, 'Android ${info.version.release}');
        case TargetPlatform.iOS:
          final info = await plugin.iosInfo;
          return (
            info.utsname.machine,
            '${info.systemName} ${info.systemVersion}',
          );
        case TargetPlatform.windows:
          return ('Windows', 'Windows ${Platform.operatingSystemVersion}');
        default:
          return ('Unknown', 'Unknown');
      }
    } catch (_) {
      return ('Unknown', 'Unknown');
    }
  }
}
