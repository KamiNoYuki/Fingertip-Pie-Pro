import 'package:flutter_riverpod/flutter_riverpod.dart';

enum RegistrationSubmissionPhase {
  validating,
  submitting,
  processing,
  uncertain,
  succeeded,
}

class RegistrationSubmission {
  RegistrationSubmission({
    this.phase = RegistrationSubmissionPhase.validating,
    this.automatic = false,
  });
  final RegistrationSubmissionPhase phase;
  final bool automatic;
}

final activityRegistrationSubmissionProvider =
    NotifierProvider<
      ActivityRegistrationSubmissions,
      Map<(String, String), RegistrationSubmission>
    >(ActivityRegistrationSubmissions.new);

/// Process-only write protection, isolated by account and activity. Leaving a
/// page or logging out cannot prove that an already sent write was cancelled.
class ActivityRegistrationSubmissions
    extends Notifier<Map<(String, String), RegistrationSubmission>> {
  final _queryClock = Stopwatch()..start();
  final _querying = <(String, String)>{};
  final _lastQuery = <(String, String), Duration>{};
  @override
  Map<(String, String), RegistrationSubmission> build() => const {};

  RegistrationSubmission? acquire(
    String accountId,
    String activityId, {
    bool automatic = false,
  }) {
    final key = (accountId, activityId);
    if (state.containsKey(key)) return null;
    final operation = RegistrationSubmission(automatic: automatic);
    state = {...state, key: operation};
    return operation;
  }

  RegistrationSubmission? update(
    String accountId,
    String activityId,
    RegistrationSubmission expected,
    RegistrationSubmissionPhase? phase,
  ) {
    if (!ref.mounted || !identical(state[(accountId, activityId)], expected)) {
      return null;
    }
    final updated = phase == null
        ? null
        : RegistrationSubmission(phase: phase, automatic: expected.automatic);
    final entries = {...state}..remove((accountId, activityId));
    if (updated != null) entries[(accountId, activityId)] = updated;
    state = Map.unmodifiable(entries);
    return updated;
  }

  bool beginQuery(String accountId, String activityId) {
    final key = (accountId, activityId);
    final completed = _lastQuery[key];
    if (_querying.contains(key) ||
        (completed != null &&
            _queryClock.elapsed - completed < const Duration(seconds: 2))) {
      return false;
    }
    _querying.add(key);
    return true;
  }

  void finishQuery(String accountId, String activityId) {
    final key = (accountId, activityId);
    _querying.remove(key);
    _lastQuery[key] = _queryClock.elapsed;
  }
}
