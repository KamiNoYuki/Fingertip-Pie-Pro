import 'package:dio/dio.dart';

import '../../device/user_agent_service.dart';

class UserAgentInterceptor extends Interceptor {
  UserAgentInterceptor(this._service);

  final UserAgentService _service;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      options.headers['User-Agent'] = await _service.getUserAgent();
      handler.next(options);
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
          message: 'Unable to generate User-Agent.',
        ),
      );
    }
  }
}
