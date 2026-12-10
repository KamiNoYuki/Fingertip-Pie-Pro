import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_type.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_detail_requests.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_submission_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_queue_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/registration_queue_page.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_choices.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup_button.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/shared/widgets/foundation/proto_detail_button.dart';
import 'package:fingertip_pie/shared/widgets/foundation/pull_refresh.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';

import 'support/stub_adapter.dart';
import 'support/memory_registration_preferences.dart';

void main() {
  // 08 按钮都是 ProtoDetailButton（TextButton 底）：预报名是 Row 里的
  // 第一个，主按钮是最后一个。loading 时有效 onPressed 在内层 TextButton
  // 上（ProtoDetailButton 内部置空），语义断言也要取内层 TextButton。
  Finder preRegButton() => find.byType(ProtoDetailButton).first;
  Finder primaryButton() => find.byType(ProtoDetailButton).last;
  Finder buttonSemantics(Finder button) =>
      find.descendant(of: button, matching: find.byType(TextButton));

  queueTestWidgets(
    'stale queue result callback cannot query after an account change',
    (tester) async {
      final h = _Harness(tester)..confirmTimeout = true;
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await h.configureAutomatic();
      await h.leave();
      await tester.pump(h.enrollBegin.difference(h.now));
      await tester.pumpAndSettle();
      final task = h.container.read(activityRegistrationQueueProvider).single;
      expect(task.status, RegistrationTaskStatus.uncertain);
      final queue = h.container.read(
        activityRegistrationQueueProvider.notifier,
      );
      (h.container.read(authProvider.notifier) as _Auth).changeAccount(
        'new-owner',
      );
      await h.pumpFlow();
      await queue.query(task);
      expect(h.count(ApiEndpoints.enrollResult), 0);
      expect(h.count(_confirm), 1);
    },
  );
  queueTestWidgets('queue submits after the detail page is disposed', (
    tester,
  ) async {
    final h = _Harness(tester);
    h.enrollBegin = h.now.add(const Duration(seconds: 10));
    await h.mount();
    await h.configureAutomatic();
    await h.leave();
    await tester.pump(h.enrollBegin.difference(h.now));
    await tester.pumpAndSettle();
    expect(h.count(_confirm), 1);
    expect(
      h.container.read(activityRegistrationQueueProvider).single.status,
      RegistrationTaskStatus.succeeded,
    );
    await h.mount();
    await tester.pumpAndSettle();
    expect(h.count(_confirm), 1);
  });

  queueTestWidgets(
    'queue serializes simultaneous activities without sharing their results',
    (tester) async {
      final h = _Harness(tester)..separateRegistrations = true;
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await h.configureAutomatic();
      h.armOther('41033');
      h.armOther('41034');
      await h.leave();
      await tester.pump(h.enrollBegin.difference(h.now));
      await h.pumpFlow();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 2300));
        await h.pumpFlow();
      }
      expect(
        h.log.where((entry) => entry.path == _confirm).map((entry) => entry.id),
        ['41032', '41033', '41034'],
      );
      expect(
        h.container
            .read(activityRegistrationQueueProvider)
            .every((task) => task.status == RegistrationTaskStatus.succeeded),
        isTrue,
      );
      expect(h.rateLimitViolations, 0);
    },
  );

  queueTestWidgets(
    'queue cancellation during verification prevents the final write',
    (tester) async {
      final h = _Harness(tester)..verifyGate = Completer<void>();
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await h.configureAutomatic();
      await h.leave();
      await tester.pump(h.enrollBegin.difference(h.now));
      await h.pumpFlow();
      expect(h.count(_verify), 1);
      final queue = h.container.read(
        activityRegistrationQueueProvider.notifier,
      );
      expect(
        queue.cancel(h.container.read(activityRegistrationQueueProvider)),
        1,
      );
      h.verifyGate!.complete();
      await tester.pumpAndSettle();
      expect(h.count(_confirm), 0);
      expect(h.container.read(activityRegistrationSubmissionProvider), isEmpty);
    },
  );

  queueTestWidgets('queue cannot cancel a sent request and keeps its outcome', (
    tester,
  ) async {
    final h = _Harness(tester)..confirmGate = Completer<void>();
    h.enrollBegin = h.now.add(const Duration(seconds: 10));
    await h.mount();
    await h.configureAutomatic();
    await h.leave();
    await tester.pump(h.enrollBegin.difference(h.now));
    await h.pumpFlow();
    expect(h.count(_confirm), 1);
    expect(
      h.container
          .read(activityRegistrationQueueProvider.notifier)
          .cancel(h.container.read(activityRegistrationQueueProvider)),
      0,
    );
    h.confirmGate!.complete();
    await tester.pumpAndSettle();
    expect(
      h.container.read(activityRegistrationQueueProvider).single.status,
      RegistrationTaskStatus.succeeded,
    );
  });

  queueTestWidgets('stale batch selection never cancels a replacement task', (
    tester,
  ) async {
    final h = _Harness(tester);
    h.enrollBegin = h.now.add(const Duration(minutes: 2));
    await h.mount();
    await h.configureAutomatic();
    h.armOther('41033');
    final queue = h.container.read(activityRegistrationQueueProvider.notifier);
    final selected = h.container.read(activityRegistrationQueueProvider);
    queue.cancel([selected.last]);
    h.armOther('41033');
    expect(queue.cancel(selected), 1);
    expect(queue.taskFor('41033')!.status, RegistrationTaskStatus.waiting);
    expect(h.count(_verify), 0);
  });

  queueTestWidgets(
    'queue marks a suspended opening missed and never catches up',
    (tester) async {
      final h = _Harness(tester);
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await h.configureAutomatic();
      await h.leave();
      final queue = h.container.read(
        activityRegistrationQueueProvider.notifier,
      );
      queue.background();
      h.manualNow = h.enrollBegin.add(const Duration(seconds: 30));
      queue.resume();
      await tester.pumpAndSettle();
      expect(
        h.container.read(activityRegistrationQueueProvider).single.status,
        RegistrationTaskStatus.missed,
      );
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
    },
  );

  queueTestWidgets(
    'queue rejects opening outside the existing draft lifetime',
    (tester) async {
      final h = _Harness(tester);
      h.enrollBegin = h.now.add(const Duration(hours: 25));
      h.enrollEnd = h.enrollBegin.add(const Duration(hours: 1));
      await h.mount();
      await h.configureAutomatic();
      expect(h.container.read(activityRegistrationQueueProvider), isEmpty);
      expect(find.textContaining('24小时有效期'), findsWidgets);
      expect(h.count(_confirm), 0);
    },
  );

  queueTestWidgets(
    'queue list supports single selected and all cancellation at narrow large text widths',
    (tester) async {
      final h = _Harness(tester);
      h.enrollBegin = h.now.add(const Duration(minutes: 2));
      await h.mount();
      await h.configureAutomatic();
      h.armOther('41033');
      h.armOther('41034');
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const RegistrationQueuePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // 两组同屏：组头是「待执行」+ 计数「3」（不再是「3个待执行任务」）。
      expect(find.text('待执行'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      // 卡片右侧「取消」动作（不再是 key 为 cancel-<id> 的按钮）。
      final cancelOne = find.widgetWithText(TextButton, '取消').first;
      await tester.ensureVisible(cancelOne);
      await tester.tap(cancelOne);
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认取消'));
      await tester.pumpAndSettle();
      expect(
        h.container
            .read(activityRegistrationQueueProvider)
            .where((task) => task.cancellable)
            .length,
        2,
      );
      expect(find.text('全选'), findsNothing);
      await tester.tap(find.text('选择'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('全选'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消所选'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认取消'));
      await tester.pumpAndSettle();
      expect(
        h.container
            .read(activityRegistrationQueueProvider)
            .every((task) => task.status == RegistrationTaskStatus.canceled),
        isTrue,
      );
      h.armOther('41033');
      await tester.pumpAndSettle();
      await tester.tap(find.text('完成'));
      await tester.pump();
      expect(find.text('取消全部'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('取消全部'), findsNothing);
      await tester.tap(find.text('选择'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消全部'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认取消'));
      await tester.pumpAndSettle();
      expect(
        h.container
            .read(activityRegistrationQueueProvider)
            .any((task) => task.cancellable),
        isFalse,
      );
      for (var width = 320; width <= 1600; width += 40) {
        tester.view.physicalSize = Size(width.toDouble(), 900);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      for (var width = 1600; width >= 320; width -= 40) {
        tester.view.physicalSize = Size(width.toDouble(), 900);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      expect(h.count(_verify), 0);
    },
  );

  queueTestWidgets('100 waiting tasks do not prefetch eligibility or details', (
    tester,
  ) async {
    final h = _Harness(tester);
    h.enrollBegin = h.now.add(const Duration(minutes: 10));
    await h.mount();
    await h.configureAutomatic();
    for (var index = 1; index < 100; index++) {
      h.armOther('${42000 + index}');
    }
    await h.leave();
    final reads = h.count(_detail);
    await tester.pump(const Duration(minutes: 2));
    await h.pumpFlow();
    expect(h.container.read(activityRegistrationQueueProvider).length, 100);
    expect(h.count(_detail), reads);
    expect(h.count(_type), 0);
    expect(h.count(_verify), 0);
    expect(h.count(_confirm), 0);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: const MaterialApp(home: RegistrationQueuePage()),
      ),
    );
    await tester.pumpAndSettle();
    // 队列页只渲染列表（无 Checkbox；选择模式要先点 AppBar「选择」），
    // 组头计数即本地任务数。
    expect(find.text('待执行'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
  });

  queueTestWidgets('changing activity keeps the application task running', (
    tester,
  ) async {
    final h = _Harness(tester);
    h.enrollBegin = h.now.add(const Duration(seconds: 10));
    await h.mount();
    await h.configureAutomatic();
    await h.mount(id: '41033');
    await tester.pump(h.enrollBegin.difference(h.now));
    await tester.pumpAndSettle();
    expect(find.text('取消预报名'), findsNothing);
    expect(h.count(_verify), 1);
    expect(h.count(_confirm), 1);
    expect(
      h.container.read(activityRegistrationQueueProvider).single.status,
      RegistrationTaskStatus.succeeded,
    );
    expect(tester.takeException(), isNull);
  });

  queueTestWidgets(
    'full activity from the fresh detail prevents automatic qualification and submission',
    (tester) async {
      final h = _Harness(tester);
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await h.configureAutomatic();
      h.applicants = 10;
      await tester.pump(h.enrollBegin.difference(h.now));
      await tester.pumpAndSettle();
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
      expect(
        h.container.read(activityRegistrationQueueProvider).single.message,
        '名额已满',
      );
      expect(tester.takeException(), isNull);
    },
  );

  queueTestWidgets(
    'temporary focus loss during automatic verification keeps the task running',
    (tester) async {
      final h = _Harness(tester)..verifyGate = Completer<void>();
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await h.configureAutomatic();
      await tester.pump(h.enrollBegin.difference(h.now));
      await h.pumpFlow();
      expect(h.count(_verify), 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      h.verifyGate!.complete();
      await tester.pumpAndSettle();
      expect(h.count(_confirm), 1);
      await tester.pump(const Duration(seconds: 5));
      expect(h.count(_verify), 1);
      expect(
        h.container.read(activityRegistrationQueueProvider).single.status,
        RegistrationTaskStatus.succeeded,
      );
      expect(tester.takeException(), isNull);
    },
  );

  queueTestWidgets(
    // U5：旧回调不再被客户端的 requireOpen 拦下——它走实时链，是否开放由
    // 服务端响应决定；本 fake 的 getEnrollType 恒成功，单选型直接提交。
    'a stale enabled callback runs the live chain after the clock moves before opening',
    (tester) async {
      final h = _Harness(tester);
      await h.mount();
      final oldAction = tester
          .widget<SignupButton>(find.byType(SignupButton))
          .onPressed!;
      h.manualNow = h.enrollBegin.subtract(const Duration(milliseconds: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.pumpFlow();
      oldAction();
      await tester.pumpAndSettle();
      expect(h.count(_verify), 1);
      expect(h.count(_confirm), 1);
      expect(h.registered, isTrue);
      // 提交后主按钮离开配置态（倒计时文案消失），阶段 chip 仍是「报名未开启」。
      expect(find.text('立即报名(1s)'), findsNothing);
      expect(find.text('报名未开启'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  queueTestWidgets(
    'automatic signup starts at opening once and shares manual protection',
    (tester) async {
      final h = _Harness(tester)..verifyGate = Completer<void>();
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await h.configureAutomatic();
      expect(find.text('取消预报名'), findsOneWidget);
      expect(h.count(_type), 0);
      await tester.pump(
        h.enrollBegin.difference(h.now) - const Duration(milliseconds: 1),
      );
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
      // 原型排队脚右按钮是静态「报名未开启」，不带 U5 倒计时
      // （倒计时只在非排队配置态的主按钮上）；自动报名仍按时触发。
      // 详情正文里另有一枚 10px 的「报名未开启」阶段 chip，所以
      // 这里按脚按钮本身断言，不用 find.text。
      expect(tester.widget<ProtoDetailButton>(primaryButton()).label, '报名未开启');
      expect(
        tester.widget<TextButton>(buttonSemantics(primaryButton())).onPressed,
        isNull,
      );
      await tester.pump(const Duration(milliseconds: 1));
      await h.pumpFlow();
      expect(h.count(_verify), 1, reason: h.paths.join('; '));
      expect(h.count(_confirm), 0);
      final action = tester
          .widget<SignupButton>(find.byType(SignupButton))
          .onPressed;
      action?.call();
      action?.call();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      expect(h.count(_verify), 1);
      h.verifyGate!.complete();
      await tester.pumpAndSettle();
      expect(h.count(_confirm), 1);
      expect(h.sentBodies[_confirm]?['role'], 2);
      expect(h.sentBodies[_confirm]?['enrollWay'], 1);
      expect(h.registered, isTrue);
      expect(h.rateLimitViolations, 0);
      expect(tester.takeException(), isNull);
    },
  );

  for (final cause in [
    'cancel',
    'edit',
    'refresh',
    'account',
    'same-account',
  ]) {
    queueTestWidgets('automatic waiting stops on $cause and never catches up', (
      tester,
    ) async {
      final h = _Harness(tester);
      h.enrollBegin = h.now.add(const Duration(seconds: 20));
      await h.mount();
      await h.configureAutomatic();
      expect(find.text('取消预报名'), findsOneWidget);
      switch (cause) {
        case 'cancel':
          await tester.tap(find.text('取消预报名'));
        case 'background':
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.hidden,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          await tester.pump(const Duration(seconds: 30));
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.hidden,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        case 'route':
          final navigator = Navigator.of(
            tester.element(find.byType(ActivityDetailPage)),
          );
          unawaited(
            navigator.push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('其他页面')),
              ),
            ),
          );
          await h.pumpFlow();
          await tester.pump(const Duration(seconds: 30));
          navigator.pop();
        case 'leave':
          await h.leave();
          await h.mount();
        case 'edit':
          // 原型排队脚：先点「取消预报名」退出队列（草稿保留），
          // 预报名按钮才会重新出现，再进编辑。
          await tester.tap(find.text('取消预报名'));
          await h.pumpFlow();
          await tester.tap(find.text('预报名'));
          await h.pumpFlow();
          await tester.tap(find.text('取消'));
        case 'refresh':
          final refresh = tester
              .widget<AppPullRefresh>(find.byType(AppPullRefresh))
              .onRefresh();
          await tester.pump(const Duration(milliseconds: 2300));
          await h.pumpFlow();
          await refresh;
        case 'account':
          (h.container.read(authProvider.notifier) as _Auth).changeAccount(
            'new-owner',
          );
        case 'same-account':
          final auth = h.container.read(authProvider.notifier) as _Auth;
          await auth.logout();
          await h.pumpFlow();
          auth.changeAccount('owner');
      }
      await h.pumpFlow();
      if (h.now.isBefore(h.enrollBegin)) {
        await tester.pump(h.enrollBegin.difference(h.now));
      }
      await tester.pumpAndSettle();
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
      expect(find.text('取消预报名'), findsNothing);
      if (!cause.contains('account')) {
        expect(
          h.container.read(activityRegistrationDraftStoreProvider),
          hasLength(1),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final failingPath in [_type, _verify, _confirm]) {
    queueTestWidgets(
      'automatic rejection at $failingPath ends the single attempt',
      (tester) async {
        final h = _Harness(tester);
        h.enrollBegin = h.now.add(const Duration(seconds: 10));
        await h.mount();
        await h.configureAutomatic();
        h.typeError = failingPath == _type ? '类型读取被拒绝' : null;
        h.verifyError = failingPath == _verify ? '资格不符' : null;
        h.confirmError = failingPath == _confirm ? '本次报名被拒绝' : null;
        await tester.pump(h.enrollBegin.difference(h.now));
        await tester.pumpAndSettle();
        expect(h.count(failingPath), 1);
        expect(h.count(_confirm), failingPath == _confirm ? 1 : 0);
        await tester.pump(const Duration(seconds: 8));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await h.pumpFlow();
        expect(h.count(failingPath), 1);
        expect(find.text('取消预报名'), findsNothing);
        expect(
          h.container.read(activityRegistrationSubmissionProvider),
          isEmpty,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  queueTestWidgets(
    'automatic sent timeout only recovers through result queries',
    (tester) async {
      final h = _Harness(tester)..confirmTimeout = true;
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await h.configureAutomatic();
      await tester.pump(h.enrollBegin.difference(h.now));
      await tester.pumpAndSettle();
      expect(h.count(_confirm), 1);
      expect(find.text('查询结果'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(h.count(_confirm), 1);
      await tester.tap(find.text('查询结果'));
      await tester.pumpAndSettle();
      expect(h.count(_confirm), 1);
      expect(h.registered, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  for (final invalid in [
    'role',
    'team',
    'scope',
    'capacity',
    'attachment',
    'empty',
  ]) {
    queueTestWidgets(
      'automatic invalid $invalid stops without a selection dialog',
      (tester) async {
        final h = _Harness(tester);
        if (invalid == 'team' || invalid == 'scope') {
          h.rules = [
            {'role': 2, 'type': 2, 'teamSize': 5},
          ];
        }
        h.enrollBegin = h.now.add(const Duration(seconds: 10));
        await h.mount();
        if (invalid == 'team' || invalid == 'scope') {
          await tester.tap(find.text('预报名'));
          await h.pumpFlow();
          await tester.tap(find.text('校园志愿队'));
          await h.pumpFlow();
          await h.acceptAutomaticSave();
          if (invalid == 'team') h.teams = [];
          if (invalid == 'scope') h.scopeErrors = ['团队成员不在报名范围'];
        } else {
          await h.configureAutomatic();
          switch (invalid) {
            case 'role':
              h.rules = [
                {'role': 3, 'type': 1},
              ];
            case 'capacity':
              h.remaining = 0;
            case 'attachment':
              h.rules = [
                {'role': 2, 'type': 1, 'enrolled': 1},
              ];
            case 'empty':
              h.emptyTypes = true;
          }
        }
        if (invalid == 'scope') await h.leave();
        await tester.pump(h.enrollBegin.difference(h.now));
        await tester.pumpAndSettle();
        expect(h.count(_verify), 0);
        expect(h.count(_confirm), 0);
        if (invalid == 'scope') {
          expect(
            h.container.read(activityRegistrationQueueProvider).single.message,
            contains('团队成员不在报名范围'),
          );
        }
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('取消预报名'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  queueTestWidgets(
    'automatic team enrollment uses fresh legal counts and live scope checks',
    (tester) async {
      final h = _Harness(tester)
        ..rules = [
          {'role': 2, 'type': 2, 'teamSize': 5},
        ];
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      await tester.tap(find.text('校园志愿队'));
      await h.pumpFlow();
      await h.acceptAutomaticSave();
      h.teams.single['memberNum'] = 2;
      h.teams.single['boysNum'] = 2;
      h.teams.single['girlsNum'] = 0;
      await tester.pump(h.enrollBegin.difference(h.now));
      await tester.pumpAndSettle();
      expect(h.count(ApiEndpoints.teamList), 2);
      expect(h.count(ApiEndpoints.teamVerifyScope), 1);
      expect(h.count(_verify), 1);
      expect(h.count(_confirm), 1);
      expect(h.sentBodies[_confirm]?['countNumber'], 2);
      expect(h.sentBodies[_confirm]?['teamTotalNumber'], 2);
      expect(h.sentBodies[_confirm]?['teamId'], 10);
      expect(find.text('确认报名'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  queueTestWidgets(
    'opening during save confirmation saves choices without late automatic signup',
    (tester) async {
      final h = _Harness(tester);
      h.enrollBegin = h.now.add(const Duration(seconds: 10));
      await h.mount();
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      expect(find.text('开启预报名'), findsOneWidget);
      await tester.pump(const Duration(seconds: 12));
      await h.acceptAutomaticSave();
      await tester.pumpAndSettle();
      expect(
        h.container.read(activityRegistrationDraftStoreProvider),
        hasLength(1),
      );
      expect(find.text('取消预报名'), findsNothing);
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
      expect(find.text('配置已保存，报名已开启，请点击立即报名。'), findsOneWidget);
    },
  );

  for (final (untilOpening, countdownLabel) in [
    (const Duration(milliseconds: 1), '立即报名(0分01秒)'),
    (const Duration(seconds: 5), '立即报名(0分05秒)'),
    (const Duration(hours: 1), '立即报名(1小时0分钟)'),
  ]) {
    queueTestWidgets(
      // 用户 2026-11-20 22:49（覆盖 U5 的手动尝试）：报名未开始时
      // 主按钮不可点，文案实时跟随开启倒计时（与详情页倒计时行同格式）；
      // 点它不发任何请求；只有「预报名」可点。
      'manual enrollment attempt is blocked before opening: $untilOpening',
      (tester) async {
        final h = _Harness(tester)..verifyGate = Completer<void>();
        h.manualNow = h.now;
        h.enrollBegin = h.now.add(untilOpening);
        h.enrollEnd = h.enrollBegin.add(const Duration(hours: 1));
        await h.mount();
        expect(h.count(_type), 0);
        expect(h.count(_verify), 0);
        expect(h.count(_confirm), 0);
        expect(find.text(countdownLabel), findsOneWidget);
        expect(
          tester.widget<SignupButton>(find.byType(SignupButton)).onPressed,
          isNotNull,
        );
        expect(
          tester.widget<TextButton>(buttonSemantics(primaryButton())).onPressed,
          isNull,
        );
        expect(
          tester.widget<TextButton>(buttonSemantics(preRegButton())).onPressed,
          isNotNull,
        );
        // 点禁用的主按钮不发任何请求。
        await tester.tap(find.text(countdownLabel));
        await tester.pumpAndSettle();
        expect(h.count(_type), 0);
        expect(h.count(_verify), 0);
        expect(h.count(_confirm), 0);
        h.verifyGate!.complete();
        await tester.pumpAndSettle();
        expect(h.now.isBefore(h.enrollBegin), isTrue);
        expect(h.count(_type), 0);
        expect(h.count(_verify), 0);
        expect(h.count(_confirm), 0);
        expect(h.registered, isFalse);
        expect(find.text('预报名'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final expired in [false, true]) {
    queueTestWidgets(
      'live verification respects the deadline: expired=$expired',
      (tester) async {
        final h = _Harness(tester)..verifyGate = Completer<void>();
        h.manualNow = h.now;
        h.enrollBegin = h.now.subtract(const Duration(seconds: 5));
        h.enrollEnd = h.enrollBegin.add(const Duration(hours: 1));
        await h.mount();
        await tester.tap(find.text('立即报名'));
        await h.pumpFlow();
        expect(h.count(_verify), 1);
        h.manualNow = expired
            ? h.enrollEnd!.add(const Duration(milliseconds: 1))
            : h.now;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await h.pumpFlow();
        expect(h.count(_type), 1);
        h.verifyGate!.complete();
        await tester.pumpAndSettle();
        expect(h.count(_type), expired ? 1 : 2);
        expect(h.count(_confirm), expired ? 0 : 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final failingPath in [_type, _verify, _confirm]) {
    queueTestWidgets('server rejection permits a manual retry: $failingPath', (
      tester,
    ) async {
      const rejection = '活动不在可报名时间内';
      final h = _Harness(tester);
      h.manualNow = h.now;
      h.enrollBegin = h.now.subtract(const Duration(minutes: 1));
      h.typeError = failingPath == _type ? rejection : null;
      h.verifyError = failingPath == _verify ? rejection : null;
      h.confirmError = failingPath == _confirm ? rejection : null;
      await h.mount();
      final previousCalls = h.count(failingPath);
      await tester.tap(find.text('立即报名'));
      await tester.pumpAndSettle();
      expect(h.count(failingPath), previousCalls + 1);
      expect(find.text(rejection), findsOneWidget);
      expect(h.container.read(activityRegistrationSubmissionProvider), isEmpty);
      expect(
        tester.widget<TextButton>(buttonSemantics(primaryButton())).onPressed,
        isNotNull,
      );
      await tester.pump(const Duration(milliseconds: 2300));
      await h.pumpFlow();
      expect(h.count(failingPath), previousCalls + 1);
      h.typeError = h.verifyError = h.confirmError = null;
      await tester.tap(find.text('立即报名'));
      await tester.pumpAndSettle();
      expect(
        h.count(failingPath),
        failingPath == _type
            ? greaterThanOrEqualTo(previousCalls + 2)
            : previousCalls + 2,
      );
      expect(h.registered, isTrue);
      expect(h.rateLimitViolations, 0);
      expect(tester.takeException(), isNull);
    });
  }

  queueTestWidgets(
    'pre-start configuration edits without submitting and disables at opening',
    (tester) async {
      final h = _Harness(tester)
        ..rules = [
          {'role': 2, 'type': 1},
          {'role': 3, 'type': 1},
        ];
      h.enrollBegin = h.now.add(const Duration(minutes: 2));
      await h.mount();
      final typeCalls = h.count(_type);
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      expect(find.text('预报名说明'), findsNothing);
      expect(find.text('选择报名类型'), findsOneWidget);
      expect(
        tester.widget<TextButton>(buttonSemantics(preRegButton())).onPressed,
        isNull,
      );
      expect(
        tester.widget<TextButton>(buttonSemantics(primaryButton())).onPressed,
        isNull,
      );
      await tester.tap(find.text('观摩者 · 个人报名'));
      await h.pumpFlow();
      await h.acceptAutomaticSave();
      expect(find.text('已参与预报名：观摩者·个人报名'), findsOneWidget);
      await tester.tap(find.text('取消预报名'));
      await h.pumpFlow();
      final original = h.container
          .read(activityRegistrationDraftStoreProvider)
          .values
          .single;
      expect(original.role, 3);
      expect(original.enrollWay, 1);
      expect(find.text('已配置：个人报名 · 观摩者'), findsOneWidget);
      expect(h.count(_type), typeCalls);
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      Navigator.of(tester.element(find.text('选择报名类型'))).pop();
      await h.pumpFlow();
      expect(
        h.container.read(activityRegistrationDraftStoreProvider).values.single,
        same(original),
      );
      h.manualNow = h.enrollBegin;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.pumpFlow();
      expect(
        tester.widget<TextButton>(buttonSemantics(preRegButton())).onPressed,
        isNull,
      );
      await tester.tap(find.text('立即报名'));
      await tester.pumpAndSettle();
      expect(h.count(_verify), 1);
      expect(h.count(_confirm), 1);
      expect(h.sentBodies[_confirm]?['role'], 3);
      expect(find.text('预报名'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final rules in <List<Map<String, dynamic>>>[
    [],
    [
      {'role': 2, 'type': 4},
    ],
  ]) {
    queueTestWidgets(
      'pre-start configuration rejects unusable detail rules: $rules',
      (tester) async {
        final h = _Harness(tester)..detailRules = rules;
        h.enrollBegin = h.now.add(const Duration(minutes: 2));
        await h.mount();
        await tester.tap(find.text('预报名'));
        await h.pumpFlow();
        expect(
          h.container.read(activityRegistrationDraftStoreProvider),
          isEmpty,
        );
        expect(h.count(_verify), 0);
        expect(h.count(_confirm), 0);
        expect(
          tester.widget<SignupButton>(find.byType(SignupButton)).loading,
          isFalse,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  queueTestWidgets(
    'verification timeout releases the flow without sending enrollment',
    (tester) async {
      final h = _Harness(tester)..verifyTimeout = true;
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await tester.pumpAndSettle();
      expect(h.count(_verify), 1);
      expect(h.count(_confirm), 0);
      expect(h.container.read(activityRegistrationSubmissionProvider), isEmpty);
      expect(
        tester.widget<TextButton>(buttonSemantics(primaryButton())).onPressed,
        isNotNull,
      );
    },
  );
  queueTestWidgets(
    'saved team submits fresh counts without confirmation while toast is visible',
    (tester) async {
      final h = _Harness(tester)
        ..rules = [
          {'role': 2, 'type': 2, 'totalNumber': 1, 'teamSize': 5},
        ]
        ..detailRules = [
          {'role': 2, 'type': 2, 'totalNumber': 1},
        ];
      h.enrollBegin = h.now.add(const Duration(minutes: 2));
      await h.mount();
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      await tester.tap(find.text('校园志愿队'));
      await h.pumpFlow();
      await h.acceptAutomaticSave();
      await tester.tap(find.text('取消预报名'));
      await h.pumpFlow();
      expect(
        h.container
            .read(activityRegistrationDraftStoreProvider)
            .values
            .single
            .teamId,
        10,
      );
      expect(h.count(_verify), 0);
      expect(h.count(ApiEndpoints.teamVerifyScope), 0);
      h.teams = [
        {
          'teamId': 10,
          'name': '校园志愿队',
          'captainId': 1001,
          'memberNum': 2,
          'boysNum': 2,
          'girlsNum': 0,
        },
      ];
      h.manualNow = h.enrollBegin;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.pumpFlow();
      h.verifyGate = Completer<void>();
      h.confirmGate = Completer<void>();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.count(ApiEndpoints.teamList), 2);
      expect(h.count(ApiEndpoints.teamVerifyScope), 1);
      expect(h.count(_verify), 1);
      expect(h.count(_confirm), 0);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('正在按已配置的信息报名'), findsOneWidget);
      h.verifyGate!.complete();
      await h.pumpFlow();
      expect(h.count(_confirm), 1);
      expect(find.text('正在按已配置的信息报名'), findsOneWidget);
      expect(find.text('确认报名'), findsNothing);
      h.confirmGate!.complete();
      await tester.pumpAndSettle();
      expect(h.sentBodies[_confirm]?['countNumber'], 2);
      expect(h.sentBodies[_confirm]?['teamId'], 10);
      expect(h.sentBodies[_confirm]?['teamTotalNumber'], 2);
    },
  );

  for (final phase in ['description', 'selection']) {
    queueTestWidgets('refresh invalidates old configuration during $phase', (
      tester,
    ) async {
      final h = _Harness(tester)
        ..rules = [
          {'role': 2, 'type': 1},
          {'role': 3, 'type': 1},
        ];
      h.enrollBegin = h.now.add(
        Duration(minutes: phase == 'description' ? 4 : 2),
      );
      await h.mount();
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      final refreshed = tester
          .widget<AppPullRefresh>(find.byType(AppPullRefresh))
          .onRefresh();
      if (phase == 'description') {
        await tester.tap(find.text('开始配置'));
      } else {
        await tester.tap(find.text('参加者 · 个人报名'));
      }
      await tester.pump(const Duration(milliseconds: 2300));
      await h.pumpFlow();
      await refreshed;
      expect(h.container.read(activityRegistrationDraftStoreProvider), isEmpty);
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
    });
  }

  for (final remainingMs in [180001, 180000, 179999, 1]) {
    queueTestWidgets(
      'first guide respects the strict three-minute threshold: $remainingMs',
      (tester) async {
        final h = _Harness(tester);
        h.enrollBegin = h.now.add(Duration(milliseconds: remainingMs + 200));
        await h.mount();
        await tester.tap(find.text('预报名'));
        await h.pumpFlow();
        if (remainingMs > 180000) {
          expect(find.text('预报名说明'), findsOneWidget);
          expect(
            h.container.read(activityRegistrationDraftStoreProvider),
            isEmpty,
          );
          await tester.tap(find.text('开始配置'));
          await h.pumpFlow();
          expect(h.preferences.writes, 1);
        } else {
          expect(find.text('预报名说明'), findsNothing);
          expect(h.preferences.writes, 0);
        }
        await h.acceptAutomaticSave();
        expect(
          h.container.read(activityRegistrationDraftStoreProvider),
          hasLength(1),
        );
        expect(h.count(_verify), 0);
        expect(h.count(_confirm), 0);
        expect(
          find.text(remainingMs == 1 ? '已配置：个人报名 · 参加者' : '已参与预报名：参加者·个人报名'),
          findsOneWidget,
        );
      },
    );
  }

  queueTestWidgets(
    'closing the guide does not acknowledge it; failed storage still configures',
    (tester) async {
      final h = _Harness(tester)..preferences.failWrites = true;
      h.enrollBegin = h.now.add(const Duration(minutes: 10));
      await h.mount();
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      await tester.tap(find.text('稍后配置'));
      await h.pumpFlow();
      expect(h.preferences.writes, 0);
      expect(h.container.read(activityRegistrationDraftStoreProvider), isEmpty);
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      expect(find.text('预报名说明'), findsOneWidget);
      await tester.tap(find.text('开始配置'));
      await h.pumpFlow();
      await h.acceptAutomaticSave();
      expect(h.preferences.writes, 1);
      // 原型排队脚：先取消队列，预报名按钮才会重新出现。
      await tester.tap(find.text('取消预报名'));
      await h.pumpFlow();
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      expect(find.text('预报名说明'), findsNothing);
      expect(h.preferences.writes, 1);
      expect(
        h.container.read(activityRegistrationDraftStoreProvider),
        hasLength(1),
      );
    },
  );

  queueTestWidgets(
    'a slow guide lookup near opening does not delay configuration',
    (tester) async {
      final h = _Harness(tester);
      h.enrollBegin = h.now.add(const Duration(minutes: 4));
      h.preferences.readGate = Completer<void>();
      await h.mount();
      await tester.tap(find.text('预报名'));
      await h.pumpFlow();
      await tester.pump(const Duration(minutes: 2));
      h.preferences.readGate!.complete();
      await h.pumpFlow();
      await h.acceptAutomaticSave();
      expect(find.text('预报名说明'), findsNothing);
      expect(h.preferences.writes, 0);
      expect(
        h.container.read(activityRegistrationDraftStoreProvider),
        hasLength(1),
      );
    },
  );

  queueTestWidgets('opening while the guide is visible only saves choices', (
    tester,
  ) async {
    final h = _Harness(tester);
    h.enrollBegin = h.now.add(const Duration(minutes: 4));
    await h.mount();
    await tester.tap(find.text('预报名'));
    await h.pumpFlow();
    await tester.pump(const Duration(minutes: 5));
    await tester.tap(find.text('开始配置'));
    await h.pumpFlow();
    expect(
      h.container.read(activityRegistrationDraftStoreProvider),
      hasLength(1),
    );
    expect(find.text('配置已保存，报名已开启，请点击立即报名。'), findsOneWidget);
    expect(h.count(_verify), 0);
    expect(h.count(_confirm), 0);
    expect(find.text('预报名'), findsOneWidget);
  });

  queueTestWidgets('cancelled draft editing preserves the original choice', (
    tester,
  ) async {
    final h = _Harness(tester)
      ..rules = [
        {'role': 2, 'type': 1},
        {'role': 3, 'type': 1},
      ];
    h.enrollBegin = h.now.add(const Duration(minutes: 2));
    await h.mount();
    await tester.tap(find.text('预报名'));
    await h.pumpFlow();
    await tester.tap(find.text('参加者 · 个人报名'));
    await h.pumpFlow();
    await h.acceptAutomaticSave();
    final original = h.container
        .read(activityRegistrationDraftStoreProvider)
        .values
        .single;
    // 原型排队脚：先取消队列，预报名按钮才会重新出现。
    await tester.tap(find.text('取消预报名'));
    await h.pumpFlow();
    await tester.tap(find.text('预报名'));
    await h.pumpFlow();
    Navigator.of(tester.element(find.text('选择报名类型'))).pop();
    await h.pumpFlow();
    expect(
      h.container.read(activityRegistrationDraftStoreProvider).values.single,
      same(original),
    );
    expect(h.count(_verify), 0);
    expect(h.count(_confirm), 0);
  });

  for (final role in [2, 3]) {
    queueTestWidgets(
      'unique personal role $role submits without confirmation but with live verification',
      (tester) async {
        final h = _Harness(tester)
          ..rules = [
            {'role': role, 'type': 1},
            {'role': role, 'type': 1},
          ];
        await h.mount();
        await tester.tap(find.text('立即报名'));
        await tester.tap(find.text('立即报名'));
        await tester.pumpAndSettle();
        expect(find.text('确认报名'), findsNothing);
        expect(h.count(_verify), 1);
        expect(h.count(_confirm), 1);
        expect(h.sentBodies[_confirm]?['role'], role);
        expect(h.sentBodies[_confirm]?['enrollWay'], 1);
        expect(h.sentBodies[_confirm]?['viewNumber'], role == 3 ? 1 : 0);
        expect(h.sentBodies[_confirm]?['personalNumber'], role == 2 ? 1 : 0);
      },
    );
  }

  queueTestWidgets(
    'a lost participant draft never silently submits as observer',
    (tester) async {
      final h = _Harness(tester)
        ..rules = [
          {'role': 3, 'type': 1},
        ];
      await h.mount();
      h.container
          .read(activityRegistrationDraftStoreProvider.notifier)
          .save(
            ActivityRegistrationDraft(
              activityId: '41032',
              currentUserId: 'owner',
              role: 2,
              enrollWay: 1,
              updatedAt: h.now,
            ),
          );
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.count(_confirm), 0);
      expect(find.textContaining('原报名配置已失效'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.textContaining('观摩者身份报名'),
        ),
        findsOneWidget,
      );
      // sheet 从底部滑入：先等入口动画走完，底部按钮进视口后再点。
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.widgetWithText(TextButton, '返回'));
      await h.pumpFlow();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      await tester.pump(const Duration(milliseconds: 2300));
      await h.pumpFlow();
      expect(h.count(_confirm), 0);
      expect(find.textContaining('原报名配置已失效'), findsOneWidget);
    },
  );

  queueTestWidgets(
    'a full saved role never switches to another available role',
    (tester) async {
      final h = _Harness(tester)
        ..rules = [
          {'role': 2, 'type': 1},
          {'role': 3, 'type': 1},
        ]
        ..remaining = 0
        ..totalRemaining = 10;
      await h.mount();
      h.container
          .read(activityRegistrationDraftStoreProvider.notifier)
          .save(
            ActivityRegistrationDraft(
              activityId: '41032',
              currentUserId: 'owner',
              role: 2,
              enrollWay: 1,
              updatedAt: h.now,
            ),
          );
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.count(_confirm), 0);
      expect(h.count(_verify), 0);
      expect(find.text('选择报名类型'), findsNothing);
    },
  );

  for (final boundary in [-1, 0, 1]) {
    queueTestWidgets(
      'opening and closing use existing exact time boundaries: $boundary ms',
      (tester) async {
        final h = _Harness(tester);
        h.enrollBegin = h.now.add(const Duration(minutes: 4));
        h.enrollEnd = h.enrollBegin.add(const Duration(hours: 1));
        await h.mount();
        h.manualNow = h.enrollBegin.add(Duration(milliseconds: boundary));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await h.pumpFlow();
        expect(find.text('预报名'), findsOneWidget);
        expect(h.count(_verify), 0);
        expect(h.count(_confirm), 0);
        h.manualNow = h.enrollEnd!.add(Duration(milliseconds: boundary));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await h.pumpFlow();
        // 「报名已结束」同时出现在阶段 chip 与主按钮上，只断言按钮。
        expect(
          find.descendant(of: primaryButton(), matching: find.text('报名已结束')),
          boundary > 0 ? findsOneWidget : findsNothing,
        );
        expect(find.text('预报名'), boundary > 0 ? findsNothing : findsOneWidget);
        expect(h.count(_detail), 1);
      },
    );
  }

  queueTestWidgets(
    'backward clock changes and foreground resume recompute actions',
    (tester) async {
      final h = _Harness(tester);
      h.enrollBegin = h.now.add(const Duration(minutes: 4));
      await h.mount();
      h.manualNow = h.enrollBegin.add(const Duration(seconds: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.pumpFlow();
      expect(find.text('预报名'), findsOneWidget);
      h.manualNow = h.enrollBegin.subtract(const Duration(seconds: 10));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.pumpFlow();
      expect(find.text('预报名'), findsOneWidget);
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
    },
  );

  queueTestWidgets(
    'closing during live verification prevents the final write',
    (tester) async {
      final h = _Harness(tester)..verifyGate = Completer<void>();
      h.enrollEnd = h.now.add(const Duration(seconds: 2));
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.count(_verify), 1);
      await tester.pump(const Duration(seconds: 3));
      h.verifyGate!.complete();
      await h.pumpFlow();
      expect(h.count(_confirm), 0);
      expect(h.container.read(activityRegistrationSubmissionProvider), isEmpty);
    },
  );

  queueTestWidgets(
    'logout and same-account login cannot continue an old verification',
    (tester) async {
      final h = _Harness(tester)..verifyGate = Completer<void>();
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      final auth = h.container.read(authProvider.notifier) as _Auth;
      await auth.logout();
      auth.changeAccount('owner');
      await h.pumpFlow();
      h.verifyGate!.complete();
      await h.pumpFlow();
      expect(h.count(_confirm), 0);
      expect(h.container.read(activityRegistrationSubmissionProvider), isEmpty);
      await tester.pumpAndSettle();
    },
  );

  for (final response in <Object?>[
    null,
    '',
    {'status': '报名成功'},
    '未知返回',
  ]) {
    queueTestWidgets(
      'unknown sent response stays protected across page reentry: $response',
      (tester) async {
        final h = _Harness(tester)
          ..confirmData = response
          ..resultData = [null];
        await h.mount();
        await tester.tap(find.text('立即报名'));
        await tester.pumpAndSettle();
        expect(h.count(_confirm), 1);
        expect(find.text('查询结果'), findsOneWidget);
        expect(find.text('预报名'), findsNothing);
        await h.leave();
        await h.mount();
        await tester.pumpAndSettle();
        expect(find.text('查询结果'), findsOneWidget);
        await tester.tap(find.text('查询结果'));
        await tester.pumpAndSettle();
        expect(find.text('查询结果'), findsOneWidget);
        expect(h.count(_confirm), 1);
      },
    );
  }

  queueTestWidgets(
    'a sent timeout recovers by querying without another write',
    (tester) async {
      final h = _Harness(tester)..confirmTimeout = true;
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await tester.pumpAndSettle();
      expect(find.text('查询结果'), findsOneWidget);
      await tester.tap(find.text('查询结果'));
      await tester.pumpAndSettle();
      expect(h.count(_confirm), 1);
      expect(h.registered, isTrue);
      expect(find.text('查询结果'), findsNothing);
    },
  );

  queueTestWidgets(
    'processing polls are bounded and never reopen the submit button',
    (tester) async {
      final h = _Harness(tester)
        ..confirmData = '报名请求已接收，正在处理中'
        ..resultData = ['报名请求已接收，正在处理中'];
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await tester.pumpAndSettle();
      expect(h.count(ApiEndpoints.enrollResult), 4);
      expect(h.count(_confirm), 1);
      expect(find.text('查询结果'), findsOneWidget);
      expect(find.text('立即报名'), findsNothing);
      expect(find.text('预报名'), findsNothing);
      expect(
        h.container
            .read(activityRegistrationSubmissionProvider)
            .values
            .single
            .phase,
        RegistrationSubmissionPhase.processing,
      );
    },
  );

  queueTestWidgets(
    'leaving during a sent write keeps protection and records its result',
    (tester) async {
      final h = _Harness(tester)..confirmGate = Completer<void>();
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.count(_confirm), 1);
      await h.leave();
      h.confirmGate!.complete();
      await h.pumpFlow();
      expect(
        h.container
            .read(activityRegistrationSubmissionProvider)
            .values
            .single
            .phase,
        RegistrationSubmissionPhase.succeeded,
      );
      await h.mount();
      await tester.pumpAndSettle();
      expect(find.text('立即报名'), findsNothing);
      expect(h.count(_confirm), 1);
    },
  );

  for (final data in <Object?>[
    'invalid',
    <String, Object?>{},
    {'roleName': '未知角色'},
  ]) {
    queueTestWidgets('invalid verification prevents final submit: $data', (
      tester,
    ) async {
      final h = _Harness(tester)..verifyData = data;
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await tester.pumpAndSettle();
      if (data is Map && data.isEmpty) {
        // Empty score data has the existing documented role fallback.
        expect(h.count(_confirm), 1);
      } else {
        expect(h.count(_confirm), 0);
        expect(
          h.container.read(activityRegistrationSubmissionProvider),
          isEmpty,
        );
      }
    });
  }

  queueTestWidgets(
    'fresh detail is reused; submission synchronizes after cooldown',
    (tester) async {
      final h = _Harness(tester);
      await h.mount();
      expect(h.count(_verify), 0);
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.count(_detail), 1);
      expect(h.count(_my), 1);
      expect(h.count(_type), 1);
      expect(h.count(_verify), 1);
      expect(find.text('确认报名'), findsNothing);
      await h.pumpFlow();
      expect(h.count(_confirm), 1);
      expect(h.count(_detail), 1);
      await tester.pumpAndSettle();
      expect(h.count(_detail), 2);
      expect(h.count(_my), 2);
      expect(
        h.times(_detail).last.difference(h.times(_detail).first),
        greaterThanOrEqualTo(ActivityDetailRequests.minimumInterval),
      );
      expect(find.text('报名成功'), findsOneWidget);
      expect(h.count(_verify), 1);
      expect(h.rateLimitViolations, 0);
      expect(
        tester.widget<SignupButton>(find.byType(SignupButton)).loading,
        isFalse,
      );
    },
  );

  queueTestWidgets(
    'expired detail is read again before live enrollment checks',
    (tester) async {
      final h = _Harness(tester);
      await h.mount();
      await tester.pump(const Duration(seconds: 5));
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.count(_detail), 2);
      expect(
        h.paths,
        containsAllInOrder([_my, _detail, _my, _detail, _type, _verify]),
      );
      expect(h.rateLimitViolations, 0);
      await tester.pumpAndSettle();
    },
  );

  queueTestWidgets(
    'registration opening changes the action without a full detail read',
    (tester) async {
      final h = _Harness(tester);
      h.enrollBegin = DateTime.now().add(const Duration(seconds: 3));
      await h.mount();
      expect(find.text('预报名'), findsOneWidget);
      expect(h.count(_type), 0);
      expect(h.count(_verify), 0);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(h.count(_detail), 1);
      expect(find.text('立即报名'), findsOneWidget);
      expect(h.count(_verify), 0);
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.count(_detail), 2);
      expect(h.count(_verify), 1);
      await tester.pumpAndSettle();
    },
  );

  queueTestWidgets('concurrent pull refreshes share one delayed HTTP chain', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.mount();
    final refresh = tester
        .widget<AppPullRefresh>(find.byType(AppPullRefresh))
        .onRefresh;
    final first = refresh();
    final second = refresh();
    await tester.pump(const Duration(seconds: 1));
    expect(h.count(_detail), 1);
    await tester.pump(const Duration(milliseconds: 1300));
    await Future.wait([first, second]);
    await tester.pumpAndSettle();
    expect(h.count(_detail), 2);
    expect(h.count(_my), 2);
    expect(h.count(_verify), 0);
    expect(h.rateLimitViolations, 0);
  });

  queueTestWidgets('initial provider read survives refresh and is shared', (
    tester,
  ) async {
    final h = _Harness(tester);
    final gate = Completer<void>();
    h.detailGate = gate;
    final provider = activityDetailSnapshotProvider('41032');
    final subscription = h.container.listen(provider, (_, _) {});
    await h.pumpFlow();
    expect(h.count(_detail), 1);
    final refreshed = h.container.refresh(provider.future);
    await tester.pump();
    expect(h.count(_detail), 1);
    gate.complete();
    await h.pumpFlow();
    expect(h.container.read(provider).hasValue, isTrue);
    expect((await refreshed).activity.id, '41032');
    subscription.close();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
    expect(h.count(_my), 1);
  });

  queueTestWidgets('failed reads retain content and retry observes cooldown', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.mount();
    h.detailError = '请勿频繁操作';
    final refresh = tester
        .widget<AppPullRefresh>(find.byType(AppPullRefresh))
        .onRefresh;
    final failed = refresh();
    await tester.pump(const Duration(milliseconds: 2300));
    await failed;
    await tester.pump();
    expect(find.text('请求时序测试活动'), findsWidgets);
    expect(find.text('请勿频繁操作'), findsOneWidget);
    h.detailError = null;
    final retry = refresh();
    await tester.pump(const Duration(seconds: 1));
    expect(h.count(_detail), 2);
    await tester.pump(const Duration(milliseconds: 1300));
    await retry;
    await tester.pumpAndSettle();
    expect(h.count(_detail), 3);
    expect(h.rateLimitViolations, 0);
  });

  queueTestWidgets(
    'quick reentry keeps cooldown but never reuses completed detail',
    (tester) async {
      final h = _Harness(tester);
      await h.mount();
      await h.leave();
      await h.mount();
      expect(h.count(_detail), 1);
      await tester.pump(const Duration(milliseconds: 2300));
      await tester.pumpAndSettle();
      expect(h.count(_detail), 2);
      expect(h.rateLimitViolations, 0);
    },
  );

  queueTestWidgets('leaving before cooldown ends cancels the queued read', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.mount();
    final refresh = tester
        .widget<AppPullRefresh>(find.byType(AppPullRefresh))
        .onRefresh();
    await tester.pump();
    await h.leave();
    await tester.pump(const Duration(seconds: 3));
    await refresh;
    expect(h.count(_detail), 1);
    expect(h.count(_my), 1);
    expect(tester.takeException(), isNull);
  });

  queueTestWidgets(
    'account switch cancels queued reads and isolates new detail',
    (tester) async {
      final h = _Harness(tester);
      await h.mount();
      final refresh = tester
          .widget<AppPullRefresh>(find.byType(AppPullRefresh))
          .onRefresh();
      await tester.pump();
      (h.container.read(authProvider.notifier) as _Auth).changeAccount('other');
      await tester.pumpAndSettle();
      await refresh;
      expect(h.count(_detail), 2);
      await tester.pump(const Duration(seconds: 3));
      expect(h.count(_detail), 2);
      expect(tester.takeException(), isNull);
    },
  );

  queueTestWidgets(
    'account switch cancels the old chain before its second endpoint',
    (tester) async {
      final h = _Harness(tester);
      final gate = Completer<void>();
      h.enrollmentGate = gate;
      await h.mount();
      expect(h.count(_my), 1);
      expect(h.count(_detail), 0);
      h.enrollmentGate = null;
      (h.container.read(authProvider.notifier) as _Auth).changeAccount('other');
      await tester.pumpAndSettle();
      expect(h.count(_detail), 1);
      gate.complete();
      await tester.pumpAndSettle();
      expect(h.count(_detail), 1);
      expect(tester.takeException(), isNull);
    },
  );

  queueTestWidgets(
    'live type preview is shared with signup, never duplicated in flight',
    (tester) async {
      final h = _Harness(tester);
      final gate = Completer<void>();
      h.typeGate = gate;
      await h.mount();
      expect(h.count(_type), 1);
      await tester.tap(find.text('立即报名'));
      await tester.pump();
      expect(h.count(_type), 1);
      gate.complete();
      await h.pumpFlow();
      expect(h.count(_type), 1);
      expect(h.count(_verify), 1);
      expect(find.text('确认报名'), findsNothing);
      expect(h.count(_confirm), 1);
      await tester.pumpAndSettle();
    },
  );

  queueTestWidgets(
    'post-write sync does not join a pre-write detail response',
    (tester) async {
      final h = _Harness(tester)..confirmGate = Completer<void>();
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      final gate = Completer<void>();
      h.detailGate = gate;
      final refresh = h.container.refresh(
        activityDetailSnapshotProvider('41032').future,
      );
      await tester.pump(const Duration(milliseconds: 2300));
      expect(h.count(_detail), 2);
      h.confirmGate!.complete();
      await h.pumpFlow();
      expect(h.count(_confirm), 1);
      h.detailGate = null;
      gate.complete();
      await h.pumpFlow();
      await refresh;
      expect(h.count(_detail), 2);
      await tester.pumpAndSettle();
      expect(h.count(_detail), 3);
      expect(
        h.container
            .read(activityDetailSnapshotProvider('41032'))
            .requireValue
            .enrollment
            .status,
        2,
      );
      expect(h.rateLimitViolations, 0);
    },
  );

  queueTestWidgets(
    'successful write is preserved if final synchronization fails',
    (tester) async {
      final h = _Harness(tester)..confirmGate = Completer<void>();
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      h.detailError = '服务器暂不可用';
      h.confirmGate!.complete();
      await tester.pumpAndSettle();
      expect(h.count(_confirm), 1);
      expect(find.text('报名成功，但最新活动信息同步失败，请稍后刷新。'), findsOneWidget);
      expect(
        tester.widget<SignupButton>(find.byType(SignupButton)).loading,
        isFalse,
      );
    },
  );

  queueTestWidgets('initial failure retry cannot bypass the request interval', (
    tester,
  ) async {
    final h = _Harness(tester)..detailError = '首次详情读取失败';
    await h.mount();
    expect(find.text('首次详情读取失败'), findsOneWidget);
    h.detailError = null;
    await tester.tap(find.text('重试'));
    await tester.pump(const Duration(seconds: 1));
    expect(h.count(_detail), 1);
    expect(find.text('首次详情读取失败'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    expect(h.count(_detail), 2);
    expect(h.rateLimitViolations, 0);
  });

  queueTestWidgets(
    'switching activity ignores the previous delayed detail response',
    (tester) async {
      final h = _Harness(tester);
      final gate = Completer<void>();
      h.detailGate = gate;
      await h.mount();
      h.detailGate = null;
      await h.mount(id: '42000');
      await tester.pumpAndSettle();
      gate.complete();
      await h.pumpFlow();
      expect(h.count(_detail), 2);
      expect(
        h.container
            .read(activityDetailSnapshotProvider('42000'))
            .requireValue
            .activity
            .id,
        '42000',
      );
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(h.log.where((entry) => entry.path == _verify).last.id, '42000');
      expect(h.count(_detail), 2);
      await tester.pumpAndSettle();
    },
  );

  queueTestWidgets(
    'switching activity while signup waits prevents the old submission chain',
    (tester) async {
      final h = _Harness(tester);
      final gate = Completer<void>();
      h.typeGate = gate;
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      h.typeGate = null;
      await h.mount(id: '42000');
      gate.complete();
      await h.pumpFlow();
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
      expect(find.text('确认以参加者身份报名该活动？'), findsNothing);
      expect(
        tester.widget<SignupButton>(find.byType(SignupButton)).loading,
        isFalse,
      );
      await h.leave();
    },
  );

  queueTestWidgets(
    'a pending type error is shared and preserves the server message',
    (tester) async {
      final h = _Harness(tester)..typeError = '报名暂未开放';
      final gate = Completer<void>();
      h.typeGate = gate;
      await h.mount();
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      gate.complete();
      await tester.pumpAndSettle();
      expect(h.count(_type), 1);
      expect(h.count(_verify), 0);
      expect(find.text('报名暂未开放'), findsWidgets);
      expect(
        tester.widget<SignupButton>(find.byType(SignupButton)).loading,
        isFalse,
      );
    },
  );

  for (final age in [2199, 2200, 5000]) {
    queueTestWidgets(
      'type reuse expires at $age milliseconds from completion',
      (tester) async {
        final h = _Harness(tester);
        await h.mount();
        final provider = activityEnrollmentAvailabilityProvider('41032');
        final notifier = h.container.read(provider.notifier);
        h.remaining = 3;
        await tester.pump(
          h.typeCompletedAt.last
              .add(Duration(milliseconds: age))
              .difference(tester.binding.clock.now()),
        );
        final result = notifier.ensureForEnrollment();
        await h.pumpFlow();
        expect((await result).countNumber, age < 2200 ? 10 : 3);
        expect(h.count(_type), age < 2200 ? 1 : 2);
        expect(
          h.container.read(provider).requireValue.countNumber,
          age < 2200 ? 10 : 3,
        );
        expect(h.rateLimitViolations, 0);
      },
    );
  }

  queueTestWidgets('long type reads share every signup consumer', (
    tester,
  ) async {
    final h = _Harness(tester)..typeGate = Completer<void>();
    await h.mount();
    final notifier = h.container.read(
      activityEnrollmentAvailabilityProvider('41032').notifier,
    );
    final first = notifier.ensureForEnrollment();
    final second = notifier.ensureForEnrollment();
    await tester.pump(const Duration(seconds: 3));
    expect(h.count(_type), 1);
    h.typeGate!.complete();
    await h.pumpFlow();
    expect((await first).countNumber, 10);
    expect(await second, same(await first));
    expect(h.count(_type), 1);
  });

  queueTestWidgets('type failure retries after its completion cooldown', (
    tester,
  ) async {
    final h = _Harness(tester)..typeError = '类型服务暂不可用';
    await h.mount();
    h.typeError = null;
    await tester.tap(find.text('立即报名'));
    await tester.pump(const Duration(seconds: 1));
    expect(h.count(_type), 1);
    expect(
      tester.widget<SignupButton>(find.byType(SignupButton)).loading,
      isTrue,
    );
    await tester.pump(const Duration(milliseconds: 1400));
    await h.pumpFlow();
    expect(h.count(_type), 2);
    expect(h.count(_verify), 1);
    expect(h.rateLimitViolations, 0);
    await tester.pumpAndSettle();
  });

  queueTestWidgets(
    'failed type refresh cannot revive successful preview data',
    (tester) async {
      final h = _Harness(tester);
      await h.mount();
      final provider = activityEnrollmentAvailabilityProvider('41032');
      final notifier = h.container.read(provider.notifier);
      h.typeError = '刷新类型失败';
      notifier.invalidateData();
      final failed = notifier.ensureForEnrollment().then<Object>(
        (data) => data,
        onError: (Object error) => error,
      );
      await tester.pump(const Duration(milliseconds: 2300));
      await h.pumpFlow();
      expect(await failed, isA<ApiException>());
      expect(h.container.read(provider).hasError, isTrue);
      h.typeError = null;
      h.remaining = 4;
      final retry = notifier.ensureForEnrollment();
      await tester.pump(const Duration(seconds: 1));
      expect(h.count(_type), 2);
      await tester.pump(const Duration(milliseconds: 1300));
      await h.pumpFlow();
      expect((await retry).countNumber, 4);
      expect(h.count(_type), 3);
      expect(h.rateLimitViolations, 0);
    },
  );

  queueTestWidgets(
    'a full-detail refresh failure invalidates type data immediately',
    (tester) async {
      final h = _Harness(tester);
      await h.mount();
      final provider = activityEnrollmentAvailabilityProvider('41032');
      final notifier = h.container.read(provider.notifier);
      final previousGeneration = notifier.generation;
      h.detailError = '详情刷新失败';
      final refresh = tester
          .widget<AppPullRefresh>(find.byType(AppPullRefresh))
          .onRefresh();
      expect(notifier.generation, greaterThan(previousGeneration));
      await tester.pump(const Duration(milliseconds: 2300));
      await refresh;
      h.remaining = 2;
      final newType = notifier.ensureForEnrollment();
      await h.pumpFlow();
      expect((await newType).countNumber, 2);
      expect(h.count(_type), 2);
      expect(h.count(_verify), 0);
    },
  );

  queueTestWidgets(
    'window resizing does not renew type freshness or send requests',
    (tester) async {
      final h = _Harness(tester);
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());
      tester.view.devicePixelRatio = 1;
      await h.mount();
      for (var width = 320; width <= 1600; width += 40) {
        tester.view.physicalSize = Size(width.toDouble(), 900);
        await tester.pump(const Duration(milliseconds: 70));
        expect(tester.takeException(), isNull);
      }
      expect(h.count(_type), 1);
      h.remaining = 7;
      final newType = h.container
          .read(activityEnrollmentAvailabilityProvider('41032').notifier)
          .ensureForEnrollment();
      await h.pumpFlow();
      expect((await newType).countNumber, 7);
      expect(h.count(_type), 2);
    },
  );

  queueTestWidgets(
    'type cooldown is shared across activities without sharing data',
    (tester) async {
      final h = _Harness(tester);
      await h.mount();
      h.remaining = 6;
      await h.mount(id: '42000');
      expect(h.count(_type), 1);
      await tester.pump(const Duration(milliseconds: 2300));
      await h.pumpFlow();
      expect(h.count(_type), 2);
      expect(h.log.where((entry) => entry.path == _type).last.id, '42000');
      expect(
        h.container
            .read(activityEnrollmentAvailabilityProvider('42000'))
            .requireValue
            .countNumber,
        6,
      );
      expect(h.rateLimitViolations, 0);
    },
  );

  queueTestWidgets('unused queued type read is canceled before sending', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.mount();
    final subscription = h.container.listen(
      activityEnrollmentAvailabilityProvider('42000'),
      (_, _) {},
    );
    await tester.pump();
    subscription.close();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(seconds: 3));
    expect(h.count(_type), 1);
    expect(tester.takeException(), isNull);
  });

  queueTestWidgets('account change cancels old type and prevents old signup', (
    tester,
  ) async {
    final h = _Harness(tester)..typeGate = Completer<void>();
    final oldGate = h.typeGate!;
    await h.mount();
    await tester.tap(find.text('立即报名'));
    await tester.pump();
    h.typeGate = null;
    h.remaining = 5;
    (h.container.read(authProvider.notifier) as _Auth).changeAccount('other');
    await h.pumpFlow();
    oldGate.complete();
    await tester.pumpAndSettle();
    expect(
      h.container
          .read(activityEnrollmentAvailabilityProvider('41032'))
          .requireValue
          .countNumber,
      5,
    );
    expect(h.count(_verify), 0);
    expect(h.count(_confirm), 0);
    expect(
      tester.widget<SignupButton>(find.byType(SignupButton)).loading,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  queueTestWidgets('same account logout and login never revive old type data', (
    tester,
  ) async {
    final h = _Harness(tester);
    await h.mount();
    final auth = h.container.read(authProvider.notifier) as _Auth;
    await auth.logout();
    await h.pumpFlow();
    h.remaining = 8;
    auth.changeAccount('owner');
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    expect(
      h.container
          .read(activityEnrollmentAvailabilityProvider('41032'))
          .requireValue
          .countNumber,
      8,
    );
    expect(h.count(_type), 2);
    expect(h.rateLimitViolations, 0);
  });

  queueTestWidgets(
    'pre-mutation type result cannot supply replacement generation',
    (tester) async {
      final h = _Harness(tester)..typeGate = Completer<void>();
      final oldGate = h.typeGate!;
      await h.mount();
      final provider = activityEnrollmentAvailabilityProvider('41032');
      final notifier = h.container.read(provider.notifier);
      notifier.invalidateData();
      h.typeGate = null;
      h.remaining = 9;
      final refreshed = notifier.ensureForEnrollment();
      await tester.pump();
      expect(h.container.read(provider).isLoading, isTrue);
      oldGate.complete();
      await tester.pump(const Duration(milliseconds: 2300));
      await h.pumpFlow();
      expect((await refreshed).countNumber, 9);
      expect(h.container.read(provider).requireValue.countNumber, 9);
      expect(h.count(_type), 2);
      expect(h.rateLimitViolations, 0);
    },
  );

  for (final scenario in [
    (role: 2, way: 1, platform: TargetPlatform.android),
    (role: 3, way: 1, platform: TargetPlatform.iOS),
    (role: 2, way: 2, platform: TargetPlatform.windows),
  ]) {
    queueTestWidgets('saved choice submits without dialogs on $scenario', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = _Harness(tester)
        ..rules = [
          {'role': 2, 'type': 3, 'teamSize': 5},
          {'role': 3, 'type': 1},
        ]
        ..confirmGate = Completer<void>();
      await h.mount();
      h.container
          .read(activityRegistrationDraftStoreProvider.notifier)
          .save(
            ActivityRegistrationDraft(
              activityId: '41032',
              currentUserId: 'owner',
              role: scenario.role,
              enrollWay: scenario.way,
              teamId: scenario.way == 2 ? 10 : null,
              updatedAt: h.now,
            ),
          );
      await tester.tap(find.text('立即报名'));
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('正在按已配置的信息报名'), findsOneWidget);
      expect(h.count(_verify), 1);
      expect(h.count(_confirm), 1);
      expect(h.sentBodies[_confirm]?['role'], scenario.role);
      expect(h.sentBodies[_confirm]?['enrollWay'], scenario.way);
      expect(
        h.count(ApiEndpoints.teamVerifyScope),
        scenario.way == 2 ? 1 : 0,
      );
      final typeCalls = h.count(_type);
      if (scenario.platform == TargetPlatform.windows) {
        for (final width in [
          for (var width = 320; width <= 1600; width += 40) width,
          for (var width = 1600; width >= 320; width -= 40) width,
        ]) {
          tester.view.physicalSize = Size(width.toDouble(), 800);
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull);
        }
      }
      expect(h.count(_type), typeCalls);
      expect(h.count(_confirm), 1);
      h.confirmGate!.complete();
      await tester.pumpAndSettle();
      expect(h.registered, isTrue);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant({scenario.platform}));
  }

  for (final role in [2, 3]) {
    queueTestWidgets(
      'explicit personal choice $role needs no second confirmation',
      (tester) async {
        final h = _Harness(tester)
          ..rules = [
            {'role': 2, 'type': 1},
            {'role': 3, 'type': 1},
          ]
          ..confirmGate = Completer<void>();
        await h.mount();
        await tester.tap(find.text('立即报名'));
        await h.pumpFlow();
        expect(find.text('选择并报名'), findsOneWidget);
        expect(find.textContaining('个人报名 · 选择后直接报名'), findsNWidgets(2));
        expect(h.count(_verify), 0);
        await tester.tap(
          find.text(
            role == 2 ? '参加者 · 个人报名 · 选择后直接报名' : '观摩者 · 个人报名 · 选择后直接报名',
          ),
        );
        await h.pumpFlow();
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(BottomSheet), findsNothing);
        expect(h.count(_verify), 1);
        expect(h.count(_confirm), 1);
        expect(h.sentBodies[_confirm]?['role'], role);
        h.confirmGate!.complete();
        await tester.pumpAndSettle();
      },
    );
  }

  queueTestWidgets('canceling the formal choice never submits', (tester) async {
    final h = _Harness(tester)
      ..rules = [
        {'role': 2, 'type': 1},
        {'role': 3, 'type': 1},
      ];
    await h.mount();
    await tester.tap(find.text('立即报名'));
    await h.pumpFlow();
    Navigator.of(tester.element(find.text('选择并报名'))).pop();
    await tester.pumpAndSettle();
    expect(h.count(_verify), 0);
    expect(h.count(_confirm), 0);
    expect(h.container.read(activityRegistrationSubmissionProvider), isEmpty);
  });

  queueTestWidgets(
    'team scope failure releases the action and retains details',
    (tester) async {
      final h = _Harness(tester)
        ..rules = [
          {'role': 2, 'type': 2, 'teamSize': 5},
        ]
        ..scopeErrors = ['成员甲不在报名范围', '成员乙不在报名范围'];
      await h.mount();
      h.container
          .read(activityRegistrationDraftStoreProvider.notifier)
          .save(
            ActivityRegistrationDraft(
              activityId: '41032',
              currentUserId: 'owner',
              role: 2,
              enrollWay: 2,
              teamId: 10,
              updatedAt: h.now,
            ),
          );
      await tester.tap(find.text('立即报名'));
      await h.pumpFlow();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('团队成员不符合报名条件，请查看报名信息。'), findsOneWidget);
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
      expect(h.container.read(activityRegistrationSubmissionProvider), isEmpty);
      expect(
        tester.widget<SignupButton>(find.byType(SignupButton)).loading,
        isFalse,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.scrollUntilVisible(
        find.text('上次团队检查'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('成员甲不在报名范围\n成员乙不在报名范围'), findsOneWidget);
      (h.container.read(authProvider.notifier) as _Auth).changeAccount('other');
      await tester.pumpAndSettle();
      expect(find.text('上次团队检查'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  queueTestWidgets('refresh during confirmation stops the stale submission', (
    tester,
  ) async {
    final h = _Harness(tester)
      ..rules = [
        {'role': 3, 'type': 1},
      ];
    await h.mount();
    h.container
        .read(activityRegistrationDraftStoreProvider.notifier)
        .save(
          ActivityRegistrationDraft(
            activityId: '41032',
            currentUserId: 'owner',
            role: 2,
            enrollWay: 1,
            updatedAt: h.now,
          ),
        );
    await tester.tap(find.text('立即报名'));
    await h.pumpFlow();
    expect(find.textContaining('原报名配置已失效'), findsOneWidget);
    final refresh = tester
        .widget<AppPullRefresh>(find.byType(AppPullRefresh))
        .onRefresh();
    // sheet 从底部滑入：入口动画未完时底部按钮还在视口外，点不到；
    // 先等动画走完再点「确认报名」。
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(TextButton, '确认报名'));
    await h.pumpFlow();
    expect(h.count(_confirm), 0);
    expect(find.text('活动信息已更新，请重新发起报名。'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    await refresh;
    expect(h.rateLimitViolations, 0);
  });

  queueTestWidgets(
    'invalidating a just-resolved type stops the waiting signup',
    (tester) async {
      final h = _Harness(tester)..typeGate = Completer<void>();
      await h.mount();
      final notifier = h.container.read(
        activityEnrollmentAvailabilityProvider('41032').notifier,
      );
      final invalidation = notifier.ensureForEnrollment().then(
        (_) => notifier.invalidateData(),
      );
      await tester.tap(find.text('立即报名'));
      await tester.pump();
      h.typeGate!.complete();
      await h.pumpFlow();
      await invalidation;
      expect(h.count(_verify), 0);
      expect(h.count(_confirm), 0);
      expect(find.text('活动信息已更新，请重新发起报名。'), findsOneWidget);
      expect(
        tester.widget<SignupButton>(find.byType(SignupButton)).loading,
        isFalse,
      );
    },
  );

  for (final invalidRules in [false, true]) {
    queueTestWidgets(
      'zero capacity or empty types stop enrollment: $invalidRules',
      (tester) async {
        final h = _Harness(tester);
        h.remaining = invalidRules ? 10 : 0;
        h.emptyTypes = invalidRules;
        await h.mount();
        await tester.tap(find.text('立即报名'));
        await h.pumpFlow();
        expect(h.count(_type), 1);
        expect(h.count(_verify), 0);
        expect(h.count(_confirm), 0);
        expect(
          tester.widget<SignupButton>(find.byType(SignupButton)).loading,
          isFalse,
        );
      },
    );
  }
}

const _my = ApiEndpoints.myApplicantInfo;
const _detail = ApiEndpoints.activityDetail;
const _type = ApiEndpoints.enrollType;
const _verify = ApiEndpoints.verifyEnroll;
const _confirm = ApiEndpoints.confirmEnroll;

class _Harness {
  _Harness(this.tester) {
    final start = tester.binding.clock.now();
    _start = start;
    _wallStart = DateTime.now();
    requests = ActivityDetailRequests(
      elapsed: () => tester.binding.clock.now().difference(start),
    );
    dio.httpClientAdapter = StubAdapter(_reply);
    container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_Auth.new),
        activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
        activityRegistrationNowProvider.overrideWithValue(() => now),
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(preferences: preferences),
        ),
        activityDetailRequestsProvider.overrideWith((ref) {
          ref.listen(authProvider, (_, next) {
            if (next is AsyncData) {
              requests.synchronizeAccount(next.value?.openId);
            }
          });
          ref.onDispose(requests.dispose);
          return requests;
        }),
        activityEnrollmentTypeRequestsProvider.overrideWith((ref) {
          final typeRequests = ActivityReadRequests<EnrollmentTypeInfo>(
            elapsed: () => requests.elapsed,
            serializePerAccount: true,
            cancelRunningWhenUnused: true,
          );
          ref.listen(authProvider, (_, next) {
            if (next is AsyncData) {
              typeRequests.synchronizeAccount(next.value?.openId);
            }
          });
          ref.onDispose(typeRequests.dispose);
          return typeRequests;
        }),
        currentUserProvider.overrideWith(_User.new),
      ],
    );
    _activeHarnesses.add(this);
    addTearDown(dispose);
  }

  bool _disposed = false;
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    for (final gate in [
      enrollmentGate,
      detailGate,
      typeGate,
      verifyGate,
      confirmGate,
      preferences.readGate,
    ]) {
      if (gate != null && !gate.isCompleted) gate.complete();
    }
    await tester.pump(const Duration(seconds: 10));
    dio.close();
    _activeHarnesses.remove(this);
  }

  final WidgetTester tester;
  final dio = Dio();
  final preferences = MemoryRegistrationPreferences();
  late final DateTime _start;
  late final DateTime _wallStart;
  DateTime? manualNow;
  DateTime get now =>
      manualNow ??
      _wallStart.add(tester.binding.clock.now().difference(_start));
  final sentBodies = <String, Map<String, dynamic>>{};
  late final ProviderContainer container;
  late final ActivityDetailRequests requests;
  final log = <({String path, DateTime time, String account, String id})>[];
  DateTime enrollBegin = DateTime.now().subtract(const Duration(hours: 1));
  Completer<void>? enrollmentGate;
  Completer<void>? detailGate;
  Completer<void>? typeGate;
  Completer<void>? verifyGate;
  Completer<void>? confirmGate;
  List<Map<String, dynamic>> rules = [
    {'role': 2, 'type': 1},
  ];
  List<Map<String, dynamic>>? detailRules;
  List<Map<String, dynamic>> teams = [
    {
      'teamId': 10,
      'name': '校园志愿队',
      'memberNum': 3,
      'boysNum': 2,
      'girlsNum': 1,
      'captainId': 1001,
    },
  ];
  List<Object?> scopeErrors = [];
  Object? confirmData = '报名成功';
  List<Object?> resultData = ['报名成功'];
  bool confirmTimeout = false;
  bool verifyTimeout = false;
  bool syncAfterSuccess = true;
  String? verifyError;
  String? confirmError;
  Object? verifyData;
  DateTime? enrollEnd;
  int activityStatus = 4;
  int applicants = 0;
  int observerRemaining = 10;
  int? totalRemaining;
  String? detailError;
  String? typeError;
  int remaining = 10;
  bool emptyTypes = false;
  final typeCompletedAt = <DateTime>[];
  bool registered = false;
  bool separateRegistrations = false;
  Activity? sourceActivity;
  final registeredIds = <String>{};
  int rateLimitViolations = 0;
  List<String> get paths => log.map((entry) => entry.path).toList();
  int count(String path) => log.where((entry) => entry.path == path).length;
  List<DateTime> times(String path) => log
      .where((entry) => entry.path == path)
      .map((entry) => entry.time)
      .toList();

  void armOther(String id) {
    final original = container
        .read(activityRegistrationDraftStoreProvider)
        .values
        .first;
    final activity =
        (sourceActivity ??= container
                .read(activityDetailSnapshotProvider('41032'))
                .requireValue
                .activity)
            .copyWith(id: id, title: '队列活动$id');
    final draft = ActivityRegistrationDraft(
      activityId: id,
      currentUserId: original.currentUserId,
      role: original.role,
      enrollWay: original.enrollWay,
      teamId: original.teamId,
      teamName: original.teamName,
      ruleFingerprint: registrationRuleFingerprint(activity),
      updatedAt: now,
    );
    container.read(activityRegistrationDraftStoreProvider.notifier).save(draft);
    container
        .read(activityRegistrationQueueProvider.notifier)
        .arm(draft, activity);
  }

  Future<void> mount({String id = '41032'}) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: ActivityDetailPage(id: id)),
      ),
    );
    await pumpFlow();
  }

  Future<void> pumpFlow() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> acceptAutomaticSave() async {
    expect(find.text('开启预报名'), findsOneWidget);
    await tester.tap(find.text('确定'));
    await pumpFlow();
  }

  Future<void> configureAutomatic() async {
    await tester.tap(find.text('预报名'));
    await pumpFlow();
    if (find.text('开始配置').evaluate().isNotEmpty) {
      await tester.tap(find.text('开始配置'));
      await pumpFlow();
    }
    await acceptAutomaticSave();
  }

  Future<void> leave() async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SizedBox()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<ResponseBody> _reply(RequestOptions request) async {
    final now = this.now;
    final time = tester.binding.clock.now();
    final account = container.read(authProvider).requireValue!.openId;
    final body = request.data;
    if (body is Map<String, dynamic>) sentBodies[request.path] = Map.of(body);
    final id =
        '${request.queryParameters['id'] ?? request.queryParameters['activityId'] ?? (body is Map ? body['activityId'] : null) ?? '41032'}';
    final registeredHere = separateRegistrations
        ? registeredIds.contains(id)
        : registered;
    final previous = log
        .where(
          (entry) =>
              entry.path == request.path &&
              entry.account == account &&
              (request.path == _type || entry.id == id),
        )
        .lastOrNull;
    log.add((path: request.path, time: time, account: account, id: id));
    if ((request.path == _detail ||
            request.path == _my ||
            request.path == _type) &&
        previous != null &&
        time.difference(previous.time) < const Duration(seconds: 2)) {
      rateLimitViolations++;
      return jsonResponse({'code': 1049, 'message': '请勿频繁操作'});
    }
    switch (request.path) {
      case _my:
        final data = {
          'status': registeredHere ? 2 : 0,
          'statusName': registeredHere ? '报名通过' : '未报名',
          'isEnroll': !now.isBefore(enrollBegin),
        };
        await enrollmentGate?.future;
        return jsonResponse({'code': 0, 'data': data});
      case _detail:
        await detailGate?.future;
        if (detailError != null) {
          return jsonResponse({'code': 1049, 'message': detailError});
        }
        return jsonResponse({
          'code': 0,
          'data': {
            'id': int.parse(id),
            'name': '请求时序测试活动',
            'siteName': '校园',
            'status': activityStatus,
            'plate': 1,
            'beginTime': now.add(const Duration(days: 1)).toIso8601String(),
            'endTime': now.add(const Duration(days: 2)).toIso8601String(),
            'enrollBeginTime': enrollBegin.toIso8601String(),
            'enrollEndTime':
                (enrollEnd ?? _wallStart.add(const Duration(hours: 1)))
                    .toIso8601String(),
            'totalNumber': 10,
            'applicantsNumber': registeredHere ? 1 : applicants,
            'ruleList': detailRules ?? rules,
          },
        });
      case _type:
        final typeRemaining = remaining;
        await typeGate?.future;
        typeCompletedAt.add(tester.binding.clock.now());
        if (typeError != null) {
          return jsonResponse({'code': 1049, 'message': typeError});
        }
        return jsonResponse({
          'code': 0,
          'data': {
            'countNumber': totalRemaining ?? typeRemaining,
            'attendNumber': typeRemaining,
            'viewNumber': observerRemaining,
            'teamNumber': typeRemaining,
            'teamTotalNumber': typeRemaining,
            'maleNumber': 10,
            'femaleNumber': 10,
            'plate': 1,
            'ruleVoList': emptyTypes ? [] : rules,
          },
        });
      case _verify:
        await verifyGate?.future;
        if (verifyTimeout) {
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          );
        }
        if (verifyError != null) {
          return jsonResponse({'code': 1, 'message': verifyError});
        }
        return jsonResponse({
          'code': 0,
          'data':
              verifyData ??
              {'roleName': (request.data as Map)['role'] == 3 ? '观摩者' : '参加者'},
        });
      case _confirm:
        await confirmGate?.future;
        if (confirmTimeout) {
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          );
        }
        if (confirmError != null) {
          return jsonResponse({'code': 1, 'message': confirmError});
        }
        if (confirmData == '报名成功' && syncAfterSuccess) {
          registered = true;
          registeredIds.add(id);
        }
        return jsonResponse({'code': 0, 'data': confirmData});
      case ApiEndpoints.enrollResult:
        final index = count(request.path) - 1;
        final result =
            resultData[index < resultData.length
                ? index
                : resultData.length - 1];
        if (result == '报名成功' && syncAfterSuccess) registered = true;
        return jsonResponse({'code': 0, 'message': '成功', 'data': result});
      case ApiEndpoints.teamList:
        return jsonResponse({
          'code': 0,
          'data': {'records': teams},
        });
      case ApiEndpoints.teamVerifyScope:
        return jsonResponse({'code': 0, 'data': scopeErrors});
      case ApiEndpoints.checkCancelable:
        return jsonResponse({'code': 0, 'data': false});
    }
    fail('Unexpected request: ${request.path}');
  }
}

class _Auth extends Auth {
  @override
  Future<void> logout() async => state = const AsyncData(null);
  @override
  Future<AuthSession?> build() async => const AuthSession(
    openId: 'owner',
    littleOpenId: 'little',
    jwtToken: 'token',
  );

  void changeAccount(String id) {
    state = AsyncData(
      AuthSession(openId: id, littleOpenId: 'little', jwtToken: 'token'),
    );
  }
}

class _User extends CurrentUser {
  @override
  Future<UserModel?> build() async => const UserModel(userId: 1001, sex: 1);
  @override
  Future<void> refresh({bool force = false}) async {}
}

final _activeHarnesses = <_Harness>{};
void queueTestWidgets(
  String description,
  WidgetTesterCallback callback, {
  TestVariant<Object?> variant = const DefaultTestVariant(),
}) {
  testWidgets(description, (tester) async {
    try {
      await callback(tester);
    } finally {
      for (final harness in _activeHarnesses.toList()) {
        await harness.dispose();
      }
    }
  }, variant: variant);
}
