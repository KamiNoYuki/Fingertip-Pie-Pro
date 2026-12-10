import '../config/api_endpoints.dart';
import '../config/app_config.dart';

abstract final class AppConstants {
  static const appName = '指尖派Pro';

  /// Signed application version endpoint.
  static const updateCheckEndpoint = AppConfig.updateCheckEndpoint;
  static const apiBaseUrl = AppConfig.activityApiBaseUrl;
  static const loginPath = ApiEndpoints.login;
  static const borderRadius = 12.0;
}
