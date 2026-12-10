import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/user_provider.dart';
import '../../data/models/activity.dart';
import '../../data/models/activity_detail_snapshot.dart';
import '../../domain/activity_registration_draft.dart';
import 'activity_provider.dart';
import 'my_activities_provider.dart';
import 'activity_registration_draft_provider.dart';
import 'activity_registration_runner.dart';
import 'activity_registration_submission_provider.dart';

enum RegistrationTaskStatus {
  waiting,
  queued,
  validating,
  submitting,
  processing,
  uncertain,
  succeeded,
  failed,
  canceled,
  expired,
  missed,
}

class RegistrationTask {
  const RegistrationTask({
    required this.id,
    required this.draft,
    required this.name,
    required this.opensAt,
    required this.endsAt,
    this.coverUrl,
    this.status = RegistrationTaskStatus.waiting,
    this.message,
  });
  final int id;
  final ActivityRegistrationDraft draft;
  final String name;
  final DateTime opensAt;
  final DateTime? endsAt;

  /// 活动封面（`arm()` 时随 Activity 一起存下；队列卡片直接用它，
  /// 不再额外请求详情。活动本身无封面时为 null，卡片显示占位图）。
  final String? coverUrl;
  final RegistrationTaskStatus status;
  final String? message;
  bool get cancellable =>
      status == RegistrationTaskStatus.waiting ||
      status == RegistrationTaskStatus.queued ||
      status == RegistrationTaskStatus.validating;
  bool get unresolved =>
      status == RegistrationTaskStatus.submitting ||
      status == RegistrationTaskStatus.processing ||
      status == RegistrationTaskStatus.uncertain;
  RegistrationTask withStatus(RegistrationTaskStatus value, [String? detail]) =>
      RegistrationTask(
        id: id,
        draft: draft,
        name: name,
        opensAt: opensAt,
        endsAt: endsAt,
        coverUrl: coverUrl,
        status: value,
        message: detail,
      );
  String get label => switch (status) {
    RegistrationTaskStatus.waiting => '等待开启',
    RegistrationTaskStatus.queued => '排队中',
    RegistrationTaskStatus.validating => '校验中',
    RegistrationTaskStatus.submitting => '提交中',
    RegistrationTaskStatus.processing => '处理中',
    RegistrationTaskStatus.uncertain => '结果待确认',
    RegistrationTaskStatus.succeeded => '报名成功',
    RegistrationTaskStatus.failed => '未完成',
    RegistrationTaskStatus.canceled => '已取消',
    RegistrationTaskStatus.expired => '配置已过期',
    RegistrationTaskStatus.missed => '已错过开启',
  };
}

final activityRegistrationQueueProvider =
    NotifierProvider<ActivityRegistrationQueue, List<RegistrationTask>>(
      ActivityRegistrationQueue.new,
    );

class ActivityRegistrationQueue extends Notifier<List<RegistrationTask>> {
  Timer? _timer;
  int _nextId = 0;
  int _session = 0;
  bool _background = false;
  final _workers = <int>{};
  final _querying = <int>{};
  DateTime _now() => ref.read(activityRegistrationNowProvider)();

  @override
  List<RegistrationTask> build() {
    ref.listen(authProvider, (previous, next) {
      if (identical(previous, next)) return;
      _session++;
      _timer?.cancel();
      _workers.clear();
      _querying.clear();
      state = const [];
    });
    ref.listen(activityRegistrationDraftStoreProvider, (_, drafts) {
      var changed = false;
      final updated = state.map((task) {
        if ((task.status == RegistrationTaskStatus.waiting ||
                task.status == RegistrationTaskStatus.queued) &&
            !identical(
              drafts['${task.draft.currentUserId}::${task.draft.activityId}'],
              task.draft,
            )) {
          changed = true;
          return task.withStatus(
            RegistrationTaskStatus.canceled,
            '配置已变化，请重新开启自动报名。',
          );
        }
        return task;
      }).toList();
      if (changed) {
        state = List.unmodifiable(updated);
        _schedule();
      }
    });
    ref.listen(activityRegistrationSubmissionProvider, (_, submissions) {
      var changed = false;
      final updated = state.map((task) {
        if (!task.cancellable && !task.unresolved) return task;
        final submission =
            submissions[(task.draft.currentUserId, task.draft.activityId)];
        if (submission == null ||
            submission.phase == RegistrationSubmissionPhase.validating) {
          return task;
        }
        final status = switch (submission.phase) {
          RegistrationSubmissionPhase.validating =>
            RegistrationTaskStatus.validating,
          RegistrationSubmissionPhase.submitting =>
            RegistrationTaskStatus.submitting,
          RegistrationSubmissionPhase.processing =>
            RegistrationTaskStatus.processing,
          RegistrationSubmissionPhase.uncertain =>
            RegistrationTaskStatus.uncertain,
          RegistrationSubmissionPhase.succeeded =>
            RegistrationTaskStatus.succeeded,
        };
        _workers.remove(task.id);
        if (status == task.status) return task;
        changed = true;
        return task.withStatus(status);
      }).toList();
      if (changed) {
        state = List.unmodifiable(updated);
        scheduleMicrotask(() {
          if (ref.mounted) _dispatch();
        });
      }
    });
    final lifecycle = AppLifecycleListener(
      onStateChange: (value) {
        if (value == AppLifecycleState.hidden ||
            value == AppLifecycleState.paused) {
          background();
        }
        if (value == AppLifecycleState.resumed && _background) resume();
      },
    );
    ref.onDispose(() {
      _timer?.cancel();
      lifecycle.dispose();
    });
    return const [];
  }

  RegistrationTask? taskFor(String activityId) =>
      state.where((task) => task.draft.activityId == activityId).lastOrNull;

  void arm(ActivityRegistrationDraft draft, Activity activity) {
    final opens = activity.enrollBeginAt;
    if (opens == null || !opens.isAfter(_now())) {
      throw const ApiException('报名已开启，请手动报名。');
    }
    if (draft.isExpired(opens)) {
      throw const ApiException('报名开启时间超过配置的24小时有效期，请临近开启时重新配置。');
    }
    if (ref.read(authProvider).asData?.value?.openId != draft.currentUserId) {
      throw const ApiException('登录会话已变化。');
    }
    if (ref.read(activityRegistrationSubmissionProvider).containsKey((
      draft.currentUserId,
      draft.activityId,
    ))) {
      throw const ApiException('已有报名操作，请先查询结果。');
    }
    final previous = taskFor(draft.activityId);
    if (previous?.status == RegistrationTaskStatus.validating) {
      throw const ApiException('原任务正在停止，请稍后重新配置。');
    }
    state = List.unmodifiable([
      ...state.where((task) => task.draft.activityId != draft.activityId),
      RegistrationTask(
        id: ++_nextId,
        draft: draft,
        name: activity.title,
        opensAt: opens,
        endsAt: activity.enrollEndAt,
        coverUrl: activity.coverUrl,
      ),
    ]);
    _trimHistory();
    _schedule();
  }

  int cancel(
    Iterable<RegistrationTask> expected, {
    String message = '自动报名已取消，配置仍保留。',
  }) {
    final ids = {for (final task in expected) task.id};
    var count = 0;
    state = List.unmodifiable(
      state.map((task) {
        final submission = ref.read(
          activityRegistrationSubmissionProvider,
        )[(task.draft.currentUserId, task.draft.activityId)];
        if (!ids.contains(task.id) ||
            !task.cancellable ||
            submission != null &&
                submission.phase != RegistrationSubmissionPhase.validating) {
          return task;
        }
        count++;
        return task.withStatus(RegistrationTaskStatus.canceled, message);
      }),
    );
    _schedule();
    return count;
  }

  void background() {
    _background = true;
  }

  void resume() {
    _background = false;
    final now = _now();
    state = List.unmodifiable(
      state.map(
        (task) =>
            task.status == RegistrationTaskStatus.waiting &&
                !now.isBefore(task.opensAt)
            ? task.withStatus(
                RegistrationTaskStatus.missed,
                '系统暂停期间错过开启，请进入活动详情手动报名。',
              )
            : task,
      ),
    );
    _tick();
  }

  void _set(int id, RegistrationTaskStatus status, [String? message]) {
    if (!ref.mounted) return;
    state = List.unmodifiable(
      state.map(
        (task) => task.id == id ? task.withStatus(status, message) : task,
      ),
    );
  }

  void _tick() {
    if (!ref.mounted) return;
    final now = _now();
    var changed = false;
    final updated = state.map((task) {
      if (task.status != RegistrationTaskStatus.waiting &&
          task.status != RegistrationTaskStatus.queued) {
        return task;
      }
      RegistrationTask? next;
      if (task.draft.isExpired(now)) {
        next = task.withStatus(RegistrationTaskStatus.expired);
      } else if (task.endsAt != null && now.isAfter(task.endsAt!)) {
        next = task.withStatus(RegistrationTaskStatus.missed, '报名已截止。');
      } else if (task.status == RegistrationTaskStatus.waiting &&
          !now.isBefore(task.opensAt)) {
        next =
            _background &&
                now.difference(task.opensAt) > const Duration(seconds: 2)
            ? task.withStatus(
                RegistrationTaskStatus.missed,
                '后台调度延迟，未补交；请手动报名。',
              )
            : task.withStatus(RegistrationTaskStatus.queued);
      }
      changed = changed || next != null;
      return next ?? task;
    }).toList();
    if (changed) state = List.unmodifiable(updated);
    _dispatch();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final waiting =
        state
            .where((task) => task.status == RegistrationTaskStatus.waiting)
            .toList()
          ..sort((a, b) => a.opensAt.compareTo(b.opensAt));
    if (waiting.isEmpty) return;
    final remaining = waiting.first.opensAt.difference(_now());
    // One process timer; only the final second checks the 10ms boundary.
    final delay = remaining <= Duration.zero
        ? Duration.zero
        : remaining <= const Duration(seconds: 1)
        ? (remaining < const Duration(milliseconds: 10)
              ? remaining
              : const Duration(milliseconds: 10))
        : remaining > const Duration(seconds: 30)
        ? const Duration(seconds: 30)
        : remaining - const Duration(seconds: 1);
    _timer = Timer(delay, _tick);
  }

  void _dispatch() {
    final ready =
        state
            .where((task) => task.status == RegistrationTaskStatus.queued)
            .toList()
          ..sort((a, b) {
            final opening = a.opensAt.compareTo(b.opensAt);
            return opening == 0 ? a.id.compareTo(b.id) : opening;
          });
    for (final task in ready) {
      if (_workers.length >= 2) break;
      _workers.add(task.id);
      _set(task.id, RegistrationTaskStatus.validating);
      unawaited(_run(task, _session));
    }
  }

  Future<ActivityDetailSnapshot> _readSnapshot(
    String activityId, {
    bool afterMutation = false,
  }) async {
    final account = ref.read(authProvider).asData?.value?.openId;
    if (account == null) throw const ApiException('登录已失效。');
    final requests = ref.read(activityDetailRequestsProvider);
    final key = (accountId: account, activityId: activityId);
    final repository = ref.read(activityRepositoryProvider);
    final session = _session;
    Future<ActivityDetailSnapshot> load(token) async {
      if (!ref.mounted ||
          session != _session ||
          ref.read(authProvider).asData?.value?.openId != account) {
        throw const ApiException('登录会话已变化。');
      }
      return switch (await repository.fetchDetailSnapshot(
        activityId,
        cancelToken: token,
      )) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
    }

    final future = afterMutation
        ? requests.acquireAfterMutation(key, load)
        : requests.acquire(key, load);
    try {
      return await future;
    } finally {
      requests.release(key, future);
    }
  }

  Future<void> _run(RegistrationTask task, int session) async {
    bool current() =>
        ref.mounted &&
        _session == session &&
        state.any((item) => item.id == task.id);
    void check() {
      if (!current() ||
          !state.any(
            (item) =>
                item.id == task.id &&
                item.status == RegistrationTaskStatus.validating,
          )) {
        throw const ApiException('任务已取消或会话已变化。');
      }
    }

    try {
      check();
      final user = await ref.read(currentUserProvider.future);
      check();
      if (user == null) throw const ApiException('用户资料暂不可用，请手动报名。');
      final outcome = await ref
          .read(activityRegistrationRunnerProvider)
          .run(
            activityId: task.draft.activityId,
            user: user,
            automaticDraft: task.draft,
            loadSnapshot: () => _readSnapshot(task.draft.activityId),
            checkContext: check,
          );
      if (!current()) return;
      final latest = state.firstWhere((item) => item.id == task.id);
      if (latest.status == RegistrationTaskStatus.canceled) return;
      if (outcome == null) {
        _set(task.id, RegistrationTaskStatus.failed, '已有报名操作，请查询结果。');
        return;
      }
      switch (outcome.result) {
        case Success(data: '报名成功'):
          _set(task.id, RegistrationTaskStatus.succeeded);
          await _synchronize(task);
        case Success():
          _set(task.id, RegistrationTaskStatus.processing, '请求已受理，请稍后查询结果。');
        case Failure(:final exception):
          final pending = ref.read(
            activityRegistrationSubmissionProvider,
          )[(task.draft.currentUserId, task.draft.activityId)];
          _set(
            task.id,
            outcome.sent && pending != null
                ? RegistrationTaskStatus.uncertain
                : RegistrationTaskStatus.failed,
            exception.message,
          );
      }
    } catch (error) {
      if (current() &&
          state.firstWhere((item) => item.id == task.id).status !=
              RegistrationTaskStatus.canceled) {
        _set(
          task.id,
          RegistrationTaskStatus.failed,
          error is ApiException ? error.message : '任务未完成，请手动报名。',
        );
      }
    } finally {
      _workers.remove(task.id);
      if (ref.mounted) {
        _dispatch();
        _trimHistory();
      }
    }
  }

  Future<void> _synchronize(RegistrationTask task) async {
    final session = _session;
    bool current() =>
        ref.mounted &&
        _session == session &&
        ref.read(authProvider).asData?.value?.openId ==
            task.draft.currentUserId;
    if (!current()) return;
    try {
      final provider = activityDetailSnapshotProvider(task.draft.activityId);
      if (ref.read(provider.exists)) {
        await ref.read(activityDetailRequestsProvider).waitForCurrent((
          accountId: task.draft.currentUserId,
          activityId: task.draft.activityId,
        ));
        if (!current()) return;
        final subscription = ref.listen(provider, (_, _) {});
        try {
          final latest = await ref.refresh(provider.future);
          if (latest.activity.id != task.draft.activityId) {
            throw const ApiException('活动同步信息不匹配。');
          }
        } finally {
          subscription.close();
        }
      } else {
        await _readSnapshot(task.draft.activityId, afterMutation: true);
      }
      if (!current()) return;
      // 变异后刷新我的活动列表：唯一数据源是 myActivitiesProvider，只
      // invalidate(activityProvider) 不会重新请求（它派生自前者的 future）。
      ref.invalidate(myActivitiesProvider);
      ref.invalidate(activityProvider);
      ref.invalidate(activityPageProvider);
      await ref.read(currentUserProvider.notifier).refresh(force: true);
    } catch (_) {
      if (current()) {
        _set(task.id, RegistrationTaskStatus.succeeded, '报名成功，最新状态同步失败，请稍后刷新。');
      }
    }
  }

  Future<void> query(RegistrationTask task) async {
    if (ref.read(authProvider).asData?.value?.openId !=
            task.draft.currentUserId ||
        !state.any((item) => item.id == task.id)) {
      return;
    }
    if (!task.unresolved || !_querying.add(task.id)) return;
    final session = _session;
    bool current() => ref.mounted && _session == session;
    try {
      final result = await ref
          .read(activityRegistrationRunnerProvider)
          .poll(
            task.draft.activityId,
            task.draft.currentUserId,
            isCurrent: current,
          );
      if (!current()) return;
      final submissions = ref.read(
        activityRegistrationSubmissionProvider.notifier,
      );
      final pending = ref.read(
        activityRegistrationSubmissionProvider,
      )[(task.draft.currentUserId, task.draft.activityId)];
      if (result case Success(data: '报名成功')) {
        if (pending != null) {
          submissions.update(
            task.draft.currentUserId,
            task.draft.activityId,
            pending,
            RegistrationSubmissionPhase.succeeded,
          );
        }
        _set(task.id, RegistrationTaskStatus.succeeded);
        ref
            .read(activityRegistrationDraftStoreProvider.notifier)
            .clear(
              activityId: task.draft.activityId,
              currentUserId: task.draft.currentUserId,
            );
        await _synchronize(task);
      } else {
        _set(
          task.id,
          RegistrationTaskStatus.uncertain,
          result is Failure<String>
              ? result.exception.message
              : '仍在处理中，请稍后查询；不要重复提交。',
        );
      }
    } finally {
      _querying.remove(task.id);
    }
  }

  void _trimHistory() {
    final finished = state
        .where((task) => !task.cancellable && !task.unresolved)
        .toList();
    if (finished.length <= 100) return;
    final remove = finished
        .take(finished.length - 100)
        .map((task) => task.id)
        .toSet();
    state = List.unmodifiable(state.where((task) => !remove.contains(task.id)));
  }
}
