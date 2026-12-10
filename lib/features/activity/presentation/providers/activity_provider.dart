import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers/core_providers.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/activity.dart';
import '../../data/models/activity_detail_snapshot.dart';
import '../../data/models/activity_page.dart';
import '../../data/models/cancellation_check.dart';
import '../../data/models/enrollment_type.dart';
import '../../data/repositories/activity_repository.dart';
import 'activity_detail_requests.dart';
import 'my_activities_provider.dart';

part 'activity_provider.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

final activityDetailRequestsProvider = Provider<ActivityDetailRequests>((ref) {
  final requests = ActivityDetailRequests();
  ref.listen(authProvider, (_, next) {
    if (next is AsyncData) requests.synchronizeAccount(next.value?.openId);
  });
  ref.onDispose(requests.dispose);
  return requests;
});

final activityEnrollmentTypeRequestsProvider =
    Provider<ActivityReadRequests<EnrollmentTypeInfo>>((ref) {
      final requests = ActivityReadRequests<EnrollmentTypeInfo>(
        serializePerAccount: true,
        cancelRunningWhenUnused: true,
      );
      ref.listen(authProvider, (_, next) {
        if (next is AsyncData) requests.synchronizeAccount(next.value?.openId);
      });
      ref.onDispose(requests.dispose);
      return requests;
    });

@Riverpod(keepAlive: true)
ActivityRepository activityRepository(Ref ref) =>
    ActivityRepository(ref.watch(dioClientProvider).dio);

@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<Activity>> activity(Ref ref) async {
  final session = await ref.watch(authProvider.future);
  if (session == null) throw const ApiException('用户未登录，无法加载用户活动。');
  // 唯一数据源是 myActivitiesProvider（U18：失败页码与重试状态由它持有）；
  // 本 provider 只是它的一层 List 视图，不直接调仓库——否则离屏的
  // ProfilePage（IndexedStack 预建分支）与我的活动页会各拉一次。
  // 注意：不能用 ref.watch(myActivitiesProvider.future) 派生——实测
  // invalidate 后，在 build 里读到的 .future 不再完成（派生方会卡在
  // AsyncLoading）；watch 完整 AsyncValue，切换会话或刷新时清空派生列表。
  // 刷新必须 invalidate(myActivitiesProvider)：只 invalidate 本 provider
  // 不会重新请求，只会从 myActivitiesProvider 的当前值重建。
  final state = ref.watch(myActivitiesProvider);
  return switch (state) {
    AsyncData(:final value) => value.records,
    AsyncError(:final error, stackTrace: _) => throw error,
    AsyncLoading() => const [],
  };
}

/// Auto-disposed so capacity and enrollment state are fetched on every entry.
@Riverpod(retry: _noRetry)
Future<ActivityDetailSnapshot> activityDetailSnapshot(
  Ref ref,
  String id,
) async {
  final session = await ref.watch(authProvider.future);
  if (!ref.mounted) throw const ApiException('活动详情请求已取消。');
  if (session == null) throw const ApiException('用户未登录，无法加载活动详情。');
  final requests = ref.watch(activityDetailRequestsProvider);
  final repository = ref.watch(activityRepositoryProvider);
  final key = (accountId: session.openId, activityId: id);
  final future = requests.acquire(key, (token) async {
    final result = await repository.fetchDetailSnapshot(id, cancelToken: token);
    return switch (result) {
      Success(:final data) => data,
      Failure(:final exception) => throw exception,
    };
  });
  ref.onDispose(() => requests.release(key, future));
  return future;
}

@Riverpod(retry: _noRetry)
Future<ActivityPageResult> activityPage(Ref ref, ActivityQuery query) async {
  final result = await ref
      .watch(activityRepositoryProvider)
      .fetchActivityPage(query: query);
  return switch (result) {
    Success(:final data) => data,
    Failure(:final exception) => throw exception,
  };
}

@Riverpod(retry: _noRetry)
Future<CancellationCheck> cancellationCheck(Ref ref, String activityId) async {
  final result = await ref
      .watch(activityRepositoryProvider)
      .checkCancelable(activityId);
  return switch (result) {
    Success(:final data) => data,
    Failure(:final exception) => throw exception,
  };
}

@Riverpod(retry: _noRetry)
class ActivityEnrollmentAvailability extends _$ActivityEnrollmentAvailability {
  static const reuseDuration = Duration(milliseconds: 2200);
  Duration? _successCompletedAt;
  Future<EnrollmentTypeInfo>? _inFlight;
  Future<EnrollmentTypeInfo>? _scheduled;
  ActivityReadRequests<EnrollmentTypeInfo>? _requests;
  DetailRequestKey? _key;
  int _generation = 0;

  int get generation => _generation;

  @override
  Future<EnrollmentTypeInfo> build(String activityId) async {
    invalidateData();
    _key = null;
    _requests = null;
    final generation = _generation;
    ref.onDispose(invalidateData);
    final requests = ref.watch(activityEnrollmentTypeRequestsProvider);
    final repository = ref.watch(activityRepositoryProvider);
    final session = await ref.watch(authProvider.future);
    if (!ref.mounted || generation != _generation) {
      throw const ApiException('报名类型读取已取消。');
    }
    if (session == null) throw const ApiException('用户未登录，无法加载报名类型。');
    _requests = requests;
    _key = (accountId: session.openId, activityId: activityId);
    try {
      return await _load(repository, publish: false);
    } catch (_) {
      // Riverpod still owns the initial build Future. Redirect it to a newer
      // explicit read so its cancellation cannot overwrite that read's loading.
      if (ref.mounted &&
          generation != _generation &&
          ref.read(authProvider).asData?.value?.openId == session.openId) {
        final replacement = _inFlight;
        if (replacement != null) return replacement;
        if (_successCompletedAt != null &&
            state is AsyncData<EnrollmentTypeInfo>) {
          return state.requireValue;
        }
      }
      rethrow;
    }
  }

  /// Only this page's recent successful generation can supply signup data.
  Future<EnrollmentTypeInfo> ensureForEnrollment() {
    final pending = _inFlight;
    if (pending != null) return pending;
    if (_key == null) {
      if (state.isLoading) return future;
      if (ref.read(authProvider).asData?.value != null) {
        return ref.refresh(
          activityEnrollmentAvailabilityProvider(activityId).future,
        );
      }
      return Future.error(const ApiException('用户未登录，无法加载报名类型。'));
    }
    final completedAt = _successCompletedAt;
    if (!state.hasError &&
        state is AsyncData<EnrollmentTypeInfo> &&
        completedAt != null &&
        _requests!.elapsed - completedAt < reuseDuration) {
      return Future.value(state.requireValue);
    }
    return _load(ref.read(activityRepositoryProvider), publish: true);
  }

  /// Keeps display state and cooldowns, but rejects stale in-flight results.
  void invalidateData() {
    _generation++;
    _successCompletedAt = null;
    final scheduled = _scheduled;
    final key = _key;
    if (scheduled != null && key != null) _requests?.cancel(key, scheduled);
    _scheduled = null;
    _inFlight = null;
  }

  Future<EnrollmentTypeInfo> _load(
    ActivityRepository repository, {
    required bool publish,
  }) {
    final requests = _requests!;
    final key = _key!;
    final generation = _generation;
    if (publish) {
      state = const AsyncLoading<EnrollmentTypeInfo>();
    }
    final scheduled = requests.acquire(key, (token) async {
      final result = await repository.fetchEnrollmentType(
        key.activityId,
        cancelToken: token,
      );
      return switch (result) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
    });
    _scheduled = scheduled;
    bool isCurrent() =>
        ref.mounted &&
        generation == _generation &&
        ref.read(authProvider).asData?.value?.openId == key.accountId;
    late final Future<EnrollmentTypeInfo> request;
    request = scheduled
        .then((data) {
          if (!isCurrent()) throw const ApiException('报名类型读取已取消。');
          _successCompletedAt = requests.elapsed;
          if (publish) state = AsyncData(data);
          return data;
        })
        .catchError((Object error, StackTrace stack) {
          if (isCurrent()) {
            _successCompletedAt = null;
            if (publish) {
              state = AsyncError<EnrollmentTypeInfo>(error, stack);
            }
          }
          Error.throwWithStackTrace(error, stack);
        })
        .whenComplete(() {
          requests.release(key, scheduled);
          if (identical(_inFlight, request)) {
            _inFlight = null;
            _scheduled = null;
          }
        });
    _inFlight = request;
    return request;
  }
}
