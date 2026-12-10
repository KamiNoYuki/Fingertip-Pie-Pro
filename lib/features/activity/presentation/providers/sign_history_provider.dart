import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/sign_history_repository.dart';

final signHistoryRepositoryProvider = Provider<SignHistoryRepository>(
  (ref) => SignHistoryRepository(ref.watch(dioClientProvider).dio),
);
Future<T> _readHistory<T>(
  Ref ref,
  Future<T> Function(SignHistoryRepository, CancelToken, bool Function(String?))
  read,
) async {
  final auth = ref.watch(authProvider.future);
  final repository = ref.watch(signHistoryRepositoryProvider);
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  final session = await auth;
  if (!ref.mounted || session == null) throw const ApiException('请先登录。');
  bool current() =>
      ref.mounted && identical(session, ref.read(authProvider).asData?.value);
  final result = await read(
    repository,
    cancel,
    (token) => current() && token == session.jwtToken,
  );
  if (!current()) throw const ApiException('登录状态已改变，请重新加载。');
  return result;
}

final signHistoryPageProvider = FutureProvider.autoDispose
    .family<SignHistoryPageResult, int>(
      (ref, page) => _readHistory(
        ref,
        (repository, cancel, guard) =>
            repository.history(page, cancelToken: cancel, tokenGuard: guard),
      ),
      retry: (count, error) => null,
    );
final signBatchesProvider = FutureProvider.autoDispose
    .family<List<SignBatch>, ({Object activityId, int type})>(
      (ref, key) => _readHistory(
        ref,
        (repository, cancel, guard) => repository.batches(
          key.activityId,
          key.type,
          cancelToken: cancel,
          tokenGuard: guard,
        ),
      ),
      retry: (count, error) => null,
    );
