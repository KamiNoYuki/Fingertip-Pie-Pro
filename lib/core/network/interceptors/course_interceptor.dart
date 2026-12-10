import 'dart:convert';

import 'package:dio/dio.dart';

import '../../config/api_endpoints.dart';
import '../../security/course_signature_service.dart';
import '../course_protocol.dart';

class CourseInterceptor extends Interceptor {
  CourseInterceptor({CourseSignatureService? service})
    : _service = service ?? CourseSignatureService();
  final CourseSignatureService _service;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!CourseProtocol.isCourse(options.uri)) {
      handler.next(options);
      return;
    }
    // Never forward the activity Bearer or AES signature to this host.
    options.headers.removeWhere(
      (key, _) =>
          key.toLowerCase() == 'authorization' ||
          key.toLowerCase() == 'user-sign',
    );
    final login = options.uri.path == ApiEndpoints.courseLogin;
    final token = login
        ? ''
        : options.extra[CourseProtocol.tokenKey] as String? ?? '';
    if (token.isNotEmpty) options.headers['Authorization'] = token;
    options.contentType = Headers.jsonContentType;
    options.followRedirects = false;
    if (options.data is Map || options.data is List) {
      options.data = jsonEncode(options.data);
    }
    final timestamp = (DateTime.now().millisecondsSinceEpoch ~/ 1000)
        .toString();
    options.headers['timestamp'] = timestamp;
    options.headers['signature'] = _service.sign(
      method: options.method,
      uri: options.uri,
      body: options.data,
      token: token,
      timestamp: timestamp,
    );
    handler.next(options);
  }
}
