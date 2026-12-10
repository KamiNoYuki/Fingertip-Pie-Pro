import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/activity_sign_status.dart';
import '../../data/repositories/activity_repository.dart';
import 'activity_provider.dart';

Future<T> _readSignData<T>(
  Ref ref,
  Future<ApiResult<T>> Function(
    ActivityRepository repository,
    CancelToken cancel,
    bool Function(String?) tokenGuard,
  )
  read,
) async {
  final auth = ref.watch(authProvider.future);
  final repository = ref.watch(activityRepositoryProvider);
  final cancel = CancelToken();
  ref.onDispose(() => cancel.cancel());
  final session = await auth;
  if (!ref.mounted || session == null) throw const ApiException('请先登录。');
  bool tokenGuard(String? token) =>
      ref.mounted &&
      identical(session, ref.read(authProvider).asData?.value) &&
      token == session.jwtToken;
  final result = await read(repository, cancel, tokenGuard);
  if (!ref.mounted ||
      !identical(session, ref.read(authProvider).asData?.value)) {
    throw const ApiException('登录状态已改变，请重新加载。');
  }
  return switch (result) {
    Success(:final data) => data,
    Failure(:final exception) => throw exception,
  };
}

final activitySignButtonProvider = FutureProvider.autoDispose
    .family<ActivitySignButton, String>(
      (ref, id) => _readSignData(
        ref,
        (repository, cancel, guard) => repository.fetchSignButton(
          id,
          cancelToken: cancel,
          tokenGuard: guard,
        ),
      ),
      retry: (count, error) => null,
    );
final activitySignRecordsProvider = FutureProvider.autoDispose
    .family<List<ActivitySignRecord>, String>(
      (ref, id) => _readSignData(
        ref,
        (repository, cancel, guard) => repository.fetchActivitySignRecords(
          id,
          cancelToken: cancel,
          tokenGuard: guard,
        ),
      ),
      retry: (count, error) => null,
    );
final activitySignOutCheckProvider = FutureProvider.autoDispose
    .family<ActivitySignOutCheck, String>(
      (ref, id) => _readSignData(
        ref,
        (repository, cancel, guard) => repository.checkActivitySignOut(
          id,
          cancelToken: cancel,
          tokenGuard: guard,
        ),
      ),
      retry: (count, error) => null,
    );
