import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'course_protocol.dart';

/// Emitted only when the request-scoped guard rejects before dispatch.
class RequestGuardRejected extends ApiException {
  const RequestGuardRejected() : super('登录状态已改变，请重新操作。');
}

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage, {this.onUnauthorized});
  static const requiresAuthKey = 'requiresAuth';

  /// Optional request-scoped guard checked against the token actually loaded.
  static const tokenGuardKey = 'activityTokenGuard';
  final TokenStorage _tokenStorage;
  final Future<void> Function(String token)? onUnauthorized;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (CourseProtocol.isCourse(options.uri) ||
        options.extra[requiresAuthKey] == false) {
      handler.next(options);
      return;
    }
    try {
      final token = await _tokenStorage.getToken();
      final guard = options.extra[tokenGuardKey];
      if (guard is bool Function(String?) && !guard(token)) {
        handler.reject(
          DioException(
            requestOptions: options,
            error: const RequestGuardRejected(),
          ),
        );
        return;
      }
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    } catch (_) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ApiException('无法读取登录凭据，请重新登录。'),
        ),
      );
    }
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) async {
    final body = response.data;
    if (body is Map && (body['code'] == 4001 || body['code'] == 4005)) {
      await _invalidateSession(response.requestOptions);
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      await _invalidateSession(err.requestOptions);
    }
    handler.next(err);
  }

  Future<void> _invalidateSession(RequestOptions request) async {
    if (CourseProtocol.isCourse(request.uri)) return;
    if (request.extra[requiresAuthKey] == false) return;
    final authorization = request.headers['Authorization'];
    if (authorization is! String || !authorization.startsWith('Bearer ')) {
      return;
    }
    final token = authorization.substring(7);
    if (token.isEmpty) return;
    try {
      if (await _tokenStorage.clearTokenIfMatches(token)) {
        await onUnauthorized?.call(token);
      }
    } catch (_) {
      // Preserve the original failure when secure storage is unavailable.
    }
  }
}
