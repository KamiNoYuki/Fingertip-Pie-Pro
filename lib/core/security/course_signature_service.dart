import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../config/app_config.dart';

class CourseSignatureService {
  CourseSignatureService({String? key, String? appId})
    : _key = key ?? AppConfig.courseSignKey,
      _appId = appId ?? AppConfig.courseAppId;

  final String _key;
  final String _appId;

  String sign({
    required String method,
    required Uri uri,
    Object? body,
    required String token,
    required String timestamp,
  }) {
    if (_key.isEmpty || _appId.isEmpty) {
      throw StateError(
        'COURSE_SIGN_KEY and COURSE_APP_ID must be non-empty.',
      );
    }
    String payload;
    if (method == 'GET' || method == 'DELETE') {
      payload = Uri.decodeComponent(uri.query);
    } else {
      try {
        final decoded = body is String ? jsonDecode(body) : body;
        payload = decoded is Map || decoded is List
            ? jsonEncode(_prune(decoded))
            : '{}';
      } catch (_) {
        payload = '{}';
      }
    }
    final message = 'appId=$_appId&timestamp=$timestamp&$payload&token=$token';
    final mac = HMac(MD5Digest(), 64)
      ..init(KeyParameter(Uint8List.fromList(utf8.encode(_key))));
    return mac
        .process(Uint8List.fromList(utf8.encode(message)))
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  Object? _prune(Object? value) {
    if (value is List) {
      return value.where((e) => e != null).map(_prune).toList();
    }
    if (value is Map) {
      return {
        for (final e in value.entries)
          if (e.value != null) e.key: _prune(e.value),
      };
    }
    return value;
  }
}
