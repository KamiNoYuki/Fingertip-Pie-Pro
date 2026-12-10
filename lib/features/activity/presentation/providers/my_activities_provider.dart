import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../data/repositories/activity_repository.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'activity_provider.dart';

final myActivitiesProvider =
    AsyncNotifierProvider<MyActivitiesNotifier, MyActivitiesResult>(
      MyActivitiesNotifier.new,
      // 失败不自动重试（与 activityProvider 的 _noRetry 一致）：
      // 刷新失败必须停在错误态等用户手动重试；自动重试会多发请求，
      // 还会在用户无操作时把错误态翻成成功态。
      retry: (retryCount, error) => null,
    );

class MyActivitiesNotifier extends AsyncNotifier<MyActivitiesResult> {
  CancelToken? _retry;

  @override
  Future<MyActivitiesResult> build() async {
    final scope = ref;
    final request = CancelToken();
    scope.onDispose(() {
      request.cancel();
      _retry?.cancel();
      _retry = null;
    });
    final repository = scope.watch(activityRepositoryProvider);
    final session = await scope.watch(authProvider.future);
    if (session == null || !scope.mounted) {
      throw const ApiException('用户未登录，无法加载用户活动。');
    }
    final result = await repository.fetchMyActivitiesDetailed(
      cancelToken: request,
      tokenGuard: (token) => scope.mounted && token == session.jwtToken,
    );
    return switch (result) {
      Success(:final data) => data,
      Failure(:final exception) => throw exception,
    };
  }

  Future<void> retryFailedPage() async {
    final scope = ref;
    final current = state.asData?.value;
    final session = scope.read(authProvider).asData?.value;
    if (_retry != null ||
        current == null ||
        current.failedPage == null ||
        session == null) {
      return;
    }
    final request = _retry = CancelToken();
    try {
      final result = await scope
          .read(activityRepositoryProvider)
          .fetchMyActivitiesDetailed(
            resumeFrom: current,
            cancelToken: request,
            tokenGuard: (token) =>
                scope.mounted &&
                !request.isCancelled &&
                token == session.jwtToken,
          );
      if (!scope.mounted ||
          request.isCancelled ||
          scope.read(authProvider).asData?.value != session) {
        return;
      }
      state = switch (result) {
        Success(:final data) => AsyncData(data),
        Failure(:final exception) => AsyncData(
          MyActivitiesResult(
            records: current.records,
            failedPage: current.failedPage,
            failure: exception,
          ),
        ),
      };
    } finally {
      if (identical(_retry, request)) _retry = null;
    }
  }
}
