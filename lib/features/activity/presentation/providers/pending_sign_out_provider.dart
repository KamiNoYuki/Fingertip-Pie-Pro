import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/user_provider.dart';
import '../../data/repositories/activity_repository.dart';
import 'activity_provider.dart';

final pendingSignOutProvider = FutureProvider.autoDispose
    .family<PendingSignOutPage, ({int status, int page})>((ref, query) async {
      final sessionFuture = ref.watch(authProvider.future);
      final userFuture = ref.watch(currentUserProvider.future);
      final repository = ref.watch(activityRepositoryProvider);
      final cancel = CancelToken();
      ref.onDispose(cancel.cancel);
      final session = await sessionFuture;
      if (!ref.mounted || session == null) throw const ApiException('请先登录。');
      final user = await userFuture;
      if (!ref.mounted ||
          !identical(session, ref.read(authProvider).asData?.value)) {
        throw const ApiException('登录状态已改变，请重新加载。');
      }
      final schoolId = user?.schoolId;
      if (schoolId == null || schoolId <= 0) {
        throw const ApiException('无法获取学校信息，请刷新个人资料后重试。');
      }
      final result = await repository.fetchPendingSignOut(
        schoolId: schoolId,
        buttonStatus: query.status,
        current: query.page,
        cancelToken: cancel,
        tokenGuard: (token) =>
            ref.mounted &&
            identical(session, ref.read(authProvider).asData?.value) &&
            token == session.jwtToken,
      );
      if (!ref.mounted ||
          !identical(session, ref.read(authProvider).asData?.value)) {
        throw const ApiException('登录状态已改变，请重新加载。');
      }
      return switch (result) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
    }, retry: (count, error) => null);
