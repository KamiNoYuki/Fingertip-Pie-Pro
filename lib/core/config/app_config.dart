/// Compile-time environment configuration injected via `--dart-define` or
/// `--dart-define-from-file`.
///
/// The public repository ships safe placeholder defaults so unit and widget
/// tests remain self-contained without exposing private endpoints or keys.
abstract final class AppConfig {
  static const activityApiBaseUrl = String.fromEnvironment(
    'ACTIVITY_API_BASE_URL',
    defaultValue: 'https://activity.example.invalid',
  );

  static String get activityApiHost => Uri.parse(activityApiBaseUrl).host;

  static const activityAllowedHostsRaw = String.fromEnvironment(
    'ACTIVITY_ALLOWED_HOSTS',
    defaultValue: 'activity.example.invalid',
  );

  static Set<String> get activityAllowedHosts {
    final hosts = activityAllowedHostsRaw
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet();
    final baseHost = activityApiHost;
    if (baseHost.isNotEmpty) {
      hosts.add(baseHost);
    }
    return hosts;
  }

  static const activityQrBaseUrl = String.fromEnvironment(
    'ACTIVITY_QR_BASE_URL',
    defaultValue: 'https://qr.example.invalid/qrcode',
  );

  static Uri get activityQrBaseUri => Uri.parse(activityQrBaseUrl);

  static String get activityQrHost => activityQrBaseUri.host;

  static const activityQrAllowedPathsRaw = String.fromEnvironment(
    'ACTIVITY_QR_ALLOWED_PATHS',
    defaultValue: '/qrcode,/qrcode/sign',
  );

  static Set<String> get activityQrAllowedPaths {
    final paths = activityQrAllowedPathsRaw
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet();
    final basePath = activityQrBaseUri.path;
    if (basePath.isNotEmpty) {
      paths.add(basePath);
    }
    return paths;
  }

  static const activityUserSignKey = String.fromEnvironment(
    'ACTIVITY_USER_SIGN_KEY',
    defaultValue: 'EXAMPLE_ACTIVITY_SIGN_KEY_32BYTE',
  );

  static const activityQrCipherKey = String.fromEnvironment(
    'ACTIVITY_QR_CIPHER_KEY',
    defaultValue: 'EXAMPLE_QR_CIPHER_KEY_32_BYTES!!',
  );

  static const courseApiBaseUrl = String.fromEnvironment(
    'COURSE_API_BASE_URL',
    defaultValue: 'https://course.example.invalid',
  );

  static String get courseApiHost => Uri.parse(courseApiBaseUrl).host;

  static const courseAppId = String.fromEnvironment(
    'COURSE_APP_ID',
    defaultValue: 'example-course-app',
  );

  static const courseSignKey = String.fromEnvironment(
    'COURSE_SIGN_KEY',
    defaultValue: 'EXAMPLE_COURSE_HMAC_MD5_TEST_KEY',
  );

  static const updateCheckEndpoint = String.fromEnvironment(
    'UPDATE_CHECK_ENDPOINT',
    defaultValue: '',
  );

  static const openIdGuideUrl = String.fromEnvironment(
    'OPENID_GUIDE_URL',
    defaultValue: 'https://docs.example.invalid/guides/openid.md',
  );

  static const contactEmail = String.fromEnvironment(
    'CONTACT_EMAIL',
    defaultValue: '',
  );
}
