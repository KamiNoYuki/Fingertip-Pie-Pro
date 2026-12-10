import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../../../../core/utils/app_logger.dart';
import '../models/activity.dart';
import '../models/activity_sign_status.dart';
import '../models/sign_out_evaluation_rule.dart';
import '../models/my_sign_out_evaluation.dart';
import '../models/nearby_sign_activity.dart';
import '../models/activity_detail_snapshot.dart';
import '../models/activity_detail_metadata.dart';
import '../models/activity_page.dart';
import '../models/activity_team.dart';
import '../models/enrollment_type.dart';
import '../models/enrollment_verification.dart';
import '../models/enrollment_info.dart';
import '../models/cancellation_check.dart';
import '../../domain/activity_sign_in.dart';
import '../../domain/activity_sign_out.dart';
import '../../domain/site_registration_result.dart';

class PendingSignOutActivity {
  const PendingSignOutActivity(this.activity, this.isOrganized);
  final Activity activity;
  final bool? isOrganized;
}

class PendingSignOutPage {
  const PendingSignOutPage({
    required this.records,
    required this.total,
    required this.rawCount,
  });
  final List<PendingSignOutActivity> records;
  final int total;
  final int rawCount;
}

/// 我的活动加载结果（U18）：已加载数据 + 失败页码向上传播。
///
/// `failedPage` 为 null 表示全部页加载成功；非 null 时 `records` 是
/// 失败页之前已加载的部分数据，`failure` 是失败页的异常。
/// 「加载更多失败」重试从 `failedPage` 起续拉（见
/// `myActivitiesProvider`）。
class MyActivitiesResult {
  const MyActivitiesResult({
    required this.records,
    this.failedPage,
    this.failure,
  });

  final List<Activity> records;

  /// 失败的服务端页码（`current`）；全部成功时为 null。
  final int? failedPage;
  final ApiException? failure;

  bool get hasPartialFailure => failedPage != null;
}

class ActivityRepository {
  const ActivityRepository(this._dio);
  final Dio _dio;

  /// The original scanner forwards the decoded site-registration QR object.
  Future<ApiResult<bool>> checkSiteRegistration(
    Map<String, dynamic> payload, {
    required bool Function(String?) tokenGuard,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.beforeSiteRegistration,
        queryParameters: payload,
        cancelToken: cancelToken,
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('site check');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '现场报名检查失败。',
            code: body['code'] as int,
          ),
        );
      }
      final data = body['data'];
      if (data is! Map ||
          !data.containsKey('isSiteRegistration') ||
          !data.containsKey('siteOnRegistrationStatus')) {
        throw const FormatException('site check data');
      }
      bool one(Object? value) =>
          value == true ||
          value == 1 ||
          (value is String && num.tryParse(value.trim()) == 1);
      return ApiResult.success(
        one(data['isSiteRegistration']) &&
            one(data['siteOnRegistrationStatus']),
      );
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('现场报名检查结果异常。'));
    }
  }

  Future<ApiResult<EnrollmentVerification>> verifySiteRegistration({
    required Object activityId,
    required int role,
    required int enrollWay,
    required int userId,
    required int plate,
    required bool Function(String?) tokenGuard,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.verifyEnroll,
        data: {
          'activityId': activityId,
          'role': role,
          'enrollWay': enrollWay,
          'userId': userId,
          'plate': plate,
        },
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('site verification');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '报名预校验失败。',
            code: body['code'] as int,
          ),
        );
      }
      if (body['data'] is! Map<String, dynamic>) {
        throw const FormatException('site verification data');
      }
      return ApiResult.success(
        EnrollmentVerification.fromJson(body['data'] as Map<String, dynamic>),
      );
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('报名预校验结果异常。'));
    }
  }

  Future<SiteRegistrationResult> submitSiteRegistration({
    required Object activityId,
    required int role,
    required int enrollWay,
    required bool Function(String?) tokenGuard,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.siteRegistration,
        data: {'activityId': activityId, 'role': role, 'enrollWay': enrollWay},
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is Map && body['code'] == 0) {
        return const SiteRegistrationResult(
          SiteRegistrationResultKind.succeeded,
        );
      }
      return SiteRegistrationResult(
        SiteRegistrationResultKind.uncertain,
        message: body is Map && body['message'] is String
            ? body['message'] as String
            : '现场报名结果待确认。',
      );
    } on DioException catch (error) {
      if (error.error is RequestGuardRejected) {
        return const SiteRegistrationResult(
          SiteRegistrationResultKind.blocked,
          message: '登录或页面状态已变化。',
        );
      }
      return const SiteRegistrationResult(
        SiteRegistrationResultKind.uncertain,
        message: '现场报名结果待确认。',
      );
    } catch (_) {
      return const SiteRegistrationResult(
        SiteRegistrationResultKind.uncertain,
        message: '现场报名结果待确认。',
      );
    }
  }

  Future<ApiResult<MySignOutEvaluation?>> fetchMySignOutEvaluation(
    int activityId, {
    required bool Function(String?) tokenGuard,
    CancelToken? cancelToken,
  }) async {
    if (activityId <= 0) {
      return const ApiResult.failure(ApiException('活动信息不可用。'));
    }
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.evaluateMine,
        queryParameters: {'activityId': activityId},
        cancelToken: cancelToken,
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('evaluation response');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '我的评价查询失败。',
            code: body['code'] as int,
          ),
        );
      }
      if (!body.containsKey('data')) {
        throw const FormatException('evaluation data');
      }
      final data = body['data'];
      if (data == null) return const ApiResult.success(null);
      if (data is! Map<String, dynamic>) {
        throw const FormatException('evaluation data');
      }
      return ApiResult.success(MySignOutEvaluation.fromJson(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('评价数据异常，请稍后重试。'));
    }
  }

  /// Reads the scanner's minimal signId query; does not submit a sign-in/out.
  Future<ApiResult<SignAuthorizationObservation>> fetchSignAuthorization(
    int signId, {
    required bool Function(String?) tokenGuard,
    CancelToken? cancelToken,
    Map<String, Object?> extraParameters = const {},
  }) async {
    if (signId <= 0) {
      return const ApiResult.failure(ApiException('签到批次无效。'));
    }
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.signAuthButtons,
        queryParameters: {...extraParameters, 'signId': signId},
        cancelToken: cancelToken,
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('authorization response');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '授权状态查询失败。',
            code: body['code'] as int,
          ),
        );
      }
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('authorization data');
      }
      return ApiResult.success(SignAuthorizationObservation.fromJson(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('授权状态数据异常，请稍后重试。'));
    }
  }

  Future<ApiResult<List<NearbySignActivity>>> fetchNearbySignActivities(
    SignInLocation location, {
    required bool Function(String?) tokenGuard,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.signActivities,
        data: {'latitude': location.latitude, 'longitude': location.longitude},
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('nearby sign response');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '附近活动加载失败。',
            code: body['code'] as int,
          ),
        );
      }
      final data = body['data'];
      if (data is! List) throw const FormatException('nearby sign activities');
      final activities = <NearbySignActivity>[];
      for (final item in data) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('nearby sign activity');
        }
        activities.add(NearbySignActivity.fromJson(item));
      }
      return ApiResult.success(List.unmodifiable(activities));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('附近活动数据异常，请稍后重试。'));
    }
  }

  /// Reads raw activity context without assigning meaning to its fields.
  Future<ApiResult<SignOutActivityFields>> fetchSignOutActivityFields(
    int activityId, {
    required bool Function(String?) tokenGuard,
    CancelToken? cancelToken,
  }) async {
    if (activityId <= 0) {
      return const ApiResult.failure(ApiException('活动信息无效。'));
    }
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.signActivityPartial,
        queryParameters: {'id': activityId},
        cancelToken: cancelToken,
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('activity fields response');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '活动信息加载失败。',
            code: body['code'] as int,
          ),
        );
      }
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('activity fields');
      }
      return ApiResult.success(SignOutActivityFields.fromJson(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('活动信息数据异常，请稍后重试。'));
    }
  }

  /// Reads evaluation rules with the supplied query; does not submit sign-out.
  Future<ApiResult<List<SignOutEvaluationRule>>> fetchSignOutEvaluationRules(
    SignOutEvaluationRuleQuery query, {
    required bool Function(String?) tokenGuard,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        ApiEndpoints.evaluateRules,
        queryParameters: query.toQueryParameters(),
        cancelToken: cancelToken,
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('evaluation response');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '评价规则加载失败。',
            code: body['code'] as int,
          ),
        );
      }
      final data = body['data'];
      if (data is! List) throw const FormatException('evaluation rules');
      final rules = <SignOutEvaluationRule>[];
      for (final item in data) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('evaluation rule');
        }
        rules.add(SignOutEvaluationRule.fromJson(item));
      }
      return ApiResult.success(List.unmodifiable(rules));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('评价规则数据异常，请稍后重试。'));
    }
  }

  Future<SignInResult> submitSignIn(
    SignInRequest request, {
    required bool Function(String?) tokenGuard,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.signInSave,
        data: request.toJson(),
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        return const SignInResult(
          SignInResultKind.uncertain,
          message: '签到结果暂无法确认，请先查询签到记录。',
        );
      }
      final code = body['code'] as int;
      final message = body['message'] is String
          ? body['message'] as String
          : null;
      if (code == 0) {
        final data = body['data'];
        final names = data is Map ? data['buttonList'] : null;
        return SignInResult(
          SignInResultKind.succeeded,
          message: message,
          missingNames: names is List && names.every((item) => item is String)
              ? List<String>.unmodifiable(names.cast<String>())
              : null,
        );
      }
      if (code == 101094) {
        return SignInResult(
          SignInResultKind.locationRejected,
          message: message,
        );
      }
      return SignInResult(SignInResultKind.rejected, message: message);
    } on DioException catch (error) {
      if (error.error is RequestGuardRejected) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '请求条件已变化，请重新操作。',
        );
      }
      return const SignInResult(
        SignInResultKind.uncertain,
        message: '签到结果暂无法确认，请先查询签到记录。',
      );
    } catch (_) {
      return const SignInResult(
        SignInResultKind.uncertain,
        message: '签到结果暂无法确认，请先查询签到记录。',
      );
    }
  }

  Future<ApiResult<SignOutWork>> uploadSignOutWork({
    required MultipartFile file,
    required String name,
    required bool isImage,
    required bool Function(String?) tokenGuard,
    required CancelToken cancelToken,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.fileUpload,
        data: FormData.fromMap({'file': file, 'type': isImage ? '1' : '2'}),
        cancelToken: cancelToken,
        options: Options(
          contentType: Headers.multipartFormDataContentType,
          extra: {AuthInterceptor.tokenGuardKey: tokenGuard},
        ),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('work upload response');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '作品上传失败。',
            code: body['code'] as int,
          ),
        );
      }
      final url = body['data'];
      if (url is! String || url.trim().isEmpty) {
        throw const FormatException('work upload URL');
      }
      return ApiResult.success(SignOutWork(url: url, name: name));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('作品上传结果无法确认。'));
    }
  }

  /// Submits only a caller-supplied complete context; it never retries.
  Future<SignOutSubmitResult> submitSignOut(
    SignOutSubmission request, {
    required bool Function(String?) tokenGuard,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.signOutSave,
        data: request.toJson(),
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is Map && body['code'] is int && body['code'] == 0) {
        return SignOutSubmitResult(
          SignOutSubmitKind.succeeded,
          message: body['message'] is String ? body['message'] as String : null,
        );
      }
      return SignOutSubmitResult(
        SignOutSubmitKind.uncertain,
        message: body is Map && body['message'] is String
            ? body['message'] as String
            : '签退结果暂无法确认，请查询记录。',
      );
    } on DioException catch (error) {
      if (error.error is RequestGuardRejected) {
        return const SignOutSubmitResult(
          SignOutSubmitKind.blocked,
          message: '请求条件已变化，请重新操作。',
        );
      }
      return const SignOutSubmitResult(
        SignOutSubmitKind.uncertain,
        message: '签退结果暂无法确认，请查询记录。',
      );
    } catch (_) {
      return const SignOutSubmitResult(
        SignOutSubmitKind.uncertain,
        message: '签退结果暂无法确认，请查询记录。',
      );
    }
  }

  /// This checks location only; it does not submit a sign-out.
  Future<ApiResult<SignOutLocationCheck>> checkSignOutLocation(
    SignOutLocationRequest request, {
    required bool Function(String?) tokenGuard,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.signOutBefore,
        data: request.toJson(),
        cancelToken: cancelToken,
        options: Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body is! Map || body['code'] is! int) {
        throw const FormatException('sign-out location response');
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String ? body['message'] as String : '签退位置校验失败。',
            code: body['code'] as int,
          ),
        );
      }
      if (!body.containsKey('data')) {
        throw const FormatException('sign-out location data');
      }
      return ApiResult.success(
        SignOutLocationCheck.fromJsonValue(
          body['data'],
          message: body['message'] is String ? body['message'] as String : null,
        ),
      );
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('签退位置校验结果异常，请稍后重试。'));
    }
  }

  Future<ApiResult<ActivitySignOutCheck>> checkActivitySignOut(
    String activityId, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.signNotInButtons,
        queryParameters: {'activityId': activityId},
        cancelToken: cancelToken,
        options: tokenGuard == null
            ? null
            : Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      final code = body?['code'];
      if (body == null || code != 0) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '签退情况查询失败。'}',
            code: code is int ? code : null,
          ),
        );
      }
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('sign-out check');
      }
      return ApiResult.success(ActivitySignOutCheck.fromJson(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('签退情况数据异常，请稍后重试。'));
    }
  }

  Future<ApiResult<ActivitySignButton>> fetchSignButton(
    String activityId, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.signButtonsByActivity,
        queryParameters: {'activityId': activityId},
        cancelToken: cancelToken,
        options: tokenGuard == null
            ? null
            : Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      final code = body?['code'];
      if (body == null || code != 0) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '签到状态加载失败。'}',
            code: code is int ? code : null,
          ),
        );
      }
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('sign button');
      }
      return ApiResult.success(ActivitySignButton.fromJson(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('签到状态数据异常，请稍后重试。'));
    }
  }

  Future<ApiResult<List<ActivitySignRecord>>> fetchActivitySignRecords(
    String activityId, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.signMissButtons,
        queryParameters: {'activityId': activityId},
        cancelToken: cancelToken,
        options: tokenGuard == null
            ? null
            : Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      final code = body?['code'];
      if (body == null || code != 0) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '签到记录加载失败。'}',
            code: code is int ? code : null,
          ),
        );
      }
      final data = body['data'];
      if (data is! Map<String, dynamic> || data['buttonList'] is! List) {
        throw const FormatException('sign records');
      }
      final records = <ActivitySignRecord>[];
      for (final item in data['buttonList'] as List) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('sign record');
        }
        records.add(ActivitySignRecord.fromJson(item));
      }
      return ApiResult.success(records);
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('签到记录数据异常，请稍后重试。'));
    }
  }

  Future<ApiResult<PendingSignOutPage>> fetchPendingSignOut({
    required int schoolId,
    required int buttonStatus,
    required int current,
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    if (schoolId <= 0 || ![2, 3].contains(buttonStatus) || current < 1) {
      return const ApiResult.failure(ApiException('待签退查询参数异常。'));
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.pendingSignOut,
        cancelToken: cancelToken,
        options: tokenGuard == null
            ? null
            : Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
        data: {
          'size': 10,
          'current': current,
          'buttonStatus': buttonStatus,
          'schoolId': schoolId,
        },
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null || code != 0) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '待签退活动加载失败。'}',
            code: code is int ? code : null,
          ),
        );
      }
      if (data is! Map<String, dynamic> ||
          data['records'] is! List ||
          _integer(data['total']) == null ||
          _integer(data['total'])! < 0) {
        throw const FormatException('pending sign-out page');
      }
      final raw = data['records'] as List;
      final records = <PendingSignOutActivity>[];
      for (final item in raw) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('pending sign-out record');
        }
        final organized = switch (item['isOrganized']) {
          true || 1 => true,
          false || 0 || null => false,
          _ => null,
        };
        records.add(PendingSignOutActivity(_fromJson(item), organized));
      }
      return ApiResult.success(
        PendingSignOutPage(
          records: records,
          total: _integer(data['total'])!,
          rawCount: raw.length,
        ),
      );
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('待签退活动数据异常，请稍后重试。'));
    }
  }

  Future<ApiResult<List<Activity>>> fetchActivities({
    String keyword = '',
    String startDate = '',
    String actLevel = '',
    String actSmallClassName = '',
    String actBigType = '',
    int status = 4,
    int orderBy = 1,
    int current = 1,
    int size = 100,
    int plate = 1,
  }) async {
    final result = await fetchActivityPage(
      query: ActivityQuery(
        keyword: keyword,
        startDate: startDate,
        actLevel: actLevel,
        actSmallClassName: actSmallClassName,
        actBigType: actBigType,
        status: status,
        orderBy: orderBy,
        size: size,
        plate: plate,
      ),
      current: current,
    );
    return switch (result) {
      Success(:final data) => ApiResult.success(data.records),
      Failure(:final exception) => ApiResult.failure(exception),
    };
  }

  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.activityList,
        data: {
          'startDate': query.startDate,
          'keyword': query.keyword,
          'actLevel': query.actLevel,
          'size': query.size,
          'current': current,
          'plate': query.plate,
          'actSmallClassName': query.actSmallClassName,
          'actBigType': query.actBigType,
          'status': query.status ?? '',
          'orderBy': query.orderBy,
        },
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null || (code is num && code != 0)) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '活动列表加载失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      return ApiResult.success(_parsePage(data, current));
    } on DioException catch (error) {
      appLogger.w('activity.list.network_failure');
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('活动列表格式异常，请稍后重试。'));
    }
  }

  Future<ApiResult<List<Activity>>> fetchMyActivities({int size = 10}) async {
    final result = await fetchMyActivitiesDetailed(size: size);
    return switch (result) {
      Success(:final data) => ApiResult.success(data.records),
      Failure(:final exception) => ApiResult.failure(exception),
    };
  }

  /// 我的活动全量加载，失败状态及页码向上传播（U18）。
  ///
  /// 某页失败且已有数据时返回成功结果（已加载数据保留）并带
  /// `failedPage`/`failure`；首页即失败时返回 Failure。
  Future<ApiResult<MyActivitiesResult>> fetchMyActivitiesDetailed({
    int size = 10,
    MyActivitiesResult? resumeFrom,
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    final recordsById = <String, Activity>{
      for (final activity in resumeFrom?.records ?? const <Activity>[])
        activity.id: activity,
    };
    var current = resumeFrom?.failedPage ?? 1;
    while (cancelToken?.isCancelled != true) {
      final result = await fetchMyActivityPage(
        current: current,
        size: size,
        cancelToken: cancelToken,
        tokenGuard: tokenGuard,
      );
      if (cancelToken?.isCancelled == true) break;
      switch (result) {
        case Success(:final data):
          for (final activity in data.records) {
            recordsById[activity.id] = activity;
          }
          final next = data.current + 1;
          if (data.current >= data.pages || next <= current) {
            return ApiResult.success(
              MyActivitiesResult(
                records: recordsById.values.toList(growable: false),
              ),
            );
          }
          current = next;
        case Failure(:final exception):
          if (recordsById.isEmpty) return ApiResult.failure(exception);
          appLogger.w('activity.my_list.partial_failure');
          return ApiResult.success(
            MyActivitiesResult(
              records: recordsById.values.toList(growable: false),
              failedPage: current,
              failure: exception,
            ),
          );
      }
    }
    return const ApiResult.failure(ApiException('已取消活动列表请求。'));
  }

  /// 我的活动单页加载（U18 重试用：从失败页起续拉）。
  Future<ApiResult<ActivityPageResult>> fetchMyActivityPage({
    required int current,
    required int size,
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.myActivities,
        data: {'status': '', 'way': 1, 'current': current, 'size': size},
        cancelToken: cancelToken,
        options: tokenGuard == null
            ? null
            : Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null ||
          (code is num && code != 0) ||
          data is! Map<String, dynamic>) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '用户活动加载失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      return ApiResult.success(_parsePage(data, current, myActivities: true));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('用户活动格式异常，请稍后重试。'));
    }
  }

  Future<ApiResult<CancellationCheck>> checkCancelable(
    String activityId,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.checkCancelable,
        queryParameters: {'activityId': activityId},
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null || (code is num && code != 0)) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '取消资格加载失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      final map = data is Map<String, dynamic> ? data : null;
      return ApiResult.success(
        CancellationCheck(
          canCancel: data != null && data != false,
          messageList: map?['messageList'] is List
              ? List<dynamic>.from(map!['messageList'] as List)
              : const <dynamic>[],
        ),
      );
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('取消资格数据格式异常，请稍后重试。'));
    }
  }

  Future<ApiResult<EnrollmentInfo>> fetchMyEnrollment(
    String activityId, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.myApplicantInfo,
        queryParameters: {'activityId': activityId},
        cancelToken: cancelToken,
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null ||
          (code is num && code != 0) ||
          data is! Map<String, dynamic>) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '报名信息加载失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      return ApiResult.success(EnrollmentInfo.fromJson(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('报名信息格式异常，请稍后重试。'));
    }
  }

  Future<ApiResult<ActivityDetailSnapshot>> fetchDetailSnapshot(
    String activityId, {
    CancelToken? cancelToken,
  }) async {
    final enrollmentResult = await fetchMyEnrollment(
      activityId,
      cancelToken: cancelToken,
    );
    if (enrollmentResult case Failure(:final exception)) {
      return ApiResult.failure(exception);
    }
    final detailResult = await fetchDetail(
      activityId,
      cancelToken: cancelToken,
    );
    if (detailResult case Failure(:final exception)) {
      return ApiResult.failure(exception);
    }
    return ApiResult.success(
      ActivityDetailSnapshot(
        enrollment: (enrollmentResult as Success<EnrollmentInfo>).data,
        activity: (detailResult as Success<Activity>).data,
      ),
    );
  }

  Future<ApiResult<Activity>> fetchDetail(
    String id, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.activityDetail,
        queryParameters: {'id': id},
        cancelToken: cancelToken,
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null ||
          (code is num && code != 0) ||
          data is! Map<String, dynamic>) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '活动详情加载失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      final rules = data['ruleList'];
      if (rules != null &&
          (rules is! List ||
              rules.any((rule) => rule is! Map<String, dynamic>))) {
        throw const FormatException('activity.ruleList');
      }
      return ApiResult.success(_fromJson(data, detail: true));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('活动详情格式异常，请稍后重试。'));
    }
  }

  Future<ApiResult<EnrollmentTypeInfo>> fetchEnrollmentType(
    String activityId, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.enrollType,
        queryParameters: {'activityId': activityId},
        cancelToken: cancelToken,
        options: tokenGuard == null
            ? null
            : Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null || code != 0 || data is! Map<String, dynamic>) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '报名类型加载失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      return ApiResult.success(EnrollmentTypeInfo.fromJson(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('报名类型格式异常，请稍后重试。'));
    }
  }

  Future<ApiResult<EnrollmentVerification>> verifyEnroll({
    required String activityId,
    required int userId,
    required int plate,
    int role = 2,
    int enrollWay = 1,
    String url = '',
    int? teamId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.verifyEnroll,
        data: {
          'activityId': activityId,
          'role': role,
          'enrollWay': enrollWay,
          'userId': userId,
          'url': url,
          'plate': plate,
          'teamId': ?teamId,
        },
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null || code != 0 || data is! Map<String, dynamic>) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '报名预校验失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      return ApiResult.success(EnrollmentVerification.fromJson(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('报名预校验数据格式异常，请稍后重试。'));
    }
  }

  Future<ApiResult<String>> confirmEnroll({
    required String activityId,
    required int userId,
    required String roleName,
    required int plate,
    int countNumber = 1,
    int femaleNumber = 0,
    int maleNumber = 1,
    int personalNumber = 1,
    int teamNumber = 0,
    int teamTotalNumber = 0,
    int attendNumber = 1,
    int viewNumber = 0,
    int role = 2,
    int enrollWay = 1,
    String url = '',
    String name = '',
    int? teamId,
  }) => _postString(ApiEndpoints.confirmEnroll, {
    'activityId': activityId,
    'countNumber': countNumber,
    'femaleNumber': femaleNumber,
    'maleNumber': maleNumber,
    'personalNumber': personalNumber,
    'teamNumber': teamNumber,
    'teamTotalNumber': teamTotalNumber,
    'attendNumber': attendNumber,
    'viewNumber': viewNumber,
    'userId': userId,
    'role': role,
    'roleName': roleName,
    'enrollWay': enrollWay,
    'url': url,
    'name': name,
    'plate': plate,
    'teamId': ?teamId,
  }, strictEnrollment: true);

  Future<ApiResult<List<ActivityTeam>>> fetchCreatedTeams() async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.teamList,
        data: const {'current': 1, 'size': 99, 'type': 1},
      );
      final body = response.data;
      final data = body?['data'];
      final records = data is Map<String, dynamic> ? data['records'] : null;
      final code = body?['code'];
      if (body == null || (code is num && code != 0) || records is! List) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '团队列表加载失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      return ApiResult.success(
        records
            .whereType<Map<String, dynamic>>()
            .map(ActivityTeam.fromJson)
            .toList(growable: false),
      );
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('团队列表格式异常，请稍后重试。'));
    }
  }

  Future<ApiResult<List<dynamic>>> verifyTeamScope({
    required int teamId,
    required String activityId,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.teamVerifyScope,
        queryParameters: {'teamId': teamId, 'activityId': activityId},
      );
      final body = response.data;
      final data = body?['data'];
      final code = body?['code'];
      if (body == null || (code is num && code != 0) || data is! List) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '团队成员资格校验失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      return ApiResult.success(List<dynamic>.from(data));
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    }
  }

  Future<ApiResult<String>> fetchEnrollResult(String activityId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.enrollResult,
        queryParameters: {'activityId': activityId},
      );
      final body = response.data;
      final code = body?['code'];
      final data = body?['data'];
      final message = '${body?['message'] ?? ''}'.trim();
      if (body == null || code != 0 || data is! String || data.trim().isEmpty) {
        return ApiResult.failure(
          ApiException(
            message.isEmpty || message == '成功' ? '报名结果查询失败' : message,
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      if (data != '报名成功' && data != '报名请求已接收，正在处理中') {
        return ApiResult.failure(ApiException(data));
      }
      return ApiResult.success(data);
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    }
  }

  Future<ApiResult<String>> cancelEnroll({
    required int activityId,
    String cancelReason = '',
  }) => _postString(ApiEndpoints.cancelEnroll, {
    'activityId': activityId,
    'cancelReason': cancelReason,
  });

  Future<ApiResult<String>> _postString(
    String path,
    Map<String, dynamic> data, {
    bool strictEnrollment = false,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(path, data: data);
      final body = response.data;
      final code = body?['code'];
      if (body == null || (code is num && code != 0)) {
        return ApiResult.failure(
          ApiException(
            '${body?['message'] ?? '操作失败'}',
            code: code is num ? code.toInt() : null,
          ),
        );
      }
      if (strictEnrollment) {
        final result = body['data'];
        if (code != 0 ||
            result is! String ||
            (result != '报名成功' && result != '报名请求已接收，正在处理中')) {
          return const ApiResult.failure(ApiException('报名返回结果暂无法确认，请先查询报名状态。'));
        }
        return ApiResult.success(result);
      }
      return ApiResult.success('${body['data'] ?? body['message'] ?? '成功'}');
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      return const ApiResult.failure(ApiException('操作返回数据异常，请查询状态。'));
    }
  }

  Activity _fromJson(Map<String, dynamic> json, {bool detail = false}) {
    final id = _integer(json['id']);
    if (id == null || id <= 0) throw const FormatException('activity.id');
    final mainOrganizers = _names(json['mainOrganizerList']);
    final listOrganizers = detail
        ? const <String>[]
        : _names(json['organizerList']);
    final underOrganizer = _text(json['underOrganizer']);
    final enrollmentRules = _rules(json['ruleList']);
    final total = _integer(json['totalNumber']);
    final applicants = _integer(json['applicantsNumber']);
    return Activity(
      id: '$id',
      title: _text(json['name']) ?? '未命名活动',
      location: detail && _integer(json['siteType']) == 1
          ? _names(json['siteList']).join('、')
          : _text(json['siteName']) ?? '',
      startsAt: _date(json['beginTime']),
      coverUrl: _text(json['pictureUrl']),
      category:
          _text(json['actSmallTypeName']) ??
          _text(json['actBigTypeName']) ??
          '校园活动',
      endsAt: _date(json['endTime']),
      enrollBeginAt: _date(json['enrollBeginTime']),
      enrollEndAt: _date(json['enrollEndTime']),
      status: _integer(json['status']),
      statusName: _text(json['statusName']),
      description: _text(json['blurb']),
      organizer: detail
          ? _text(json['orgName']) ??
                (mainOrganizers.isEmpty ? null : mainOrganizers.join('、'))
          : (listOrganizers.isEmpty ? null : listOrganizers.join('、')),
      levelName: _text(json['actLevelName']),
      smallTypeName: _text(json['actSmallTypeName']),
      activityCode: _text(json['actCode']),
      bigTypeCode: _text(json['bigTypeCode']),
      plate: _integer(json['plate']),
      scope: _integer(json['scope']),
      coOrganizer: _text(json['coOrganizer']),
      underOrganizer: underOrganizer,
      channel: _text(json['channel']),
      mainOrganizers: mainOrganizers,
      organizers: !detail
          ? const []
          : _list(json['organizerList'])
                .whereType<Map<String, dynamic>>()
                .where((contact) => _text(contact['name']) != null)
                .map(ActivityContact.fromJson)
                .toList(growable: false),
      teachers: _names(json['teacherList']),
      enrollmentScopes: _scopeNames(json['orgList']),
      enrollmentRules: enrollmentRules,
      scoreRules: _rules(json['typeRuleList']),
      courses: detail ? _courses(json) : const [],
      totalNumber: total != null && total > 0 ? total : null,
      applicantsNumber: applicants != null && applicants >= 0
          ? applicants
          : null,
      siteRegistrationEnabled: _integer(json['isSiteRegistration']),
      signInCount: _integer(json['signNumber']),
      checkInScoreTimes: _integer(json['checkInScoreTimes']),
      checkOutType: _integer(json['checkOutType']),
      qrCodeType: _integer(json['qrCodeType']),
      signInHidden: _integer(json['isHide']),
      signOuted: _integer(json['signOuted']),
      locationDistance: _integer(json['distance']),
      cancellationEnabled: _integer(json['isCancel']),
      cancellationReviewRequired: _integer(json['isCancelReview']),
      cancellationTimeLimitHours: _integer(json['timeLimit']),
      habitEducation: _integer(json['isHabitEducation']),
      participationType: _integer(json['participationType']),
      labels: _names(json['labelList']),
      canEnroll: json['isEnroll'] is bool ? json['isEnroll'] as bool : null,
      participates: json['isParticipate'] is bool
          ? json['isParticipate'] as bool
          : null,
    );
  }

  static String? _text(dynamic value) {
    final text = value is String ? value.trim() : '';
    return text.isEmpty ? null : text;
  }

  static int? _integer(dynamic value) => switch (value) {
    int number => number,
    num number
        when number.isFinite &&
            number == number.roundToDouble() &&
            number >= -9223372036854775808 &&
            number < 9223372036854775808.0 =>
      number.toInt(),
    String text when RegExp(r'^-?\d+$').hasMatch(text.trim()) => int.tryParse(
      text.trim(),
    ),
    _ => null,
  };

  static List<dynamic> _list(dynamic value) => value is List ? value : const [];

  static List<String> _names(dynamic value) =>
      _list(value)
          .whereType<Map<String, dynamic>>()
          .map((item) => _text(item['name']))
          .whereType<String>()
          .toSet()
          .toList(growable: false);

  static List<ActivityRoleRule> _rules(dynamic value) =>
      _list(value)
          .whereType<Map<String, dynamic>>()
          .map(ActivityRoleRule.fromJson)
          .toList(growable: false);

  static List<ActivityCourse> _courses(Map<String, dynamic> json) {
    final sites = _list(json['siteList']);
    final siteNames = (_text(json['siteName']) ?? '').split(',');
    final siteType = _integer(json['siteType']);
    return [
      for (final (index, item) in _list(json['courseList']).indexed)
        if (item is Map<String, dynamic>)
          ActivityCourse(
            name: _text(item['name']) ?? '',
            startsAt: _date(item['beginTime']),
            endsAt: _date(item['endTime']),
            location:
                _text(item['siteName']) ??
                (siteType == 1 &&
                        index < sites.length &&
                        sites[index] is Map<String, dynamic>
                    ? _text(sites[index]['name'])
                    : siteType == 2 && index < siteNames.length
                    ? _text(siteNames[index])
                    : null) ??
                '',
          ),
    ];
  }

  static List<String> _scopeNames(dynamic value) {
    const keys = [
      'academyName',
      'startYear',
      'educationName',
      'collegeName',
      'majorName',
      'className',
    ];
    final names = <String>[];
    for (final item in _list(value).whereType<Map<String, dynamic>>()) {
      final parts = <String>[];
      for (final key in keys) {
        final name = key == 'startYear'
            ? _integer(item[key])?.toString() ?? _text(item[key])
            : _text(item[key]);
        if (name != null) parts.add(name);
      }
      if (parts.isNotEmpty) names.add(parts.join('-'));
    }
    return names.toList(growable: false);
  }

  ActivityPageResult _parsePage(
    dynamic data,
    int current, {
    bool myActivities = false,
  }) {
    if (data is! Map<String, dynamic> || data['records'] is! List) {
      throw const FormatException('activity.records');
    }
    final raw = data['records'] as List;
    final records = <String, Activity>{};
    for (final item in raw) {
      if (item is! Map<String, dynamic>) {
        appLogger.w('activity.list.invalid_record');
        continue;
      }
      try {
        final activity = _fromJson(item);
        records.putIfAbsent(
          activity.id,
          () => myActivities ? activity.copyWith(participates: true) : activity,
        );
      } on FormatException {
        appLogger.w('activity.list.invalid_record');
      }
    }
    if (raw.isNotEmpty && records.isEmpty) {
      throw const FormatException('activity.records.empty_valid');
    }
    return ActivityPageResult(
      records: records.values.toList(growable: false),
      current: _integer(data['current']) ?? current,
      pages: _integer(data['pages']) ?? 0,
      total: _integer(data['total']) ?? 0,
    );
  }

  static DateTime? _date(dynamic value) {
    if (value is! String) return null;
    final text = value.trim();
    final match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.\d{1,6})?)?(?:[zZ]|[+-]\d{2}:?\d{2})?)?$',
    ).firstMatch(text);
    if (match == null) return null;
    final parts = [for (var i = 1; i <= 6; i++) int.parse(match[i] ?? '0')];
    final calendar = DateTime.utc(parts[0], parts[1], parts[2]);
    if (calendar.year != parts[0] ||
        calendar.month != parts[1] ||
        calendar.day != parts[2] ||
        parts[3] > 23 ||
        parts[4] > 59 ||
        parts[5] > 59) {
      return null;
    }
    final offset = RegExp(r'[+-](\d{2}):?(\d{2})$').firstMatch(text);
    if (offset != null &&
        (int.parse(offset[1]!) > 23 || int.parse(offset[2]!) > 59)) {
      return null;
    }
    return DateTime.tryParse(text);
  }
}
