import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/data/repositories/sign_history_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_in_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_history_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_sign_status_section.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/pending_sign_in_section.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _EmptyUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

class _TestController extends ActivitySignInController {
  @override
  Map<(String, int, int), SignInResultKind> build() => const {};
  void mark((String, int, int) key, SignInResultKind value) {
    state = {...state, key: value};
  }
}

class _History extends SignHistoryRepository {
  _History() : super(Dio());
  int reads = 0;
  Future<List<SignBatch>> Function() response = () async => [];
  @override
  Future<List<SignBatch>> batches(
    Object activityId,
    int type, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) {
    expect(activityId, 1);
    expect(type, 1);
    expect(tokenGuard?.call('token'), isTrue);
    reads++;
    return response();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const session = AuthSession(
    openId: 'open',
    littleOpenId: '',
    jwtToken: 'token',
  );
  late _History history;
  late ProviderContainer container;
  setUp(() async {
    history = _History();
    container = ProviderContainer(
      overrides: [
        signHistoryRepositoryProvider.overrideWithValue(history),
        activitySignInProvider.overrideWith(_TestController.new),
        authProvider.overrideWithBuild((_, _) async => session),
        currentUserProvider.overrideWith(_EmptyUser.new),
        activitySignButtonProvider('1').overrideWith(
          (ref) async => const ActivitySignButton(
            id: 2,
            name: '签到',
            buttonType: 1,
            buttonStatus: 2,
            isHide: 0,
          ),
        ),
        activityDetailSnapshotProvider.overrideWith(
          (ref, id) async => throw StateError('详情暂不可用'),
        ),
      ],
    );
    await container.read(authProvider.future);
  });
  tearDown(() => container.dispose());

  void uncertain({int activity = 1, int sign = 2}) {
    (container.read(activitySignInProvider.notifier) as _TestController).mark((
      'open',
      activity,
      sign,
    ), SignInResultKind.uncertain);
  }

  Future<void> mount(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'pending batch can be checked but remains guarded even on matching record',
    (tester) async {
      uncertain();
      history.response = () async => [
        const SignBatch(
          id: 2,
          signStatus: 1,
          name: '',
          beginTime: '',
          endTime: '',
          statusName: '',
        ),
      ];
      await mount(
        tester,
        const Column(
          children: [
            PendingSignInSection(activityId: '1'),
            ActivitySignStatusSection(activityId: '1'),
          ],
        ),
      );
      expect(find.text('签到结果待确认'), findsWidgets);
      expect(find.text('批次编号 2'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '签到结果待确认'))
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('查询签到记录'));
      await tester.pumpAndSettle();
      expect(find.text('查询到相同编号的已签到记录，本次提交结果仍需核实。'), findsOneWidget);
      expect(
        container.read(activitySignInProvider)[('open', 1, 2)],
        SignInResultKind.uncertain,
      );
      expect(history.reads, 1);
      await tester.tap(find.text('查询签到记录'));
      await tester.pumpAndSettle();
      expect(history.reads, 2);
    },
  );

  testWidgets('empty or failed read can be retried without unlocking', (
    tester,
  ) async {
    uncertain();
    await mount(tester, const PendingSignInSection(activityId: '1'));
    await tester.tap(find.text('查询签到记录'));
    await tester.pumpAndSettle();
    expect(find.text('签到结果仍未确认，请稍后查询或联系活动负责人。'), findsOneWidget);
    history.response = () async => throw StateError('network failed');
    await tester.tap(find.text('查询签到记录'));
    await tester.pumpAndSettle();
    expect(find.text('签到记录查询失败，结果仍待确认。'), findsOneWidget);
    expect(
      container.read(activitySignInProvider)[('open', 1, 2)],
      SignInResultKind.uncertain,
    );
    expect(history.reads, 2);
  });

  testWidgets('pending queries are scoped to account and activity', (
    tester,
  ) async {
    uncertain(activity: 1, sign: 2);
    uncertain(activity: 3, sign: 7);
    await mount(tester, const PendingSignInSection(activityId: '1'));
    expect(find.text('批次编号 2'), findsOneWidget);
    expect(find.text('批次编号 7'), findsNothing);
    container.read(authProvider.notifier).invalidateSession('token');
    await tester.pumpAndSettle();
    expect(find.text('签到结果待确认'), findsNothing);
    expect(history.reads, 0);
  });

  testWidgets(
    'loading prevents repeated query and late response after logout is hidden',
    (tester) async {
      uncertain();
      final reply = Completer<List<SignBatch>>();
      history.response = () => reply.future;
      await mount(tester, const PendingSignInSection(activityId: '1'));
      await tester.tap(find.text('查询签到记录'));
      await tester.pump();
      expect(find.text('正在查询…'), findsOneWidget);
      expect(
        tester
            .widget<AppButton>(
              find.byKey(const ValueKey('queryPendingSignIn-2')),
            )
            .onPressed,
        isNull,
      );
      container.read(authProvider.notifier).invalidateSession('token');
      await tester.pump();
      reply.complete([
        const SignBatch(
          id: 2,
          signStatus: 1,
          name: '',
          beginTime: '',
          endTime: '',
          statusName: '',
        ),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('查询到相同编号的已签到记录，本次提交结果仍需核实。'), findsNothing);
      expect(
        container.read(activitySignInProvider)[('open', 1, 2)],
        SignInResultKind.uncertain,
      );
      expect(history.reads, 1);
    },
  );

  testWidgets(
    'late response after navigating away is not displayed on return',
    (tester) async {
      uncertain();
      final reply = Completer<List<SignBatch>>();
      history.response = () => reply.future;
      await mount(
        tester,
        Builder(
          builder: (context) => Column(
            children: [
              const PendingSignInSection(activityId: '1'),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        Scaffold(appBar: AppBar(), body: const Text('其他页面')),
                  ),
                ),
                child: const Text('打开其他页面'),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('查询签到记录'));
      await tester.pump();
      await tester.tap(find.text('打开其他页面'));
      await tester.pumpAndSettle();
      reply.complete([
        const SignBatch(
          id: 2,
          signStatus: 1,
          name: '',
          beginTime: '',
          endTime: '',
          statusName: '',
        ),
      ]);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('查询到相同编号的已签到记录，本次提交结果仍需核实。'), findsNothing);
      expect(find.text('查询签到记录'), findsOneWidget);
      expect(
        container.read(activitySignInProvider)[('open', 1, 2)],
        SignInResultKind.uncertain,
      );
    },
  );

  testWidgets('a different pending batch does not disable the current button', (
    tester,
  ) async {
    uncertain(activity: 1, sign: 7);
    await mount(
      tester,
      const Column(
        children: [
          PendingSignInSection(activityId: '1'),
          ActivitySignStatusSection(activityId: '1'),
        ],
      ),
    );
    expect(find.text('批次编号 7'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '定位签到'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('current inFlight batch stays disabled', (tester) async {
    (container.read(activitySignInProvider.notifier) as _TestController).mark(
      ('open', 1, 2),
      SignInResultKind.inFlight,
    );
    await mount(
      tester,
      const Column(
        children: [
          PendingSignInSection(activityId: '1'),
          ActivitySignStatusSection(activityId: '1'),
        ],
      ),
    );
    expect(
      tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, '签到处理中…'),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('查询签到记录'), findsNothing);
    expect(history.reads, 0);
  });

  testWidgets('current succeeded batch shows green 已签到 text, no button', (
    tester,
  ) async {
    // 2-3 A：完成态行尾改绿色「已签到」文字代替按钮，旧的
    // 「已处理，请查看记录」禁用按钮不再出现。
    (container.read(activitySignInProvider.notifier) as _TestController).mark(
      ('open', 1, 2),
      SignInResultKind.succeeded,
    );
    await mount(
      tester,
      const Column(
        children: [
          PendingSignInSection(activityId: '1'),
          ActivitySignStatusSection(activityId: '1'),
        ],
      ),
    );
    expect(find.text('已签到'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '已签到'), findsNothing);
    expect(find.text('已处理，请查看记录'), findsNothing);
    expect(
      tester.widget<Text>(find.text('已签到')).style?.color,
      const Color(0xFF477351),
    );
    expect(find.text('查询签到记录'), findsNothing);
    expect(history.reads, 0);
  });

  testWidgets('pending entry is available when the activity detail fails', (
    tester,
  ) async {
    uncertain();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: ActivityDetailPage(id: '1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('签到结果待确认'), findsOneWidget);
    expect(find.text('查询签到记录'), findsOneWidget);
    expect(find.text('活动详情加载失败。'), findsOneWidget);
  });

  testWidgets('pending entry remains visible after enrollment status changes', (
    tester,
  ) async {
    var signReads = 0;
    final isolated = ProviderContainer(
      overrides: [
        signHistoryRepositoryProvider.overrideWithValue(history),
        activitySignInProvider.overrideWith(_TestController.new),
        authProvider.overrideWithBuild((_, _) async => session),
        currentUserProvider.overrideWith(_EmptyUser.new),
        activitySignButtonProvider('1').overrideWith((ref) async {
          signReads++;
          return const ActivitySignButton();
        }),
        activityDetailSnapshotProvider.overrideWith(
          (ref, id) async => ActivityDetailSnapshot(
            activity: const Activity(id: '1', title: '活动', location: ''),
            enrollment: const EnrollmentInfo(status: 1),
          ),
        ),
      ],
    );
    addTearDown(isolated.dispose);
    await isolated.read(authProvider.future);
    (isolated.read(activitySignInProvider.notifier) as _TestController).mark((
      'open',
      1,
      2,
    ), SignInResultKind.uncertain);
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: isolated,
        child: const MaterialApp(home: ActivityDetailPage(id: '1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('签到结果待确认'), findsOneWidget);
    expect(find.text('查询签到记录'), findsOneWidget);
    expect(signReads, 0);
  });

  testWidgets(
    'pending card reflows during continuous resize with enlarged text',
    (tester) async {
      uncertain();
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: PendingSignInSection(activityId: '1'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var width = 320.0; width <= 1280; width += 32) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
    },
  );
}
