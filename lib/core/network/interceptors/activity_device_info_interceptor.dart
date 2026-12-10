import 'package:dio/dio.dart';

import '../../config/app_config.dart';
import '../../device/activity_device_info_service.dart';

class ActivityDeviceInfoInterceptor extends Interceptor {
  ActivityDeviceInfoInterceptor(this._service);
  final ActivityDeviceInfoService _service;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final hosts = AppConfig.activityAllowedHosts;
    if (options.uri.scheme != 'https' ||
        !hosts.contains(options.uri.host) ||
        options.uri.port != 443) {
      handler.next(options);
      return;
    }
    try {
      options.headers['device-info'] = await _service.getDeviceInfo();
      handler.next(options);
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
          message: '无法获取设备信息。',
        ),
      );
    }
  }
}
