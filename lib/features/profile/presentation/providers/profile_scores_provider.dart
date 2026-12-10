import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/profile_scores.dart';
import '../../data/repositories/profile_scores_repository.dart';

final profileScoresRepositoryProvider = Provider<ProfileScoresRepository>(
  (ref) => ProfileScoresRepository(ref.watch(dioClientProvider).dio),
);

Duration? _noRetry(int count, Object error) => null;

Future<T> _readScores<T>(
  Ref ref,
  Future<T> Function(ProfileScoresRepository, ScoreRequest) read,
) async {
  final auth = ref.watch(authProvider.future);
  final repository = ref.watch(profileScoresRepositoryProvider);
  final cancel = CancelToken();
  ref.onDispose(cancel.cancel);
  final session = await auth;
  if (!ref.mounted || session == null) throw const ApiException('请先登录。');

  bool current() =>
      ref.mounted && identical(session, ref.read(authProvider).asData?.value);

  final result = await read(repository, (
    cancel: cancel,
    guard: (token) => current() && token == session.jwtToken,
  ));
  if (!current()) throw const ApiException('登录状态已改变，请重新加载。');
  return result;
}

final profileScoreOverviewProvider = FutureProvider.autoDispose<ScoreOverview>(
  (ref) =>
      _readScores(ref, (repository, request) => repository.overview(request)),
  retry: _noRetry,
);

/// Null denotes the service's questionnaire gate.
final pointSummaryProvider = FutureProvider.autoDispose
    .family<PointSummary?, ScoreBoard>(
      (ref, board) => _readScores(ref, (repository, request) async {
        if (!await repository.isUnlocked(board, request)) return null;
        return repository.summary(board, request);
      }),
      retry: _noRetry,
    );

/// The same year data drives the overview tile and the yearly results page.
final fitnessResultsProvider = FutureProvider.autoDispose<List<FitnessYear>?>(
  (ref) => _readScores(ref, (repository, request) async {
    if (!await repository.isUnlocked(ScoreBoard.fitness, request)) return null;
    return repository.fitness(request);
  }),
  retry: _noRetry,
);

typedef PointPageQuery = ({ScoreBoard board, String id, String type, int page});

final pointPageProvider = FutureProvider.autoDispose
    .family<PointPage, PointPageQuery>(
      (ref, query) => _readScores(
        ref,
        (repository, request) => repository.points(
          query.board,
          id: query.id,
          type: query.type,
          page: query.page,
          request: request,
        ),
      ),
      retry: _noRetry,
    );
