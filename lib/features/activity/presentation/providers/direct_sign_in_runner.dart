import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/activity_sign_in.dart';
import 'activity_provider.dart';
import 'activity_sign_in_provider.dart';
import 'android_location_service.dart';

/// Implementations must obtain a fresh device position in GCJ-02, with consent.
abstract interface class SignInLocationSource {
  Future<SignInLocation> current();
}

abstract interface class CancelableSignInLocationSource {
  Future<void> cancel();
}

class _UnavailableLocationSource implements SignInLocationSource {
  const _UnavailableLocationSource();
  @override
  Future<SignInLocation> current() async =>
      throw const ApiException('当前设备尚未配置定位服务。');
}

final signInLocationSourceProvider = Provider<SignInLocationSource>(
  (ref) => ref.read(androidLocationServiceProvider).supported
      ? ref.read(androidLocationServiceProvider)
      : const _UnavailableLocationSource(),
);
final directSignInRunnerProvider = Provider<DirectSignInRunner>(
  (ref) => DirectSignInRunner(ref),
);

/// One foreground preparation per account/activity. A fresh button read after
/// location acquisition prevents an old displayed status authorizing a write.
class DirectSignInRunner {
  DirectSignInRunner(
    this._ref, {
    this.locationTimeout = const Duration(seconds: 9),
  });
  final Ref _ref;
  final Duration locationTimeout;
  final _preparing = <(String, int)>{};

  Future<SignInResult> begin({
    required int activityId,
    required bool Function() isActive,
  }) async {
    if (!_ref.mounted) {
      return const SignInResult(SignInResultKind.blocked, message: '当前无法开始签到。');
    }
    final session = _ref.read(authProvider).asData?.value;
    if (session == null ||
        session.jwtToken.isEmpty ||
        activityId <= 0 ||
        !isActive()) {
      return const SignInResult(SignInResultKind.blocked, message: '当前无法开始签到。');
    }
    final key = (session.openId, activityId);
    if (!_preparing.add(key)) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '正在准备签到，请稍候。',
      );
    }
    bool current() =>
        _ref.mounted &&
        isActive() &&
        identical(session, _ref.read(authProvider).asData?.value);
    var writeStarted = false;
    try {
      final point = await _ref
          .read(signInLocationSourceProvider)
          .current()
          .timeout(locationTimeout);
      if (!current()) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '页面或登录状态已变化，请重新操作。',
        );
      }
      final result = await _ref
          .read(activityRepositoryProvider)
          .fetchSignButton(
            '$activityId',
            tokenGuard: (token) => current() && token == session.jwtToken,
          );
      if (!current()) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '页面或登录状态已变化，请重新操作。',
        );
      }
      final button = switch (result) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      final signId = button.id;
      if (button.buttonType != 1 ||
          button.buttonStatus != 2 ||
          button.isHide != 0 ||
          signId == null ||
          signId <= 0) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '当前批次不支持直接定位签到，请刷新活动信息。',
        );
      }
      if (!current()) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '页面或登录状态已变化，请重新操作。',
        );
      }
      writeStarted = true;
      return await _ref
          .read(activitySignInProvider.notifier)
          .submit(
            LocationSignInRequest.detail(
              activityId: activityId,
              signId: signId,
              location: point,
            ),
            canSend: current,
          );
    } on TimeoutException {
      if (writeStarted) {
        return const SignInResult(
          SignInResultKind.uncertain,
          message: '签到结果待确认，请先查询记录。',
        );
      }
      return const SignInResult(
        SignInResultKind.blocked,
        message: '获取定位超时，请重试。',
      );
    } on ApiException catch (error) {
      if (writeStarted) {
        return const SignInResult(
          SignInResultKind.uncertain,
          message: '签到结果待确认，请先查询记录。',
        );
      }
      return SignInResult(SignInResultKind.blocked, message: error.message);
    } catch (_) {
      if (writeStarted) {
        return const SignInResult(
          SignInResultKind.uncertain,
          message: '签到结果待确认，请先查询记录。',
        );
      }
      return const SignInResult(
        SignInResultKind.blocked,
        message: '无法获取定位或签到信息，请重试。',
      );
    } finally {
      _preparing.remove(key);
    }
  }
}
