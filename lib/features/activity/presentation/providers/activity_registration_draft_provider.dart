import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/activity_registration_draft.dart';

final activityRegistrationNowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final activityRegistrationDraftStoreProvider =
    NotifierProvider<
      ActivityRegistrationDraftStore,
      Map<String, ActivityRegistrationDraft>
    >(ActivityRegistrationDraftStore.new);

/// Keeps only the current process' non-sensitive registration choices.
///
/// A caller must synchronize the active account before reading or saving. An
/// account switch clears the old account's choices so they cannot be reused by
/// a later session in the same process.
class ActivityRegistrationDraftStore
    extends Notifier<Map<String, ActivityRegistrationDraft>> {
  String? _activeAccountId;
  final Set<String> _requiresConfirmation = {};

  @override
  Map<String, ActivityRegistrationDraft> build() {
    ref.listen(authProvider, (_, next) {
      // Loading and read failures do not identify a different account. Only a
      // resolved session (including an explicit logout) may clear a draft.
      if (next is AsyncData) synchronizeAccount(next.value?.openId);
    });
    _activeAccountId = ref.read(authProvider).asData?.value?.openId;
    return const {};
  }

  void synchronizeAccount(String? accountId) {
    if (_activeAccountId == accountId) return;
    _activeAccountId = accountId;
    _requiresConfirmation.clear();
    state = const {};
  }

  ActivityRegistrationDraft? read({
    required String activityId,
    required String currentUserId,
    DateTime? now,
  }) {
    final draft = state[_key(activityId, currentUserId)];
    if (draft == null) return null;
    if (!draft.belongsTo(currentUserId) ||
        draft.isExpired(now ?? DateTime.now())) {
      invalidate(activityId: activityId, currentUserId: currentUserId);
      return null;
    }
    return draft;
  }

  void save(ActivityRegistrationDraft draft) {
    synchronizeAccount(draft.currentUserId);
    _requiresConfirmation.remove(_key(draft.activityId, draft.currentUserId));
    state = Map.unmodifiable({
      ...state,
      _key(draft.activityId, draft.currentUserId): draft,
    });
  }

  bool requiresConfirmation(String activityId, String accountId) =>
      _requiresConfirmation.contains(_key(activityId, accountId));

  void invalidate({required String activityId, required String currentUserId}) {
    _requiresConfirmation.add(_key(activityId, currentUserId));
    clear(activityId: activityId, currentUserId: currentUserId);
  }

  void acknowledgeChanges(String activityId, String accountId) =>
      _requiresConfirmation.remove(_key(activityId, accountId));

  void clear({required String activityId, required String currentUserId}) {
    final key = _key(activityId, currentUserId);
    if (!state.containsKey(key)) return;
    state = Map.unmodifiable({...state}..remove(key));
  }

  void clearActivity(String activityId) {
    final updated = Map<String, ActivityRegistrationDraft>.from(state)
      ..removeWhere((_, draft) => draft.activityId == activityId);
    if (updated.length != state.length) state = Map.unmodifiable(updated);
  }

  void clearExpired([DateTime? now]) {
    final reference = now ?? DateTime.now();
    final updated = Map<String, ActivityRegistrationDraft>.from(state)
      ..removeWhere((_, draft) => draft.isExpired(reference));
    if (updated.length != state.length) state = Map.unmodifiable(updated);
  }

  static String _key(String activityId, String currentUserId) =>
      '$currentUserId::$activityId';
}
