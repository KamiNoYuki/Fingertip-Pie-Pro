import 'dart:async';

import 'package:dio/dio.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/activity_detail_snapshot.dart';

typedef DetailRequestKey = ({String accountId, String activityId});

/// Shares pending reads, never completed payloads. Cooldowns survive page exit.
class ActivityReadRequests<T> {
  ActivityReadRequests({
    Duration Function()? elapsed,
    this.serializePerAccount = false,
    this.cancelRunningWhenUnused = false,
  }) {
    final stopwatch = Stopwatch()..start();
    _elapsed = elapsed ?? (() => stopwatch.elapsed);
  }

  static const minimumInterval = Duration(milliseconds: 2200);
  final bool serializePerAccount;
  final bool cancelRunningWhenUnused;
  late final Duration Function() _elapsed;
  final _completedAt = <Object, Duration>{};
  final _pending = <DetailRequestKey, _ReadRequest<T>>{};
  final _running = <Object, _ReadRequest<T>>{};
  bool _disposed = false;

  Duration get elapsed => _elapsed();

  Object _limitKey(DetailRequestKey key) =>
      serializePerAccount ? key.accountId : key;

  Future<T> acquire(
    DetailRequestKey key,
    Future<T> Function(CancelToken token) load,
  ) {
    if (_disposed) return Future.error(const ApiException('活动读取已取消。'));
    final existing = _pending[key];
    if (existing != null) {
      existing.users++;
      return existing.result.future;
    }
    final now = _elapsed();
    _completedAt.removeWhere((_, time) => now - time >= minimumInterval);
    final request = _ReadRequest<T>(load);
    _pending[key] = request;
    _schedule(_limitKey(key));
    return request.result.future;
  }

  void _schedule(Object limitKey) {
    if (_disposed || _running.containsKey(limitKey)) return;
    final entry = _pending.entries
        .where((entry) => _limitKey(entry.key) == limitKey)
        .firstOrNull;
    if (entry == null || entry.value.timer != null) return;
    final key = entry.key;
    final request = entry.value;
    final completedAt = _completedAt[limitKey];
    final delay = completedAt == null
        ? Duration.zero
        : minimumInterval - (_elapsed() - completedAt);
    request.timer = Timer(delay.isNegative ? Duration.zero : delay, () async {
      request.timer = null;
      request.started = true;
      _running[limitKey] = request;
      try {
        final data = await request.load(request.token);
        if (!request.result.isCompleted) request.result.complete(data);
      } catch (error, stack) {
        if (!request.result.isCompleted) {
          request.result.completeError(error, stack);
        }
      } finally {
        if (!_disposed) _completedAt[limitKey] = _elapsed();
        if (identical(_running[limitKey], request)) _running.remove(limitKey);
        if (identical(_pending[key], request)) _pending.remove(key);
        _schedule(limitKey);
      }
    });
  }

  Future<void> waitForCurrent(DetailRequestKey key) async {
    final previous = _pending[key];
    if (previous != null) {
      try {
        await previous.result.future;
      } catch (_) {
        /* The next read is independent. */
      }
    }
  }

  Future<T> acquireAfterMutation(
    DetailRequestKey key,
    Future<T> Function(CancelToken) load,
  ) async {
    await waitForCurrent(key);
    final future = acquire(key, load);
    try {
      return await future;
    } finally {
      release(key, future);
    }
  }

  void release(DetailRequestKey key, Future<T> future) {
    final request = _pending[key];
    if (request == null || !identical(request.result.future, future)) return;
    request.users--;
    // A refresh can immediately attach a replacement provider to this read.
    scheduleMicrotask(() {
      if (identical(_pending[key], request) &&
          request.users == 0 &&
          (!request.started || cancelRunningWhenUnused)) {
        _cancel(key, request);
      }
    });
  }

  /// Invalidated reads cannot be joined by the replacement generation.
  void cancel(DetailRequestKey key, Future<T> future) {
    final request = _pending[key];
    if (request != null && identical(request.result.future, future)) {
      _cancel(key, request);
    }
  }

  void synchronizeAccount(String? accountId) {
    for (final entry in _pending.entries.toList()) {
      if (entry.key.accountId != accountId) _cancel(entry.key, entry.value);
    }
  }

  void _cancel(DetailRequestKey key, _ReadRequest<T> request) {
    request.timer?.cancel();
    request.token.cancel('Activity detail read no longer needed');
    final limitKey = _limitKey(key);
    if (request.started) _completedAt[limitKey] = _elapsed();
    _pending.remove(key);
    if (!request.result.isCompleted) {
      request.result.completeError(const ApiException('活动读取已取消。'));
    }
    _schedule(limitKey);
  }

  void dispose() {
    _disposed = true;
    for (final entry in _pending.entries.toList()) {
      _cancel(entry.key, entry.value);
    }
    _completedAt.clear();
  }
}

class ActivityDetailRequests
    extends ActivityReadRequests<ActivityDetailSnapshot> {
  ActivityDetailRequests({super.elapsed});

  static const minimumInterval = ActivityReadRequests.minimumInterval;
}

class _ReadRequest<T> {
  _ReadRequest(this.load);

  final Future<T> Function(CancelToken token) load;
  final result = Completer<T>();
  final token = CancelToken();
  Timer? timer;
  var users = 1;
  var started = false;
}
