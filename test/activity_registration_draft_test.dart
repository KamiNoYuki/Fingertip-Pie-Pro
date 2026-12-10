import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_choices.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_type.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_submission_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ProviderContainer createDraftContainer() => ProviderContainer(
  overrides: [authProvider.overrideWithBuild((_, _) async => null)],
);

void main() {
  ActivityRegistrationDraft draft({
    String activityId = '41032',
    String userId = 'user-a',
    DateTime? updatedAt,
  }) => ActivityRegistrationDraft(
    activityId: activityId,
    currentUserId: userId,
    role: 2,
    enrollWay: 1,
    teamId: 10,
    updatedAt: updatedAt ?? DateTime.now(),
    ruleFingerprint: 'safe-client-fingerprint',
  );

  test('draft is account-isolated and an account switch clears it', () {
    final container = createDraftContainer();
    addTearDown(container.dispose);
    final store = container.read(
      activityRegistrationDraftStoreProvider.notifier,
    );

    store.synchronizeAccount('user-a');
    store.save(draft());
    expect(store.read(activityId: '41032', currentUserId: 'user-a'), isNotNull);
    expect(store.read(activityId: '41032', currentUserId: 'user-b'), isNull);

    store.synchronizeAccount('user-b');
    expect(store.read(activityId: '41032', currentUserId: 'user-a'), isNull);
    expect(container.read(activityRegistrationDraftStoreProvider), isEmpty);
  });

  test('draft expires only after its 24-hour lifetime and can be cleared', () {
    final container = createDraftContainer();
    addTearDown(container.dispose);
    final store = container.read(
      activityRegistrationDraftStoreProvider.notifier,
    );
    final updatedAt = DateTime(2026, 10, 8, 10);
    store.save(draft(updatedAt: updatedAt));

    expect(
      store.read(
        activityId: '41032',
        currentUserId: 'user-a',
        now: updatedAt.add(const Duration(hours: 24)),
      ),
      isNotNull,
    );
    expect(
      store.read(
        activityId: '41032',
        currentUserId: 'user-a',
        now: updatedAt.add(const Duration(hours: 24, milliseconds: 1)),
      ),
      isNull,
    );

    store.save(draft(activityId: '41033', updatedAt: updatedAt));
    store.clearActivity('41033');
    expect(store.read(activityId: '41033', currentUserId: 'user-a'), isNull);
  });

  test('expired entries are removed without storing live server state', () {
    final container = createDraftContainer();
    addTearDown(container.dispose);
    final store = container.read(
      activityRegistrationDraftStoreProvider.notifier,
    );
    final now = DateTime(2026, 10, 8, 10);
    store.save(draft(updatedAt: now.subtract(const Duration(hours: 25))));
    store.save(
      draft(
        activityId: '41033',
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),
    );

    store.clearExpired(now);
    expect(
      store.read(activityId: '41032', currentUserId: 'user-a', now: now),
      isNull,
    );
    expect(
      store.read(activityId: '41033', currentUserId: 'user-a', now: now),
      isNotNull,
    );
  });

  test(
    'signup combinations deduplicate without choosing by remaining capacity',
    () {
      const personal = EnrollmentOption(role: 2, type: 1, totalNumber: 20);
      expect(registrationChoices([personal, personal]), [
        (option: personal, enrollWay: 1),
      ]);
      expect(
        registrationChoices(const [EnrollmentOption(role: 2, type: 3)])
            .map((choice) => choice.enrollWay),
        [1, 2],
      );
      expect(
        registrationChoices(const [
          personal,
          EnrollmentOption(role: 3, type: 1),
        ]).map((choice) => choice.option.role),
        [2, 3],
      );
    },
  );

  for (final rules in <List<EnrollmentOption>>[
    [],
    [const EnrollmentOption(role: 4, type: 1)],
    [const EnrollmentOption(role: 2, type: 4)],
    [const EnrollmentOption(role: 3, type: 2)],
    [
      const EnrollmentOption(role: 2, type: 1, totalNumber: 10),
      const EnrollmentOption(role: 2, type: 1, totalNumber: 20),
    ],
    [
      const EnrollmentOption(role: 2, type: 2, teamSize: 3),
      const EnrollmentOption(role: 2, type: 2, teamSize: 4),
    ],
  ]) {
    test('unknown or conflicting signup rules fail closed: $rules', () {
      expect(() => registrationChoices(rules), throwsFormatException);
    });
  }

  test(
    'invalidated and expired choices keep the requirement to confirm again',
    () {
      final container = createDraftContainer();
      addTearDown(container.dispose);
      final store = container.read(
        activityRegistrationDraftStoreProvider.notifier,
      );
      store.save(draft());
      store.invalidate(activityId: '41032', currentUserId: 'user-a');
      expect(store.read(activityId: '41032', currentUserId: 'user-a'), isNull);
      expect(store.requiresConfirmation('41032', 'user-a'), isTrue);
      store.save(draft());
      expect(store.requiresConfirmation('41032', 'user-a'), isFalse);
      store.read(
        activityId: '41032',
        currentUserId: 'user-a',
        now: DateTime.now().add(const Duration(hours: 25)),
      );
      expect(store.requiresConfirmation('41032', 'user-a'), isTrue);
    },
  );

  test(
    'sent operations survive page consumers and reject outdated updates',
    () {
      final container = createDraftContainer();
      addTearDown(container.dispose);
      final store = container.read(
        activityRegistrationSubmissionProvider.notifier,
      );
      final validation = store.acquire('a', '10')!;
      expect(store.acquire('a', '10'), isNull);
      final sent = store.update(
        'a',
        '10',
        validation,
        RegistrationSubmissionPhase.submitting,
      )!;
      expect(store.update('a', '10', validation, null), isNull);
      expect(store.acquire('a', '10'), isNull);
      expect(store.acquire('b', '10'), isNotNull);
      expect(store.acquire('a', '11'), isNotNull);
      final uncertain = store.update(
        'a',
        '10',
        sent,
        RegistrationSubmissionPhase.uncertain,
      )!;
      expect(store.acquire('a', '10'), isNull);
      expect(store.beginQuery('a', '10'), isTrue);
      expect(store.beginQuery('a', '10'), isFalse);
      store.finishQuery('a', '10');
      expect(store.beginQuery('a', '10'), isFalse);
      store.update('a', '10', uncertain, null);
      expect(store.acquire('a', '10'), isNotNull);
    },
  );
}
