import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_sign_status_section.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/sign_in_feedback.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';

class _Location extends AndroidLocationService {
  _Location(super.ref);
  @override
  bool get supported => true;
  @override
  Future<AndroidLocationStatus> status() async =>
      const AndroidLocationStatus(fine: true, coarse: true, enabled: true);
  @override
  Future<void> cancel() async {}
}

class _Runner extends DirectSignInRunner {
  _Runner(super.ref, this.result);
  final Future<SignInResult> result;
  @override
  Future<SignInResult> begin({
    required int activityId,
    required bool Function() isActive,
  }) => result;
}

void main() {
  test(
    'every outcome has a truthful fallback and blank messages are ignored',
    () {
      expect(
        signInFeedbackMessage(const SignInResult(SignInResultKind.succeeded)),
        '签到成功。',
      );
      expect(
        signInFeedbackMessage(
          const SignInResult(SignInResultKind.locationRejected, message: ' '),
        ),
        '定位校验未通过，请联系活动负责人。',
      );
      expect(
        signInFeedbackMessage(const SignInResult(SignInResultKind.uncertain)),
        '签到结果待确认，请查看活动记录。',
      );
      expect(
        signInFeedbackMessage(const SignInResult(SignInResultKind.blocked)),
        contains('无法签到'),
      );
      expect(
        signInFeedbackMessage(
          const SignInResult(SignInResultKind.rejected, message: '服务端提示'),
        ),
        '服务端提示',
      );
      for (final kind in SignInResultKind.values) {
        expect(signInFeedbackMessage(SignInResult(kind)), isNotEmpty);
      }
    },
  );

  Future<void> mount(WidgetTester tester, Future<SignInResult> result) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async => const PrivacyChoices(policy: true, location: true),
          ),
          androidLocationServiceProvider.overrideWith((ref) => _Location(ref)),
          directSignInRunnerProvider.overrideWith(
            (ref) => _Runner(ref, result),
          ),
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              id: 2,
              name: '签到',
              buttonType: 1,
              buttonStatus: 2,
              isHide: 0,
            ),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: ActivitySignStatusSection(activityId: '1'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ActivitySignStatusSection)),
    );
    await container.read(privacyChoicesProvider.future);
    await container.read(authProvider.future);
    await tester.pump();
  }

  testWidgets('success shows complete missing-sign names while resizing', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final names = List.generate(12, (i) => '第${i + 1}次签到需要检查');
    await mount(
      tester,
      Future.value(
        SignInResult(SignInResultKind.succeeded, missingNames: names),
      ),
    );
    await tester.tap(find.text('定位签到'));
    await tester.pumpAndSettle();
    expect(find.text('签到成功'), findsOneWidget);
    expect(find.text('尚未完成的签到：${names.join('、')}'), findsOneWidget);
    for (var width = 1280.0; width >= 320; width -= 40) {
      tester.view.physicalSize = Size(width, 700);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    expect(find.text('签到成功'), findsNothing);
  });

  testWidgets('location failure without server message is clearly reported', (
    tester,
  ) async {
    await mount(
      tester,
      Future.value(const SignInResult(SignInResultKind.locationRejected)),
    );
    await tester.tap(find.text('定位签到'));
    await tester.pumpAndSettle();
    expect(find.text('定位校验未通过，请联系活动负责人。'), findsOneWidget);
    expect(find.text('签到成功'), findsNothing);
  });

  for (final scenario in [
    (
      result: const SignInResult(SignInResultKind.succeeded, missingNames: []),
      expected: '签到成功。',
    ),
    (
      result: const SignInResult(SignInResultKind.uncertain),
      expected: '签到结果待确认，请查看活动记录。',
    ),
    (
      result: const SignInResult(SignInResultKind.rejected, message: '活动已关闭'),
      expected: '活动已关闭',
    ),
  ]) {
    testWidgets('feedback: ${scenario.expected}', (tester) async {
      await mount(tester, Future.value(scenario.result));
      await tester.tap(find.text('定位签到'));
      await tester.pumpAndSettle();
      expect(find.text(scenario.expected), findsOneWidget);
      expect(find.text('知道了'), findsNothing);
    });
  }

  testWidgets('a response after logout does not display old-account feedback', (
    tester,
  ) async {
    final pending = Completer<SignInResult>();
    await mount(tester, pending.future);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ActivitySignStatusSection)),
    );
    await tester.tap(find.text('定位签到'));
    await tester.pump();
    container.read(authProvider.notifier).invalidateSession('token');
    pending.complete(
      const SignInResult(SignInResultKind.succeeded, missingNames: ['旧批次']),
    );
    await tester.pumpAndSettle();
    expect(find.text('签到成功'), findsNothing);
    expect(find.textContaining('旧批次'), findsNothing);
  });

  testWidgets('logout closes a visible missing-sign dialog', (tester) async {
    await mount(
      tester,
      Future.value(
        const SignInResult(SignInResultKind.succeeded, missingNames: ['旧批次']),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ActivitySignStatusSection)),
    );
    await tester.tap(find.text('定位签到'));
    await tester.pumpAndSettle();
    expect(find.textContaining('旧批次'), findsOneWidget);
    container.read(authProvider.notifier).invalidateSession('token');
    await tester.pumpAndSettle();
    expect(find.textContaining('旧批次'), findsNothing);
    expect(find.text('签到成功'), findsNothing);
  });
}
