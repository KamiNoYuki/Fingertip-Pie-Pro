import 'dart:convert';

import '../../../core/config/app_config.dart';
import 'activity_qr_cipher.dart';

enum ActivityQrEntry { detail, scanner }

enum ActivityQrFreshness {
  notExpired,
  noTimestamp,
  expired,
  unverified;

  bool get permitsAttempt => this == notExpired || this == noTimestamp;
}

/// Decodes the activity sign-in/out QR format used by the original mini app.
/// Parsing a QR is not proof of authorization or a completed sign-in.
class ActivitySignQr {
  const ActivitySignQr({
    required this.activityId,
    required this.signId,
    required this.buttonType,
    required this.freshness,
    required this.payload,
  });
  final String activityId;
  final String signId;
  final int buttonType;
  final ActivityQrFreshness freshness;
  final Map<String, dynamic> payload;
}

class ActivitySignQrDecoder {
  ActivitySignQrDecoder({ActivityQrCipher? cipher})
    : _cipher = cipher ?? ActivityQrCipher();

  final ActivityQrCipher _cipher;

  ActivitySignQr decode(
    String scan, {
    required ActivityQrEntry entry,
    required int nowMs,
    int? timeDistanceMs,
    String? expectedActivityId,
  }) {
    final data = decodePayload(scan, entry: entry);
    final qrType = _integer(data['type']);
    if (qrType != 1) throw const FormatException('不是签到或签退二维码。');
    final activityId = _identifier(data['activityId']);
    final signId = _identifier(data['signId']);
    final buttonType = _integer(data['buttonType']);
    if (activityId == null ||
        signId == null ||
        (buttonType != 1 && buttonType != 2)) {
      throw const FormatException('二维码信息不完整。');
    }
    if (entry == ActivityQrEntry.detail &&
        (expectedActivityId == null || activityId != expectedActivityId)) {
      throw const FormatException('二维码与当前活动不匹配。');
    }
    final generatedAt = _integer(data['currentTime']);
    final refresh = _integer(data['refreshTime']);
    final freshness = data['currentTime'] == null
        ? ActivityQrFreshness.noTimestamp
        : generatedAt == null ||
              generatedAt <= 0 ||
              refresh == null ||
              refresh <= 0 ||
              timeDistanceMs == null ||
              nowMs + timeDistanceMs < generatedAt
        ? ActivityQrFreshness.unverified
        : nowMs - generatedAt + timeDistanceMs > refresh * 1000
        ? ActivityQrFreshness.expired
        : ActivityQrFreshness.notExpired;
    return ActivitySignQr(
      activityId: activityId,
      signId: signId,
      buttonType: buttonType!,
      freshness: freshness,
      payload: Map.unmodifiable(data),
    );
  }

  /// Shared extraction for the original scanner's other QR business types.
  Map<String, dynamic> decodePayload(
    String scan, {
    required ActivityQrEntry entry,
  }) {
    final encoded = _extract(scan, entry);
    final Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(_cipher.decrypt(encoded));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('QR payload');
      }
      data = decoded;
    } catch (_) {
      throw const FormatException('无法解析签到二维码。');
    }
    return Map.unmodifiable(data);
  }

  String _extract(String scan, ActivityQrEntry entry) {
    var input = scan.trim();
    if (input.toLowerCase().startsWith('https%3a')) {
      try {
        input = Uri.decodeComponent(input);
      } catch (_) {
        throw const FormatException('二维码链接无效。');
      }
    }
    if (input.startsWith(AppConfig.activityQrBaseUrl)) {
      final Uri uri;
      try {
        uri = Uri.parse(input);
      } catch (_) {
        throw const FormatException('二维码链接无效。');
      }
      final qrBase = AppConfig.activityQrBaseUri;
      if (uri.scheme != qrBase.scheme ||
          uri.host != qrBase.host ||
          !AppConfig.activityQrAllowedPaths.contains(uri.path) ||
          uri.hasPort ||
          uri.userInfo.isNotEmpty) {
        throw const FormatException('二维码链接无效。');
      }
      final values = <String>[];
      for (final pair in uri.query.split('&')) {
        final i = pair.indexOf('=');
        if (i < 0 || pair.substring(0, i) != 'code') continue;
        try {
          var value = Uri.decodeComponent(pair.substring(i + 1));
          if (value.contains('%')) value = Uri.decodeComponent(value);
          values.add(value);
        } catch (_) {
          throw const FormatException('二维码链接无效。');
        }
      }
      if (values.length != 1 || values.single.isEmpty) {
        throw const FormatException('二维码链接无效。');
      }
      return values.single;
    }
    if (entry == ActivityQrEntry.detail ||
        input.isEmpty ||
        input.contains('://')) {
      throw const FormatException('二维码格式不受支持。');
    }
    return input;
  }

  static int? _integer(Object? value) => switch (value) {
    int n => n,
    String s => int.tryParse(s),
    _ => null,
  };
  static String? _identifier(Object? value) {
    final id = _integer(value);
    return id != null && id > 0 ? '$id' : null;
  }
}
