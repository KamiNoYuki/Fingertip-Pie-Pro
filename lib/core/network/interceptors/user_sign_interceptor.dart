import 'package:dio/dio.dart';

import '../../security/user_sign_service.dart';
import '../course_protocol.dart';

class UserSignInterceptor extends Interceptor {
  UserSignInterceptor({UserSignService? service})
    : _service = service ?? UserSignService();

  final UserSignService _service;
  static const omitUserSignKey = 'omitActivityUserSign';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (CourseProtocol.isCourse(options.uri) ||
        options.extra[omitUserSignKey] == true) {
      handler.next(options);
      return;
    }
    options.headers['user-sign'] = _service.makeUserSign();
    handler.next(options);
  }
}
