import 'dart:io';

import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// Mirrors the mini-app's response-Date offset for activity QR operations.
/// HTTP Date has second precision and is not a trusted clock measurement.
class ActivityServerClock extends Interceptor {
  ActivityServerClock({int Function()? nowMs})
    : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);
  final int Function() _nowMs;
  int _offsetMs = 0;
  bool _hasSample = false;
  int get offsetMs => _offsetMs;
  bool get hasSample => _hasSample;

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final uri = response.requestOptions.uri;
    if (uri.scheme == 'https' && uri.host == AppConfig.activityApiHost) {
      final dates = response.headers.map['date'];
      final date = dates?.length == 1 ? dates!.single : null;
      if (date != null) {
        try {
          final candidate =
              HttpDate.parse(date).millisecondsSinceEpoch - _nowMs();
          if (!_hasSample || (candidate - _offsetMs).abs() > 1000) {
            _offsetMs = candidate;
          }
          _hasSample = true;
        } on HttpException {
          // Missing or malformed Date does not change the last observation.
        }
      }
    }
    handler.next(response);
  }
}
