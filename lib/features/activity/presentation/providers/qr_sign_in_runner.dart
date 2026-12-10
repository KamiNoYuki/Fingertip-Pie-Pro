import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/activity_sign_in.dart';
import '../../domain/activity_sign_qr.dart';
import 'activity_sign_in_provider.dart';
import 'activity_provider.dart';
import 'direct_sign_in_runner.dart';

final qrSignInRunnerProvider = Provider<QrSignInRunner>(
  (ref) => QrSignInRunner(ref),
);

/// Camera and location consent belong to the caller. No code or location is
/// persisted here; a time offset must be supplied by a separately verified source.
class QrSignInRunner {
  QrSignInRunner(
    this._ref, {
    int Function()? nowMs,
    this.locationTimeout = const Duration(seconds: 9),
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);
  final Ref _ref;
  final int Function() _nowMs;
  final Duration locationTimeout;
  final _preparing = <(String, int, int)>{};

  Future<SignInResult> begin({
    required String scan,
    required ActivityQrEntry entry,
    required int timeDistanceMs,
    required bool Function() isActive,
    String? expectedActivityId,
    Future<bool> Function()? requestLocationPermission,
  }) async {
    if (!_ref.mounted || !isActive()) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '页面已不可用，请重新扫码。',
      );
    }
    final session = _ref.read(authProvider).asData?.value;
    if (session == null || session.jwtToken.isEmpty) {
      return const SignInResult(SignInResultKind.blocked, message: '登录状态不可用。');
    }
    ActivitySignQr decode() => ActivitySignQrDecoder().decode(
      scan,
      entry: entry,
      expectedActivityId: expectedActivityId,
      nowMs: _nowMs(),
      timeDistanceMs: timeDistanceMs,
    );
    bool current() =>
        _ref.mounted &&
        isActive() &&
        identical(session, _ref.read(authProvider).asData?.value);
    final ActivitySignQr qr;
    try {
      qr = decode();
    } on FormatException catch (error) {
      return SignInResult(SignInResultKind.blocked, message: error.message);
    }
    if (qr.buttonType != 1) {
      return const SignInResult(SignInResultKind.blocked, message: '请使用签到二维码。');
    }
    if (qr.freshness == ActivityQrFreshness.expired) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '二维码已失效，请重新扫码。',
      );
    }
    if (!qr.freshness.permitsAttempt) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '二维码时效无法确认，请重新扫码。',
      );
    }
    final key = (
      session.openId,
      int.parse(qr.activityId),
      int.parse(qr.signId),
    );
    if (!_preparing.add(key)) {
      return const SignInResult(SignInResultKind.blocked, message: '正在处理，请稍候。');
    }
    try {
      bool canSend() {
        if (!current()) return false;
        try {
          return decode().freshness.permitsAttempt;
        } catch (_) {
          return false;
        }
      }

      if (!canSend()) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '二维码已失效或页面状态已变化，请重新扫码。',
        );
      }
      Future<int> readDetailMode() async {
        final result = await _ref
            .read(activityRepositoryProvider)
            .fetchSignButton(
              qr.activityId,
              tokenGuard: (token) => canSend() && token == session.jwtToken,
            );
        if (!canSend()) throw const ApiException('二维码已失效或页面状态已变化，请重新扫码。');
        final button = switch (result) {
          Success(:final data) => data,
          Failure(:final exception) => throw exception,
        };
        if (button.id != int.parse(qr.signId) ||
            button.buttonType != 1 ||
            button.buttonStatus != 2 ||
            ![0, 1, 2].contains(button.isHide)) {
          throw const ApiException('当前签到批次或扫码方式无法确认，请刷新后重新扫码。');
        }
        return button.isHide!;
      }

      int? detailMode;
      try {
        if (entry == ActivityQrEntry.detail) {
          detailMode = await readDetailMode();
        }
      } on ApiException catch (error) {
        return SignInResult(SignInResultKind.blocked, message: error.message);
      }
      final requiresLocation = entry == ActivityQrEntry.detail
          ? detailMode == 2
          : QrSignInRequest.scannerRequiresLocation(qr);
      SignInLocation? location;
      if (requiresLocation) {
        bool permission;
        try {
          permission = await requestLocationPermission?.call() ?? false;
        } catch (_) {
          return const SignInResult(
            SignInResultKind.blocked,
            message: '无法确认位置授权，请重新扫码。',
          );
        }
        if (!permission) {
          return const SignInResult(
            SignInResultKind.blocked,
            message: '此二维码需要位置授权。',
          );
        }
        if (!canSend()) {
          return const SignInResult(
            SignInResultKind.blocked,
            message: '二维码已失效或页面状态已变化，请重新扫码。',
          );
        }
        try {
          location = await _ref
              .read(signInLocationSourceProvider)
              .current()
              .timeout(locationTimeout);
        } on TimeoutException {
          return const SignInResult(
            SignInResultKind.blocked,
            message: '获取定位超时，请重新扫码。',
          );
        } on ApiException catch (error) {
          return SignInResult(SignInResultKind.blocked, message: error.message);
        } catch (_) {
          return const SignInResult(
            SignInResultKind.blocked,
            message: '无法获取定位，请重新扫码。',
          );
        }
        if (!canSend()) {
          return const SignInResult(
            SignInResultKind.blocked,
            message: '二维码已失效或页面状态已变化，请重新扫码。',
          );
        }
      }
      if (entry == ActivityQrEntry.detail) {
        try {
          if (await readDetailMode() != detailMode) {
            return const SignInResult(
              SignInResultKind.blocked,
              message: '签到方式已变化，请重新扫码。',
            );
          }
        } on ApiException catch (error) {
          return SignInResult(SignInResultKind.blocked, message: error.message);
        }
      }
      if (!canSend()) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '二维码已失效或页面状态已变化，请重新扫码。',
        );
      }
      final prepared = QrSignInRequest(
        qr: qr,
        requiresLocation: requiresLocation,
        location: location,
      );
      final result = await _ref
          .read(activitySignInProvider.notifier)
          .submit(prepared, canSend: canSend);
      if (!current()) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '页面或登录状态已变化，请查看签到记录。',
        );
      }
      if (result.kind == SignInResultKind.blocked) {
        try {
          if (decode().freshness == ActivityQrFreshness.expired) {
            return const SignInResult(
              SignInResultKind.blocked,
              message: '二维码已失效，请重新扫码。',
            );
          }
        } catch (_) {
          // Preserve the original blocked result if the clock is unavailable.
        }
      }
      return result;
    } finally {
      _preparing.remove(key);
    }
  }
}
