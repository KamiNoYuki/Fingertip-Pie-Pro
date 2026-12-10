import 'package:dio/dio.dart';

import '../inspector/network_inspector_store.dart';

class NetworkInspectorInterceptor extends Interceptor {
  NetworkInspectorInterceptor(this._store);

  final NetworkInspectorStore _store;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    try {
      _store.begin(options);
    } catch (_) {
      // Diagnostics must never change the behavior of the real request.
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    try {
      _store.complete(response);
    } catch (_) {
      // Diagnostics must never change the behavior of the real response.
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    try {
      _store.fail(err);
    } catch (_) {
      // Preserve the original Dio error if diagnostics fail.
    }
    handler.next(err);
  }
}
