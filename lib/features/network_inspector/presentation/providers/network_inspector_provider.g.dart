// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_inspector_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(NetworkInspector)
final networkInspectorProvider = NetworkInspectorProvider._();

final class NetworkInspectorProvider
    extends $NotifierProvider<NetworkInspector, NetworkInspectorState> {
  NetworkInspectorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'networkInspectorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$networkInspectorHash();

  @$internal
  @override
  NetworkInspector create() => NetworkInspector();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NetworkInspectorState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NetworkInspectorState>(value),
    );
  }
}

String _$networkInspectorHash() => r'42700794e0f3e9ecda8a96c9907972db6a367a80';

abstract class _$NetworkInspector extends $Notifier<NetworkInspectorState> {
  NetworkInspectorState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<NetworkInspectorState, NetworkInspectorState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<NetworkInspectorState, NetworkInspectorState>,
              NetworkInspectorState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
