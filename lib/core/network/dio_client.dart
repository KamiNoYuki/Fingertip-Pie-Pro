import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';
import '../device/user_agent_service.dart';
import '../device/activity_device_info_service.dart';
import 'interceptors/activity_device_info_interceptor.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';
import 'activity_server_clock.dart';
import 'inspector/network_inspector_store.dart';
import 'interceptors/network_inspector_interceptor.dart';
import 'interceptors/user_agent_interceptor.dart';
import 'interceptors/user_sign_interceptor.dart';
import 'interceptors/course_interceptor.dart';

class DioClient {
  DioClient(
    TokenStorage tokenStorage, {
    this.onUnauthorized,
    UserAgentService? userAgentService,
    ActivityDeviceInfoService? activityDeviceInfoService,
    NetworkInspectorStore? networkInspectorStore,
  }) : _userAgentService = userAgentService ?? UserAgentService(),
       dio = Dio(
         BaseOptions(
           baseUrl: AppConstants.apiBaseUrl,
           connectTimeout: const Duration(seconds: 15),
           sendTimeout: const Duration(seconds: 15),
           receiveTimeout: const Duration(seconds: 20),
           contentType: Headers.jsonContentType,
           responseType: ResponseType.json,
           headers: {'Accept': 'application/json'},
         ),
       ) {
    dio.interceptors
      ..add(activityServerClock)
      ..add(UserAgentInterceptor(_userAgentService))
      ..add(
        ActivityDeviceInfoInterceptor(
          activityDeviceInfoService ?? ActivityDeviceInfoService(),
        ),
      )
      ..add(UserSignInterceptor())
      ..add(CourseInterceptor())
      ..add(AuthInterceptor(tokenStorage, onUnauthorized: _handleUnauthorized));
    if (kDebugMode && networkInspectorStore != null) {
      dio.interceptors.add(NetworkInspectorInterceptor(networkInspectorStore));
    }
  }
  final Dio dio;
  final activityServerClock = ActivityServerClock();
  final UserAgentService _userAgentService;
  final Future<void> Function()? onUnauthorized;
  final ValueNotifier<int> unauthorized = ValueNotifier<int>(0);
  String? _unauthorizedToken;
  String? get unauthorizedToken => _unauthorizedToken;

  Future<void> _handleUnauthorized(String token) async {
    _unauthorizedToken = token;
    unauthorized.value++;
    await onUnauthorized?.call();
  }

  void close() {
    _userAgentService.dispose();
    unauthorized.dispose();
    dio.close(force: true);
  }
}
