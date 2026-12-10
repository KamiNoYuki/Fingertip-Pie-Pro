// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(activityRepository)
final activityRepositoryProvider = ActivityRepositoryProvider._();

final class ActivityRepositoryProvider
    extends
        $FunctionalProvider<
          ActivityRepository,
          ActivityRepository,
          ActivityRepository
        >
    with $Provider<ActivityRepository> {
  ActivityRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activityRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activityRepositoryHash();

  @$internal
  @override
  $ProviderElement<ActivityRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ActivityRepository create(Ref ref) {
    return activityRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActivityRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActivityRepository>(value),
    );
  }
}

String _$activityRepositoryHash() =>
    r'1938e56923329b14fe12f42d212185004ad7013d';

@ProviderFor(activity)
final activityProvider = ActivityProvider._();

final class ActivityProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Activity>>,
          List<Activity>,
          FutureOr<List<Activity>>
        >
    with $FutureModifier<List<Activity>>, $FutureProvider<List<Activity>> {
  ActivityProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'activityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activityHash();

  @$internal
  @override
  $FutureProviderElement<List<Activity>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Activity>> create(Ref ref) {
    return activity(ref);
  }
}

String _$activityHash() => r'6ea46f74e61365ab32ac5297b54ebbee36ff53a9';

/// Auto-disposed so capacity and enrollment state are fetched on every entry.

@ProviderFor(activityDetailSnapshot)
final activityDetailSnapshotProvider = ActivityDetailSnapshotFamily._();

/// Auto-disposed so capacity and enrollment state are fetched on every entry.

final class ActivityDetailSnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<ActivityDetailSnapshot>,
          ActivityDetailSnapshot,
          FutureOr<ActivityDetailSnapshot>
        >
    with
        $FutureModifier<ActivityDetailSnapshot>,
        $FutureProvider<ActivityDetailSnapshot> {
  /// Auto-disposed so capacity and enrollment state are fetched on every entry.
  ActivityDetailSnapshotProvider._({
    required ActivityDetailSnapshotFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'activityDetailSnapshotProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$activityDetailSnapshotHash();

  @override
  String toString() {
    return r'activityDetailSnapshotProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ActivityDetailSnapshot> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ActivityDetailSnapshot> create(Ref ref) {
    final argument = this.argument as String;
    return activityDetailSnapshot(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ActivityDetailSnapshotProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$activityDetailSnapshotHash() =>
    r'f97693ff2e0cbc9d34cc581cd3d7016cf42ae116';

/// Auto-disposed so capacity and enrollment state are fetched on every entry.

final class ActivityDetailSnapshotFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ActivityDetailSnapshot>, String> {
  ActivityDetailSnapshotFamily._()
    : super(
        retry: _noRetry,
        name: r'activityDetailSnapshotProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Auto-disposed so capacity and enrollment state are fetched on every entry.

  ActivityDetailSnapshotProvider call(String id) =>
      ActivityDetailSnapshotProvider._(argument: id, from: this);

  @override
  String toString() => r'activityDetailSnapshotProvider';
}

@ProviderFor(activityPage)
final activityPageProvider = ActivityPageFamily._();

final class ActivityPageProvider
    extends
        $FunctionalProvider<
          AsyncValue<ActivityPageResult>,
          ActivityPageResult,
          FutureOr<ActivityPageResult>
        >
    with
        $FutureModifier<ActivityPageResult>,
        $FutureProvider<ActivityPageResult> {
  ActivityPageProvider._({
    required ActivityPageFamily super.from,
    required ActivityQuery super.argument,
  }) : super(
         retry: _noRetry,
         name: r'activityPageProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$activityPageHash();

  @override
  String toString() {
    return r'activityPageProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ActivityPageResult> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ActivityPageResult> create(Ref ref) {
    final argument = this.argument as ActivityQuery;
    return activityPage(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ActivityPageProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$activityPageHash() => r'0e7ae66698d0f485504fcb0f07ea2e038ebac2db';

final class ActivityPageFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<ActivityPageResult>, ActivityQuery> {
  ActivityPageFamily._()
    : super(
        retry: _noRetry,
        name: r'activityPageProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ActivityPageProvider call(ActivityQuery query) =>
      ActivityPageProvider._(argument: query, from: this);

  @override
  String toString() => r'activityPageProvider';
}

@ProviderFor(cancellationCheck)
final cancellationCheckProvider = CancellationCheckFamily._();

final class CancellationCheckProvider
    extends
        $FunctionalProvider<
          AsyncValue<CancellationCheck>,
          CancellationCheck,
          FutureOr<CancellationCheck>
        >
    with
        $FutureModifier<CancellationCheck>,
        $FutureProvider<CancellationCheck> {
  CancellationCheckProvider._({
    required CancellationCheckFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'cancellationCheckProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cancellationCheckHash();

  @override
  String toString() {
    return r'cancellationCheckProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CancellationCheck> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CancellationCheck> create(Ref ref) {
    final argument = this.argument as String;
    return cancellationCheck(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CancellationCheckProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cancellationCheckHash() => r'33405d9b64bcb84956b170920d0515a545f63262';

final class CancellationCheckFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<CancellationCheck>, String> {
  CancellationCheckFamily._()
    : super(
        retry: _noRetry,
        name: r'cancellationCheckProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CancellationCheckProvider call(String activityId) =>
      CancellationCheckProvider._(argument: activityId, from: this);

  @override
  String toString() => r'cancellationCheckProvider';
}

@ProviderFor(ActivityEnrollmentAvailability)
final activityEnrollmentAvailabilityProvider =
    ActivityEnrollmentAvailabilityFamily._();

final class ActivityEnrollmentAvailabilityProvider
    extends
        $AsyncNotifierProvider<
          ActivityEnrollmentAvailability,
          EnrollmentTypeInfo
        > {
  ActivityEnrollmentAvailabilityProvider._({
    required ActivityEnrollmentAvailabilityFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'activityEnrollmentAvailabilityProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$activityEnrollmentAvailabilityHash();

  @override
  String toString() {
    return r'activityEnrollmentAvailabilityProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ActivityEnrollmentAvailability create() => ActivityEnrollmentAvailability();

  @override
  bool operator ==(Object other) {
    return other is ActivityEnrollmentAvailabilityProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$activityEnrollmentAvailabilityHash() =>
    r'e30354e2cc1f24c13e4255ac040fe056eff0989e';

final class ActivityEnrollmentAvailabilityFamily extends $Family
    with
        $ClassFamilyOverride<
          ActivityEnrollmentAvailability,
          AsyncValue<EnrollmentTypeInfo>,
          EnrollmentTypeInfo,
          FutureOr<EnrollmentTypeInfo>,
          String
        > {
  ActivityEnrollmentAvailabilityFamily._()
    : super(
        retry: _noRetry,
        name: r'activityEnrollmentAvailabilityProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ActivityEnrollmentAvailabilityProvider call(String activityId) =>
      ActivityEnrollmentAvailabilityProvider._(
        argument: activityId,
        from: this,
      );

  @override
  String toString() => r'activityEnrollmentAvailabilityProvider';
}

abstract class _$ActivityEnrollmentAvailability
    extends $AsyncNotifier<EnrollmentTypeInfo> {
  late final _$args = ref.$arg as String;
  String get activityId => _$args;

  FutureOr<EnrollmentTypeInfo> build(String activityId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<EnrollmentTypeInfo>, EnrollmentTypeInfo>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<EnrollmentTypeInfo>, EnrollmentTypeInfo>,
              AsyncValue<EnrollmentTypeInfo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
