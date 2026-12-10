// 应用更新检查服务。
//
// 通过 GET `{endpoint}${ApiEndpoints.updateVersion}?appName=<应用名>&platform=<平台>`
// 查询最新版本，按 versionCode（有则）或 versionName 比对当前版本，返回
// 最新 / 有新版 / 检查失败三种状态。
//
// 签名请求需携带 HMAC-SHA256 签名头（`X-Sign-Timestamp` / `X-Sign-Nonce` /
// `X-Signature`），标准串格式为：
//   方法\n路径(含查询串)\n时间戳\nNonce\n请求体原文 SHA-256 hex
// GET 无请求体时对空字符串计算 SHA-256，Nonce 为 32 位 hex，签名小写 hex。
//
// 密钥仅从 `--dart-define` 读取（`String.fromEnvironment('CLIENT_SIGN_KEY')`），
// 绝不硬编码进源码或日志。endpoint 或密钥为空时不发送网络请求，直接返回
// 「更新服务尚未配置」。
//
// 说明：版本接口使用独立轻量 Dio（5 秒超时、仅带 HMAC 签名头），避免向第三方
// 更新端点暴露活动或课表会话凭据。

import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pointycastle/export.dart';

import '../config/api_endpoints.dart';
import '../constants/app_constants.dart';

enum UpdateCheckStatus { upToDate, updateAvailable, unavailable }

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.status,
    this.latestVersion,
    this.latestVersionCode,
    this.downloadUrl,
    this.updateTitle,
    this.changelogItems = const [],
    this.force = false,
    this.message,
  });

  final UpdateCheckStatus status;

  /// Worker 行的 versionName（如 '0.2.0'）。
  final String? latestVersion;

  /// Worker 行的 versionCode（整数 build 号），可能为空。
  final int? latestVersionCode;
  final String? downloadUrl;

  /// Worker 行的 updateTitle（更新标题，可能为空）。
  final String? updateTitle;

  /// Worker 行的 updateLog（数组；服务端也可能给单个字符串，容错为单条）。
  final List<String> changelogItems;

  /// Worker 行的 force：true = 强制更新。
  final bool force;

  /// unavailable 时的展示文案（「更新服务尚未配置」/ 服务端 error /
  /// 「检查失败，请稍后再试。」）。
  final String? message;
}

class UpdateCheckService {
  static Future<String?> installedVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isEmpty) return null;
      return info.buildNumber.isEmpty
          ? info.version
          : '${info.version}+${info.buildNumber}';
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  UpdateCheckService({Dio? dio, String? endpoint, String? signKey})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 5),
              sendTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 5),
              responseType: ResponseType.json,
              headers: {'Accept': 'application/json'},
            ),
          ),
      _endpoint = endpoint ?? AppConstants.updateCheckEndpoint,
      _signKey =
          signKey ?? const String.fromEnvironment('CLIENT_SIGN_KEY');

  final Dio _dio;

  /// 更新服务源站（不含路径与查询串，由 `UPDATE_CHECK_ENDPOINT` 配置）。
  final String _endpoint;

  /// HMAC 签名密钥：只从 `--dart-define` 来；测试可经 `signKey` 注入
  /// SIGNING_SPEC 的公开测试向量密钥。值绝不落盘、不记日志。
  final String _signKey;

  /// 平台 → Worker `platform` 行键。`defaultTargetPlatform` 在测试宿主
  /// 上是 android；其余平台按 Worker 约定映射，未列出的走 android。
  static String platformFor(TargetPlatform platform) {
    return switch (platform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.windows => 'windows',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'android',
    };
  }

  static String sha256Hex(String text) {
    final digest = SHA256Digest();
    return digest
        .process(Uint8List.fromList(utf8.encode(text)))
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static String hmacSha256Hex(String key, String message) {
    final mac = HMac(SHA256Digest(), 64)
      ..init(KeyParameter(Uint8List.fromList(utf8.encode(key))));
    return mac
        .process(Uint8List.fromList(utf8.encode(message)))
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  /// 待签名的标准串（SIGNING_SPEC）：各行之间用 `\n` 连接。
  static String canonicalString({
    required String method,
    required String pathWithQuery,
    required int timestamp,
    required String nonce,
    required String body,
  }) {
    return [
      method,
      pathWithQuery,
      timestamp.toString(),
      nonce,
      sha256Hex(body),
    ].join('\n');
  }

  /// 对一次请求签名（纯函数，供测试用 SIGNING_SPEC 测试向量核对）。
  static String sign({
    required String signKey,
    required String method,
    required String pathWithQuery,
    required int timestamp,
    required String nonce,
    String body = '',
  }) {
    return hmacSha256Hex(
      signKey,
      canonicalString(
        method: method,
        pathWithQuery: pathWithQuery,
        timestamp: timestamp,
        nonce: nonce,
        body: body,
      ),
    );
  }

  /// 32 位 hex 随机串（符合 Worker 的 Nonce 正则）。
  static String newNonce() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  /// GET `{endpoint}{ApiEndpoints.updateVersion}?appName=指尖派Pro&platform=<平台>`。
  Future<UpdateCheckResult> check({required String currentVersion}) async {
    if (_endpoint.isEmpty || _signKey.isEmpty) {
      return const UpdateCheckResult(
        status: UpdateCheckStatus.unavailable,
        message: '更新服务尚未配置',
      );
    }
    final uri = Uri.parse(_endpoint).replace(
      path: ApiEndpoints.updateVersion,
      queryParameters: {
        'appName': AppConstants.appName,
        'platform': platformFor(defaultTargetPlatform),
      },
    );
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final nonce = newNonce();
    // GET 无 body：对空字符串算 SHA-256；路径取发送时的编码原样。
    final pathWithQuery = '${uri.path}?${uri.query}';
    final signature = sign(
      signKey: _signKey,
      method: 'GET',
      pathWithQuery: pathWithQuery,
      timestamp: timestamp,
      nonce: nonce,
    );
    try {
      final response = await _dio.getUri<Map<String, dynamic>>(
        uri,
        options: Options(
          headers: {
            'X-Sign-Timestamp': timestamp.toString(),
            'X-Sign-Nonce': nonce,
            'X-Signature': signature,
          },
        ),
      );
      final data = response.data;
      final latest = data?['versionName'];
      if (data == null || latest is! String || latest.isEmpty) {
        return const UpdateCheckResult(
          status: UpdateCheckStatus.unavailable,
          message: '检查失败，请稍后再试。',
        );
      }
      final latestCode = _asInt(data['versionCode']);
      final currentCode = _currentVersionCode(currentVersion);
      final isNewer = latestCode != null && currentCode != null
          ? latestCode > currentCode
          : _compareVersions(currentVersion, latest) < 0;
      if (!isNewer) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          latestVersion: latest,
          latestVersionCode: latestCode,
        );
      }
      return UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        latestVersion: latest,
        latestVersionCode: latestCode,
        downloadUrl: _asString(data['downloadUrl']),
        updateTitle: _asString(data['updateTitle']),
        changelogItems: _asStringList(data['updateLog']),
        force: data['force'] == true,
      );
    } on DioException catch (e) {
      // Worker 的 err() 体是 `{"error": "<文案>"}`（如 D1 行缺失时的
      // 404「未查询到版本更新数据」）；有服务端文案就原样展示。
      final data = e.response?.data;
      final serverMessage = data is Map<String, dynamic>
          ? _asString(data['error'])
          : null;
      return UpdateCheckResult(
        status: UpdateCheckStatus.unavailable,
        message: serverMessage ?? '检查失败，请稍后再试。',
      );
    } catch (_) {
      return const UpdateCheckResult(
        status: UpdateCheckStatus.unavailable,
        message: '检查失败，请稍后再试。',
      );
    }
  }

  static int? _asInt(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static String? _asString(Object? value) {
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  static List<String> _asStringList(Object? value) {
    if (value is List) {
      return value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    final single = _asString(value);
    return single == null ? const [] : [single];
  }

  /// 当前版本 `0.2.0+2` 里 `+` 后的整数 build 号（即 versionCode）。
  static int? _currentVersionCode(String currentVersion) {
    final parts = currentVersion.split('+');
    if (parts.length < 2) return null;
    return int.tryParse(parts[1]);
  }

  /// 版本比对：忽略 build 号（`+` 之后的部分）及可选的 `v`/`V` 前缀，按数字段逐段比。
  /// 返回 >=0 表示当前版不低于最新版（已是最新）。
  static int _compareVersions(String current, String latest) {
    List<int> parts(String version) {
      final core = version.split('+').first.trim().replaceFirst(
        RegExp(r'^[vV]'),
        '',
      );
      return core.split('.').map((part) => int.tryParse(part) ?? 0).toList();
    }

    final a = parts(current);
    final b = parts(latest);
    final length = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }
}
