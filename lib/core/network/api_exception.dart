import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.code, this.statusCode});
  final String message;
  final int? code;
  final int? statusCode;

  factory ApiException.fromDio(DioException error) {
    if (error.error case final ApiException exception) return exception;
    final status = error.response?.statusCode;
    final message = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => '连接超时，请稍后重试。',
      DioExceptionType.connectionError => '无法连接服务器，请检查网络后重试。',
      DioExceptionType.badCertificate => '无法验证服务器的安全证书。',
      DioExceptionType.cancel => '请求已取消。',
      DioExceptionType.badResponse => switch (status) {
        401 || 403 => '登录凭据无效或已过期，请检查后重新登录。',
        429 => '请求过于频繁，请稍后重试。',
        _ => '服务器暂时不可用，请稍后重试。',
      },
      _ => '网络请求失败，请稍后重试。',
    };
    return ApiException(message, statusCode: status);
  }

  @override
  String toString() => message;
}
