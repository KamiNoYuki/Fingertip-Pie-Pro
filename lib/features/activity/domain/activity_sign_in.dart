import 'activity_sign_qr.dart';

/// Coordinates returned by a verified GCJ-02 location source.
class SignInLocation {
  SignInLocation.gcj02(this.latitude, this.longitude) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('无效的定位坐标');
    }
  }
  final double latitude;
  final double longitude;
}

abstract interface class SignInRequest {
  int get activityId;
  int get signId;
  Map<String, Object?> toJson();
}

/// Parameters for the original mini app's direct-location and radar paths.
class LocationSignInRequest implements SignInRequest {
  LocationSignInRequest.detail({
    required this.activityId,
    required this.signId,
    required this.location,
  }) : isDetail = true {
    _validate();
  }
  LocationSignInRequest.radar({
    required this.activityId,
    required this.signId,
    required this.location,
  }) : isDetail = false {
    _validate();
  }
  @override
  final int activityId;
  @override
  final int signId;
  final SignInLocation location;
  final bool isDetail;
  void _validate() {
    if (activityId <= 0 || signId <= 0) throw ArgumentError('活动或签到批次无效');
  }

  @override
  Map<String, Object> toJson() => {
    'activityId': activityId,
    'signId': signId,
    'type': 2,
    'latitude': location.latitude,
    'longitude': location.longitude,
    if (isDetail) 'buttonType': 1,
  };
}

/// Request shape observed in the mini app; parsing is not authorization.
class QrSignInRequest implements SignInRequest {
  static bool scannerRequiresLocation(ActivitySignQr qr) =>
      switch (qr.payload['isHide']) {
        num value => value == 2,
        String value => int.tryParse(value.trim()) == 2,
        _ => false,
      };

  QrSignInRequest({
    required ActivitySignQr qr,
    required this.requiresLocation,
    SignInLocation? location,
  }) : activityId = int.parse(qr.activityId),
       signId = int.parse(qr.signId),
       _location = location,
       _payload = Map<String, dynamic>.unmodifiable(qr.payload) {
    if (qr.buttonType != 1 || activityId <= 0 || signId <= 0) {
      throw ArgumentError('不是有效的签到批次');
    }
    if (!qr.freshness.permitsAttempt) {
      throw ArgumentError('二维码时效未通过验证');
    }
    if (requiresLocation && location == null) {
      throw ArgumentError('此二维码需要定位');
    }
  }

  @override
  final int activityId;
  @override
  final int signId;
  final SignInLocation? _location;
  final Map<String, dynamic> _payload;
  final bool requiresLocation;

  @override
  Map<String, Object?> toJson() => {
    for (final entry in _payload.entries)
      if (entry.key != 'latitude' && entry.key != 'longitude')
        entry.key: entry.value,
    'activityId': activityId,
    'signId': signId,
    'buttonType': 1,
    'type': requiresLocation ? 3 : 1,
    if (_location != null) 'latitude': _location.latitude,
    if (_location != null) 'longitude': _location.longitude,
  };
}

enum SignInResultKind {
  inFlight,
  succeeded,
  locationRejected,
  rejected,
  uncertain,
  recordObserved,
  blocked,
}

class SignInResult {
  const SignInResult(this.kind, {this.message, this.missingNames});
  final SignInResultKind kind;
  final String? message;

  /// Null means no trustworthy list was available, not necessarily no misses.
  final List<String>? missingNames;
}
