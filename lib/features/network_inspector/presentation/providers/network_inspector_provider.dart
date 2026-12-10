import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../core/network/inspector/network_inspector_store.dart';
import '../../../../core/network/inspector/network_request_record.dart';

part 'network_inspector_provider.freezed.dart';
part 'network_inspector_provider.g.dart';

enum NetworkStatusFilter { all, success, failed, pending }

@Freezed(toStringOverride: false)
abstract class NetworkInspectorState with _$NetworkInspectorState {
  const factory NetworkInspectorState({
    @Default([]) List<NetworkRequestRecord> records,
    @Default([]) List<String> availableMethods,
    @Default('') String searchQuery,
    String? method,
    @Default(NetworkStatusFilter.all) NetworkStatusFilter statusFilter,
    @Default(0) int totalCount,
  }) = _NetworkInspectorState;
}

@Riverpod(keepAlive: true)
class NetworkInspector extends _$NetworkInspector {
  late NetworkInspectorStore _store;
  StreamSubscription<int>? _subscription;

  @override
  NetworkInspectorState build() {
    _store = ref.watch(networkInspectorStoreProvider);
    _subscription?.cancel();
    _subscription = _store.changes.listen((_) => _refresh());
    ref.onDispose(() => _subscription?.cancel());
    return _compose(const NetworkInspectorState(), records: _store.records);
  }

  void setSearchQuery(String value) {
    state = _compose(state.copyWith(searchQuery: value.trim()));
  }

  void setMethod(String? value) {
    state = _compose(state.copyWith(method: value));
  }

  void setStatusFilter(NetworkStatusFilter value) {
    state = _compose(state.copyWith(statusFilter: value));
  }

  void clear() => _store.clear();

  NetworkRequestRecord? findById(String id) => _store.findById(id);

  void _refresh() {
    if (!ref.mounted) return;
    state = _compose(state, records: _store.records);
  }

  NetworkInspectorState _compose(
    NetworkInspectorState current, {
    List<NetworkRequestRecord>? records,
  }) {
    final allRecords = records ?? _store.records;
    final query = current.searchQuery.toLowerCase();
    final filtered = allRecords
        .where((record) {
          final matchesQuery =
              query.isEmpty ||
              record.url.toLowerCase().contains(query) ||
              record.path.toLowerCase().contains(query) ||
              record.host.toLowerCase().contains(query);
          final matchesMethod =
              current.method == null || record.method == current.method;
          final matchesStatus = switch (current.statusFilter) {
            NetworkStatusFilter.all => true,
            NetworkStatusFilter.success =>
              record.status == NetworkRequestStatus.success,
            NetworkStatusFilter.failed =>
              record.status != NetworkRequestStatus.success &&
                  record.status != NetworkRequestStatus.pending,
            NetworkStatusFilter.pending =>
              record.status == NetworkRequestStatus.pending,
          };
          return matchesQuery && matchesMethod && matchesStatus;
        })
        .toList(growable: false);
    final methods = allRecords.map((record) => record.method).toSet().toList()
      ..sort();
    return current.copyWith(
      records: filtered,
      availableMethods: methods,
      totalCount: allRecords.length,
    );
  }
}
