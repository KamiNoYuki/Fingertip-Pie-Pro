import '../config/app_config.dart';

/// Protocol boundary for the independent schedule host, within the shared Dio.
abstract final class CourseProtocol {
  static const baseUrl = AppConfig.courseApiBaseUrl;
  static String get host => AppConfig.courseApiHost;
  static const tokenKey = 'courseToken';

  static bool isCourse(Uri uri) =>
      uri.scheme == 'https' && uri.host == host && uri.port == 443;
}
