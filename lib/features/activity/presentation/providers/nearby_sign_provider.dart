import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/nearby_sign_activity.dart';
import '../../domain/activity_sign_in.dart';
import 'activity_provider.dart';
import 'activity_sign_in_provider.dart';
import 'direct_sign_in_runner.dart';

final nearbySignProvider =
    NotifierProvider.autoDispose<
      NearbySignController,
      AsyncValue<List<NearbySignActivity>>?
    >(NearbySignController.new);

class NearbySignController
    extends Notifier<AsyncValue<List<NearbySignActivity>>?> {
  int _generation = 0;
  bool _busy = false;
  CancelToken? _cancel;

  @override
  AsyncValue<List<NearbySignActivity>>? build() {
    ref.listen(authProvider, (_, _) => clear());
    ref.onDispose(() {
      _generation++;
      _cancel?.cancel();
    });
    return null;
  }

  void clear() {
    _generation++;
    _cancel?.cancel();
    _cancel = null;
    state = null;
  }

  Future<SignInResult?> search({
    required bool Function() isActive,
    NearbySignActivity? selected,
  }) async {
    if (_busy || !ref.mounted || !isActive()) {
      return const SignInResult(SignInResultKind.blocked, message: '正在处理，请稍候。');
    }
    final session = ref.read(authProvider).asData?.value;
    if (session == null || session.jwtToken.isEmpty) {
      return const SignInResult(SignInResultKind.blocked, message: '登录状态不可用。');
    }
    _busy = true;
    clear();
    final generation = _generation;
    final cancel = _cancel = CancelToken();
    state = const AsyncLoading();
    bool current() =>
        ref.mounted &&
        generation == _generation &&
        isActive() &&
        identical(session, ref.read(authProvider).asData?.value);
    try {
      final point = await ref
          .read(signInLocationSourceProvider)
          .current()
          .timeout(const Duration(seconds: 9));
      if (!current()) return null;
      final result = await ref
          .read(activityRepositoryProvider)
          .fetchNearbySignActivities(
            point,
            cancelToken: cancel,
            tokenGuard: (token) => current() && token == session.jwtToken,
          );
      if (!current()) return null;
      final items = switch (result) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      if (selected == null) {
        state = AsyncData(items);
        return null;
      }
      final matches = items
          .where(
            (item) =>
                item.activityId == selected.activityId &&
                item.signId == selected.signId &&
                item.buttonType == 1,
          )
          .toList();
      if (selected.buttonType != 1 || matches.length != 1) {
        state = AsyncData(items);
        return const SignInResult(
          SignInResultKind.blocked,
          message: '该签到批次已变化，请重新选择。',
        );
      }
      final submitted = await ref
          .read(activitySignInProvider.notifier)
          .submit(
            LocationSignInRequest.radar(
              activityId: selected.activityId,
              signId: selected.signId,
              location: point,
            ),
            canSend: current,
          );
      if (current()) state = null;
      return current() ? submitted : null;
    } on TimeoutException {
      if (current()) {
        state = AsyncError(
          const ApiException('获取定位超时，请重试。'),
          StackTrace.current,
        );
      }
    } catch (error, stack) {
      if (current()) {
        state = AsyncError(
          error is ApiException ? error : const ApiException('附近活动加载失败，请重试。'),
          stack,
        );
      }
    } finally {
      if (ref.mounted && generation == _generation && !current()) clear();
      if (identical(_cancel, cancel)) _cancel = null;
      _busy = false;
    }
    return null;
  }
}
