import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/security/jwt_claims.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../profile/data/models/user_model.dart';
import '../../../profile/domain/user_identity_verifier.dart';
import '../models/auth_session.dart';
import '../models/login_request.dart';
import '../models/login_response.dart';
import '../models/saved_login_identity.dart';

typedef VerifiedLogin = ({AuthSession session, UserModel user});

class AuthRepository {
  const AuthRepository(
    this._dio,
    this._tokenStorage, {
    this._scheduleRepository,
  });
  final Dio _dio;
  final TokenStorage _tokenStorage;
  final ScheduleRepository? _scheduleRepository;

  Future<AuthSession?> restoreSession() async {
    final session = await _tokenStorage.getSession();
    if (session == null) return null;
    if (_isJwtExpired(session.jwtToken)) {
      await _tokenStorage.clearToken();
      return null;
    }
    return session;
  }

  Future<SavedLoginIdentity?> restoreSavedLoginIdentity() =>
      _tokenStorage.getSavedLoginIdentity();

  Future<ApiResult<VerifiedLogin>> login({
    required String openId,
    String littleOpenId = '',
    String password = '',
  }) async {
    final request = LoginRequest(
      openId: openId.trim(),
      littleOpenId: littleOpenId.trim(),
    );
    if (request.openId.isEmpty) {
      return const ApiResult.failure(ApiException('请填写 OpenId。'));
    }
    if (_scheduleRepository != null && password.trim().isEmpty) {
      return const ApiResult.failure(ApiException('请填写智慧移通登录密码。'));
    }
    final LoginResponse result;
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        AppConstants.loginPath,
        data: request.toJson(),
        options: Options(extra: {AuthInterceptor.requiresAuthKey: false}),
      );
      final json = response.data;
      if (json == null) throw const FormatException();
      result = LoginResponse.fromJson(json);
    } on DioException catch (error) {
      appLogger.w('auth.login.network_failure');
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      appLogger.w('auth.login.invalid_response');
      return const ApiResult.failure(ApiException('服务器返回的数据格式异常，请稍后重试。'));
    }
    if (result.code != 0) {
      return ApiResult.failure(
        ApiException(
          result.message.trim().isEmpty ? '登录失败，请检查输入信息。' : result.message,
          code: result.code,
        ),
      );
    }
    final token = result.data?.trim();
    if (token == null || token.isEmpty) {
      return const ApiResult.failure(ApiException('服务器未返回有效的登录令牌，请重试。'));
    }
    final UserModel user;
    try {
      // Validate the newly issued token before it can replace the saved account.
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.userInfo,
        options: Options(
          extra: {AuthInterceptor.requiresAuthKey: false},
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      final body = response.data;
      if (body == null || body['code'] is! int) {
        throw const FormatException();
      }
      if (body['code'] != 0) {
        return ApiResult.failure(
          ApiException(
            body['message'] is String &&
                    (body['message'] as String).trim().isNotEmpty
                ? body['message'] as String
                : '无法核验登录账号，请重试。',
            code: body['code'] as int,
          ),
        );
      }
      final data = body['data'];
      if (data is! Map<String, dynamic>) throw const FormatException();
      final parsedUser = UserModel.fromJson(data);
      final verifiedUser = verifyUserIdentity(
        user: parsedUser,
        expectedOpenId: request.openId,
        token: token,
        allowTrimmedResponseOpenId: true,
        requireProfileId: true,
      );
      if (verifiedUser == null) {
        throw const FormatException();
      }
      user = verifiedUser;
    } on DioException catch (error) {
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      appLogger.w('auth.login.invalid_account');
      return const ApiResult.failure(ApiException('账号信息异常或与输入不一致，请检查 OpenId。'));
    }
    String? courseToken;
    if (_scheduleRepository case final schedule?) {
      // Historical JWT auth.username is userName. Use the explicit claim
      // or the verified profile's student number.
      final studyNumber =
          JwtClaims.studyNumber(token) ?? user.studyNumber?.trim();
      if (studyNumber == null || studyNumber.isEmpty) {
        return const ApiResult.failure(ApiException('账号未返回学号，无法连接课表。请检查账号绑定。'));
      }
      try {
        courseToken = await schedule.login(
          studentNumber: studyNumber,
          password: password,
        );
      } on ApiException catch (error) {
        return ApiResult.failure(
          ApiException(
            '课表登录失败：${error.message}',
            code: error.code,
            statusCode: error.statusCode,
          ),
        );
      } catch (_) {
        return const ApiResult.failure(ApiException('课表登录失败，请稍后重试。'));
      }
    }
    final session = AuthSession(
      openId: request.openId,
      littleOpenId: request.littleOpenId,
      jwtToken: token,
      password: password,
      courseToken: courseToken,
    );
    try {
      await _tokenStorage.saveToken(
        jwtToken: session.jwtToken,
        openId: session.openId,
        littleOpenId: session.littleOpenId,
        password: session.password,
        courseToken: session.courseToken,
      );
    } catch (_) {
      appLogger.w('auth.login.storage_failure');
      return const ApiResult.failure(ApiException('无法安全保存登录信息，请检查设备后重试。'));
    }
    appLogger.i('auth.login.success');
    return ApiResult.success((session: session, user: user));
  }

  Future<void> logout() => _tokenStorage.clearToken();

  bool _isJwtExpired(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map<String, dynamic>) return false;
      final exp = payload['exp'];
      final seconds = exp is num ? exp.toInt() : int.tryParse('$exp');
      return seconds != null &&
          DateTime.now().millisecondsSinceEpoch >= seconds * 1000;
    } catch (_) {
      // An opaque or non-JWT token is left for the server to validate.
      return false;
    }
  }
}
