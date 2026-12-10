/// Compile-time endpoint path mapping injected via `--dart-define` or
/// `--dart-define-from-file`.
abstract final class ApiEndpoints {
  // Auth & User
  static const login = String.fromEnvironment(
    'API_PATH_LOGIN',
    defaultValue: '/api/v1/auth/login',
  );
  static const userInfo = String.fromEnvironment(
    'API_PATH_USER_INFO',
    defaultValue: '/api/v1/user/info',
  );

  // Activities & Enrollment
  static const activityList = String.fromEnvironment(
    'API_PATH_ACTIVITY_LIST',
    defaultValue: '/api/v1/activities/list',
  );
  static const myActivities = String.fromEnvironment(
    'API_PATH_MY_ACTIVITIES',
    defaultValue: '/api/v1/activities/mine',
  );
  static const activityDetail = String.fromEnvironment(
    'API_PATH_ACTIVITY_DETAIL',
    defaultValue: '/api/v1/activities/detail',
  );
  static const enrollType = String.fromEnvironment(
    'API_PATH_ENROLL_TYPE',
    defaultValue: '/api/v1/activities/enroll-type',
  );
  static const myApplicantInfo = String.fromEnvironment(
    'API_PATH_MY_APPLICANT_INFO',
    defaultValue: '/api/v1/activities/applicant-info',
  );
  static const verifyEnroll = String.fromEnvironment(
    'API_PATH_VERIFY_ENROLL',
    defaultValue: '/api/v1/activities/verify-enroll',
  );
  static const confirmEnroll = String.fromEnvironment(
    'API_PATH_CONFIRM_ENROLL',
    defaultValue: '/api/v1/activities/confirm-enroll',
  );
  static const enrollResult = String.fromEnvironment(
    'API_PATH_ENROLL_RESULT',
    defaultValue: '/api/v1/activities/enroll-result',
  );
  static const cancelEnroll = String.fromEnvironment(
    'API_PATH_CANCEL_ENROLL',
    defaultValue: '/api/v1/activities/cancel-enroll',
  );
  static const checkCancelable = String.fromEnvironment(
    'API_PATH_CHECK_CANCELABLE',
    defaultValue: '/api/v1/activities/check-cancelable',
  );
  static const teamList = String.fromEnvironment(
    'API_PATH_TEAM_LIST',
    defaultValue: '/api/v1/teams/list',
  );
  static const teamVerifyScope = String.fromEnvironment(
    'API_PATH_TEAM_VERIFY_SCOPE',
    defaultValue: '/api/v1/teams/verify-scope',
  );
  static const beforeSiteRegistration = String.fromEnvironment(
    'API_PATH_BEFORE_SITE_REGISTRATION',
    defaultValue: '/api/v1/activities/before-site-registration',
  );
  static const siteRegistration = String.fromEnvironment(
    'API_PATH_SITE_REGISTRATION',
    defaultValue: '/api/v1/activities/site-registration',
  );

  // Sign-in, Sign-out & Evaluation
  static const signActivities = String.fromEnvironment(
    'API_PATH_SIGN_ACTIVITIES',
    defaultValue: '/api/v1/sign/activities',
  );
  static const signActivityPartial = String.fromEnvironment(
    'API_PATH_SIGN_ACTIVITY_PARTIAL',
    defaultValue: '/api/v1/sign/activity-partial',
  );
  static const signInSave = String.fromEnvironment(
    'API_PATH_SIGN_IN_SAVE',
    defaultValue: '/api/v1/sign/in',
  );
  static const signOutBefore = String.fromEnvironment(
    'API_PATH_SIGN_OUT_BEFORE',
    defaultValue: '/api/v1/sign/out-before',
  );
  static const signOutSave = String.fromEnvironment(
    'API_PATH_SIGN_OUT_SAVE',
    defaultValue: '/api/v1/sign/out',
  );
  static const signAuthButtons = String.fromEnvironment(
    'API_PATH_SIGN_AUTH_BUTTONS',
    defaultValue: '/api/v1/sign/auth-buttons',
  );
  static const signNotInButtons = String.fromEnvironment(
    'API_PATH_SIGN_NOT_IN_BUTTONS',
    defaultValue: '/api/v1/sign/not-in-buttons',
  );
  static const signButtonsByActivity = String.fromEnvironment(
    'API_PATH_SIGN_BUTTONS_BY_ACTIVITY',
    defaultValue: '/api/v1/sign/activity-buttons',
  );
  static const signMissButtons = String.fromEnvironment(
    'API_PATH_SIGN_MISS_BUTTONS',
    defaultValue: '/api/v1/sign/miss-buttons',
  );
  static const pendingSignOut = String.fromEnvironment(
    'API_PATH_PENDING_SIGN_OUT',
    defaultValue: '/api/v1/sign/pending-out',
  );
  static const evaluateRules = String.fromEnvironment(
    'API_PATH_EVALUATE_RULES',
    defaultValue: '/api/v1/evaluate/rules',
  );
  static const evaluateMine = String.fromEnvironment(
    'API_PATH_EVALUATE_MINE',
    defaultValue: '/api/v1/evaluate/mine',
  );
  static const fileUpload = String.fromEnvironment(
    'API_PATH_FILE_UPLOAD',
    defaultValue: '/api/v1/files/upload',
  );
  static const signHistoryPage = String.fromEnvironment(
    'API_PATH_SIGN_HISTORY_PAGE',
    defaultValue: '/api/v1/sign/history',
  );
  static const signHistoryButtons = String.fromEnvironment(
    'API_PATH_SIGN_HISTORY_BUTTONS',
    defaultValue: '/api/v1/sign/history-buttons',
  );

  // Profile Scores & Fitness
  static const scoresOverview = String.fromEnvironment(
    'API_PATH_SCORES_OVERVIEW',
    defaultValue: '/api/v1/scores/overview',
  );
  static const questionnaireStatus = String.fromEnvironment(
    'API_PATH_QUESTIONNAIRE_STATUS',
    defaultValue: '/api/v1/scores/questionnaire-status',
  );
  static const scoresPerfectionSummary = String.fromEnvironment(
    'API_PATH_SCORES_PERFECTION_SUMMARY',
    defaultValue: '/api/v1/scores/perfection/summary',
  );
  static const scoresCareerSummary = String.fromEnvironment(
    'API_PATH_SCORES_CAREER_SUMMARY',
    defaultValue: '/api/v1/scores/career/summary',
  );
  static const scoresClassroomSummary = String.fromEnvironment(
    'API_PATH_SCORES_CLASSROOM_SUMMARY',
    defaultValue: '/api/v1/scores/classroom/summary',
  );
  static const scoresPerfectionDetail = String.fromEnvironment(
    'API_PATH_SCORES_PERFECTION_DETAIL',
    defaultValue: '/api/v1/scores/perfection/detail',
  );
  static const scoresCareerDetail = String.fromEnvironment(
    'API_PATH_SCORES_CAREER_DETAIL',
    defaultValue: '/api/v1/scores/career/detail',
  );
  static const scoresClassroomDetail = String.fromEnvironment(
    'API_PATH_SCORES_CLASSROOM_DETAIL',
    defaultValue: '/api/v1/scores/classroom/detail',
  );
  static const scoresFitness = String.fromEnvironment(
    'API_PATH_SCORES_FITNESS',
    defaultValue: '/api/v1/scores/fitness',
  );

  // Course & Schedule
  static const courseLogin = String.fromEnvironment(
    'API_PATH_COURSE_LOGIN',
    defaultValue: '/api/v1/course/login',
  );
  static const courseTermBegin = String.fromEnvironment(
    'API_PATH_COURSE_TERM_BEGIN',
    defaultValue: '/api/v1/course/term-begin',
  );
  static const courseQuery = String.fromEnvironment(
    'API_PATH_COURSE_QUERY',
    defaultValue: '/api/v1/course/classes',
  );
  static const scheduleQuery = String.fromEnvironment(
    'API_PATH_SCHEDULE_QUERY',
    defaultValue: '/api/v1/schedule/query',
  );
  static const scheduleAdd = String.fromEnvironment(
    'API_PATH_SCHEDULE_ADD',
    defaultValue: '/api/v1/schedule/add',
  );
  static const scheduleUpdate = String.fromEnvironment(
    'API_PATH_SCHEDULE_UPDATE',
    defaultValue: '/api/v1/schedule/update',
  );
  static const scheduleDeletePrefix = String.fromEnvironment(
    'API_PATH_SCHEDULE_DELETE_PREFIX',
    defaultValue: '/api/v1/schedule/delete',
  );

  // Update Check
  static const updateVersion = String.fromEnvironment(
    'API_PATH_UPDATE_VERSION',
    defaultValue: '/api/version',
  );
}
