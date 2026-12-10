import 'activity_sign_in.dart';
import 'sign_json_truthiness.dart';

enum SignOutSubmitKind { succeeded, uncertain, blocked }

class SignOutSubmitResult {
  const SignOutSubmitResult(this.kind, {this.message});
  final SignOutSubmitKind kind;
  final String? message;
}

/// Parameters observed in the mini app's location pre-check path.
class SignOutLocationRequest {
  SignOutLocationRequest({
    required this.activityId,
    required this.signId,
    required this.location,
    Map<String, Object?> extraParameters = const {},
  }) : extraParameters = Map.unmodifiable(extraParameters) {
    if (activityId <= 0 || signId <= 0) throw ArgumentError('活动或签退批次无效');
  }

  final int activityId;
  final int signId;
  final SignInLocation location;
  final Map<String, Object?> extraParameters;

  Map<String, Object?> toJson() => {
    ...extraParameters,
    'activityId': activityId,
    'signId': signId,
    'latitude': location.latitude,
    'longitude': location.longitude,
    'type': 2,
  };
}

/// Mirrors JavaScript truthiness used by the mini app, not a sign-out result.
class SignOutLocationCheck {
  const SignOutLocationCheck({required this.mayContinue, this.message});

  factory SignOutLocationCheck.fromJsonValue(Object? value, {String? message}) {
    return SignOutLocationCheck(
      mayContinue: signJsonTruthy(value),
      message: message,
    );
  }

  final bool mayContinue;
  final String? message;
}
