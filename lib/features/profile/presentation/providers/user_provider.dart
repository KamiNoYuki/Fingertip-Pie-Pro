import 'dart:async';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/user_repository.dart';

part 'user_provider.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

@riverpod
Future<UserRepository> userRepository(Ref ref) async => UserRepository(
  ref.watch(dioClientProvider).dio,
  await ref.watch(sharedPreferencesProvider.future),
);

@Riverpod(keepAlive: true, retry: _noRetry)
class CurrentUser extends _$CurrentUser {
  DateTime? _lastRefresh;
  Future<void>? _refreshInFlight;

  @override
  Future<UserModel?> build() async {
    final lifecycle = ref;
    _lastRefresh = null;
    _refreshInFlight = null;
    final session = await lifecycle.watch(authProvider.future);
    if (session == null || !_isCurrent(lifecycle, session)) return null;
    final verified = lifecycle
        .read(authProvider.notifier)
        .takeVerifiedUser(session);
    if (verified != null) {
      _lastRefresh = DateTime.now();
      unawaited(_cacheVerifiedUser(lifecycle, session, verified));
      return verified;
    }
    final repository = await lifecycle.watch(userRepositoryProvider.future);
    if (!_isCurrent(lifecycle, session)) return null;
    final cached = await repository.loadCached(cacheIdentity: session.openId);
    if (!_isCurrent(lifecycle, session)) return null;
    if (cached != null) {
      unawaited(_runRefresh(lifecycle, session));
      return cached;
    }
    _lastRefresh = DateTime.now();
    final result = await _fetch(lifecycle, session, repository);
    if (!_isCurrent(lifecycle, session)) return null;
    return switch (result) {
      Success(:final data) => data,
      Failure(:final exception) => throw exception,
    };
  }

  Future<void> refresh({bool force = false}) async {
    final lifecycle = ref;
    final session = lifecycle.read(authProvider).asData?.value;
    if (session == null) return;
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    if (state.isLoading) {
      // The initial read owns this request even if the profile opens mid-load.
      await future.then<void>((_) {}, onError: (Object _, StackTrace _) {});
      return;
    }
    if (!force &&
        _lastRefresh != null &&
        DateTime.now().difference(_lastRefresh!) < const Duration(minutes: 2)) {
      return;
    }
    await _runRefresh(lifecycle, session);
  }

  Future<void> _runRefresh(Ref lifecycle, AuthSession session) async {
    final refresh = _refresh(lifecycle, session);
    _refreshInFlight = refresh;
    try {
      await refresh;
    } finally {
      if (identical(_refreshInFlight, refresh)) _refreshInFlight = null;
    }
  }

  Future<void> _refresh(Ref lifecycle, AuthSession session) async {
    _lastRefresh = DateTime.now();
    try {
      final repository = await lifecycle.read(userRepositoryProvider.future);
      if (!_isCurrent(lifecycle, session)) return;
      if (!state.isLoading && state.asData?.value == null) {
        state = const AsyncLoading();
      }
      final result = await _fetch(lifecycle, session, repository);
      if (!_isCurrent(lifecycle, session)) return;
      switch (result) {
        case Success(:final data):
          state = AsyncData(data);
        case Failure(:final exception):
          throw exception;
      }
    } catch (error, stackTrace) {
      if (_isCurrent(lifecycle, session) && state.asData?.value == null) {
        state = AsyncError(error, stackTrace);
      }
    }
  }

  Future<void> _cacheVerifiedUser(
    Ref lifecycle,
    AuthSession session,
    UserModel user,
  ) async {
    try {
      final repository = await lifecycle.read(userRepositoryProvider.future);
      if (_isCurrent(lifecycle, session)) {
        await repository.saveCached(user, cacheIdentity: session.openId);
      }
    } catch (_) {
      // The verified profile remains available when the cache cannot be saved.
    }
  }

  Future<ApiResult<UserModel>> _fetch(
    Ref lifecycle,
    AuthSession session,
    UserRepository repository,
  ) async {
    final cancelToken = CancelToken();
    final removeCancellation = lifecycle.onDispose(cancelToken.cancel);
    try {
      return await repository.fetchCurrentUser(
        cacheIdentity: session.openId,
        sessionToken: session.jwtToken,
        isCurrent: () => _isCurrent(lifecycle, session),
        cancelToken: cancelToken,
      );
    } finally {
      removeCancellation();
    }
  }

  bool _isCurrent(Ref lifecycle, AuthSession session) =>
      lifecycle.mounted &&
      identical(session, lifecycle.read(authProvider).asData?.value);
}

/// A single synchronous projection used by the home/profile shell.
/// Detailed pages should watch [currentUserProvider] directly.
@riverpod
UserModel? user(Ref ref) {
  final session = ref.watch(authProvider).asData?.value;
  if (session == null) return null;
  final detailed = ref.watch(currentUserProvider).asData?.value;
  if (detailed != null) return detailed;
  return UserModel(name: '校园探索者', openId: session.openId);
}
