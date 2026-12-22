import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/user_identity_verifier.dart';
import '../models/user_model.dart';

class UserRepository {
  const UserRepository(this._dio, this._preferences);

  static const _cacheKey = 'cached_current_user';
  final Dio _dio;
  final SharedPreferences _preferences;

  Future<UserModel?> loadCached({String? cacheIdentity}) async {
    final key = _keyFor(cacheIdentity);
    final raw = _preferences.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      final user = json is Map<String, dynamic>
          ? UserModel.fromJson(json)
          : null;
      if (cacheIdentity != null && user?.openId != cacheIdentity) {
        await _preferences.remove(key);
        return null;
      }
      return user;
    } catch (_) {
      await _preferences.remove(key);
      return null;
    }
  }

  Future<void> saveCached(UserModel user, {String? cacheIdentity}) async {
    await _preferences.setString(
      _keyFor(cacheIdentity),
      jsonEncode(user.toJson()),
    );
  }

  Future<ApiResult<UserModel>> fetchCurrentUser({
    String? cacheIdentity,
    String? sessionToken,
    bool Function()? isCurrent,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.userInfo,
        cancelToken: cancelToken,
        options: sessionToken == null
            ? null
            : Options(
                extra: {
                  AuthInterceptor.tokenGuardKey: (String? token) =>
                      token == sessionToken && isCurrent?.call() != false,
                },
              ),
      );
      final body = response.data;
      if (body == null) {
        return const ApiResult.failure(ApiException('用户信息格式异常，请稍后重试。'));
      }
      final code = body['code'];
      if (code is num && code != 0) {
        return ApiResult.failure(
          ApiException('${body['message'] ?? '获取用户信息失败'}', code: code.toInt()),
        );
      }
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        return const ApiResult.failure(ApiException('用户信息格式异常，请稍后重试。'));
      }
      final parsedUser = UserModel.fromJson(data);
      var user = parsedUser;
      if (cacheIdentity != null) {
        final verifiedUser = verifyUserIdentity(
          user: parsedUser,
          expectedOpenId: cacheIdentity,
          token: _resolveToken(
            sessionToken,
            response.requestOptions.headers['Authorization'] ??
                response.requestOptions.headers['authorization'],
          ),
        );
        if (verifiedUser == null) {
          return const ApiResult.failure(
            ApiException('账号信息与当前登录身份不一致，请退出后重新登录。'),
          );
        }
        user = verifiedUser;
      }
      if (isCurrent?.call() != false) {
        await saveCached(user, cacheIdentity: cacheIdentity);
      }
      return ApiResult.success(user);
    } on DioException catch (error) {
      appLogger.w('user.fetch.network_failure');
      return ApiResult.failure(ApiException.fromDio(error));
    } catch (_) {
      appLogger.w('user.fetch.invalid_response');
      return const ApiResult.failure(ApiException('用户信息格式异常，请稍后重试。'));
    }
  }

  String? _resolveToken(String? sessionToken, Object? authorizationHeader) {
    final direct = sessionToken?.trim();
    if (direct != null && direct.isNotEmpty) return direct;
    if (authorizationHeader is String) {
      final trimmed = authorizationHeader.trim();
      if (trimmed.length > 7 &&
          trimmed.substring(0, 7).toLowerCase() == 'bearer ') {
        final bearerToken = trimmed.substring(7).trim();
        if (bearerToken.isNotEmpty) return bearerToken;
      }
    }
    return null;
  }

  String _keyFor(String? cacheIdentity) {
    final identity = cacheIdentity?.trim();
    return identity == null || identity.isEmpty
        ? _cacheKey
        : '$_cacheKey:$identity';
  }
}
