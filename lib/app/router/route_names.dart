abstract final class RouteNames {
  static const splash = '/splash';
  static const login = '/login';
  static const openIdGuide = '$login/openid-guide';
  static const home = '/home';
  static const registrationQueue = '/registration-queue';
  static const profile = '/profile';
  static const myActivities = '/profile/my-activities';
  static const profileScoreSegment = 'scores';
  static String profileScore(String board) =>
      '$profile/$profileScoreSegment/$board';
  static const signHistory = '/profile/sign-history';
  static const nearbySign = '/profile/nearby-sign';
  static const scanSign = '/profile/scan-sign';
  static const siteRegistration = '/profile/site-registration';
  static const pendingSignOut = '/profile/pending-sign-out';
  static const settings = '/profile/settings';
  static const about = '/profile/settings/about';
  static const licenses = '/profile/settings/about/licenses';
  static const activity = '/activity';
  static const schedule = '/schedule';
  static const networkInspector = '/network-inspector';
}
