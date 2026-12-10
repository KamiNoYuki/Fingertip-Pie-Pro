import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_in_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_sign_status_section.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

/// 2-3 A 测试桩：本会话签到已完成（key 与面板查守卫的 key 一致）。
class _SucceededGuard extends ActivitySignInController {
  @override
  Map<(String, int, int), SignInResultKind> build() =>
      const {('open', 1, 20): SignInResultKind.succeeded};
}

void main() {
  // 2-3 A：本会话签到已完成的守卫桩（key = (openId, activityId, signId)）。
  testWidgets('completed sign-out shows green 已签退 text and keeps entries', (
    tester,
  ) async {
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
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              id: 20,
              name: '签退',
              buttonType: 2,
              buttonStatus: 2,
              handleStatus: 1,
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 完成态行尾：绿色「已签退」文字（代替按钮），不是 ProtoSmallButton。
    expect(find.text('已签退'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '已签退'), findsNothing);
    expect(
      tester.widget<Text>(find.text('已签退')).style?.color,
      const Color(0xFF477351),
    );
    expect(find.text('定位签退'), findsNothing);
    expect(find.text('签退已处理'), findsOneWidget);
    expect(find.text('已完成'), findsOneWidget);
    // 4 个额外入口不动：已完成签退时只剩「查看我的评价」+「查看本活动签到记录」。
    expect(find.text('查看我的评价'), findsOneWidget);
    expect(find.text('查看本活动签到记录'), findsOneWidget);
    expect(find.text('查看签退情况'), findsNothing);
    expect(find.text('扫描活动二维码'), findsNothing);
  });

  testWidgets('completed sign-in shows green 已签到 text and keeps entries', (
    tester,
  ) async {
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
          activitySignInProvider.overrideWith(_SucceededGuard.new),
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              id: 20,
              name: '签到',
              buttonType: 1,
              buttonStatus: 2,
              isHide: 0,
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 完成态行尾：绿色「已签到」文字（代替按钮），旧的
    // 「已处理，请查看记录」禁用按钮不再出现。
    expect(find.text('已签到'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '已签到'), findsNothing);
    expect(
      tester.widget<Text>(find.text('已签到')).style?.color,
      const Color(0xFF477351),
    );
    expect(find.text('定位签到'), findsNothing);
    expect(find.text('已处理，请查看记录'), findsNothing);
    expect(find.text('查看本活动签到记录'), findsOneWidget);
  });

  testWidgets('open sign-in still shows the button and no completed text', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              id: 20,
              name: '签到',
              buttonType: 1,
              buttonStatus: 2,
              isHide: 0,
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 未完成态保持现有按钮，不出现完成态尾文。
    expect(find.text('定位签到'), findsOneWidget);
    expect(find.text('已签到'), findsNothing);
    expect(find.text('已签退'), findsNothing);
    expect(find.text('已处理，请查看记录'), findsNothing);
  });

  for (final judge in [1, 3, 9]) {
    testWidgets('no evaluation preview for sign-out status $judge', (
      tester,
    ) async {
      const session = AuthSession(
        openId: 'open',
        littleOpenId: '',
        jwtToken: 'token',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWithBuild((_, _) async => session),
            activitySignButtonProvider('1').overrideWith(
              (ref) async => const ActivitySignButton(
                id: 20,
                name: '签退',
                buttonType: 2,
                buttonStatus: 2,
                handleStatus: 0,
              ),
            ),
            activitySignOutCheckProvider('1').overrideWith(
              (ref) async => ActivitySignOutCheck(
                judgeSignOut: judge,
                missingNames: const [],
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看签退情况'));
      await tester.pumpAndSettle();
      expect(find.text('查看评价项目（预览）'), findsNothing);
    });
  }
  testWidgets(
    'sign-out check opens a read-only evaluation preview with current ids',
    (tester) async {
      const session = AuthSession(
        openId: 'open',
        littleOpenId: '',
        jwtToken: 'token',
      );
      SignOutEvaluationRouteContext? received;
      final router = GoRouter(
        initialLocation: '/activity/1',
        routes: [
          GoRoute(
            path: '/activity/:id',
            builder: (_, _) => const Scaffold(
              body: ActivitySignStatusSection(activityId: '1'),
            ),
            routes: [
              GoRoute(
                path: 'evaluation-preview',
                builder: (_, state) {
                  received = state.extra as SignOutEvaluationRouteContext;
                  return const Scaffold(body: Text('评价预览'));
                },
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWithBuild((_, _) async => session),
            activitySignButtonProvider('1').overrideWith(
              (ref) async => const ActivitySignButton(
                id: 20,
                name: '签退',
                buttonType: 2,
                buttonStatus: 2,
                handleStatus: 0,
              ),
            ),
            activitySignOutCheckProvider('1').overrideWith(
              (ref) async =>
                  const ActivitySignOutCheck(judgeSignOut: 2, missingNames: []),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看签退情况'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看评价项目（预览）'));
      await tester.pumpAndSettle();
      expect(find.text('评价预览'), findsOneWidget);
      expect(received!.query.toQueryParameters(), {
        'activityId': 1,
        'signId': 20,
      });
      expect(identical(received!.session, session), isTrue);
    },
  );
  testWidgets('sign-out check reflows at large text while resizing', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              id: 20,
              name: '签退',
              buttonType: 2,
              buttonStatus: 2,
              handleStatus: 0,
            ),
          ),
          activitySignOutCheckProvider('1').overrideWith(
            (ref) async => const ActivitySignOutCheck(
              judgeSignOut: 2,
              missingNames: ['第一次签到', '第二次签到', '第三次签到'],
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
    await tester.tap(find.text('查看签退情况'));
    await tester.pumpAndSettle();
    expect(find.text('查看评价项目（预览）'), findsOneWidget);
    for (var width = 1280.0; width >= 320; width -= 80) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
  });
  testWidgets('sign-out query failure allows an explicit retry', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              name: '签退',
              buttonType: 2,
              buttonStatus: 2,
              handleStatus: 0,
            ),
          ),
          activitySignOutCheckProvider('1').overrideWith((ref) async {
            attempts++;
            if (attempts == 1) throw const ApiException('网络失败');
            return const ActivitySignOutCheck(
              judgeSignOut: 3,
              missingNames: [],
            );
          }),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看签退情况'));
    await tester.pumpAndSettle();
    expect(find.text('网络失败'), findsOneWidget);
    expect(attempts, 1);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('签退已关闭。'), findsOneWidget);
    expect(attempts, 2);
  });
  for (final scenario in [
    (judge: 1, names: <String>[], expected: '你已成功签退。'),
    (judge: 3, names: <String>[], expected: '签退已关闭。'),
    (judge: 2, names: <String>['签到一'], expected: '尚未完成的签到：签到一'),
    (judge: 2, names: <String>[], expected: '当前未查询到漏签批次。'),
    (judge: 2, names: null, expected: '漏签情况暂无法确认。'),
  ]) {
    testWidgets('sign-out check: ${scenario.expected}', (tester) async {
      var requests = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activitySignButtonProvider('1').overrideWith(
              (ref) async => const ActivitySignButton(
                name: '签退',
                buttonType: 2,
                buttonStatus: 2,
                handleStatus: 0,
              ),
            ),
            activitySignOutCheckProvider('1').overrideWith((ref) async {
              requests++;
              return ActivitySignOutCheck(
                judgeSignOut: scenario.judge,
                missingNames: scenario.names,
              );
            }),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看签退情况'));
      await tester.pumpAndSettle();
      expect(find.text(scenario.expected), findsOneWidget);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看签退情况'));
      await tester.pumpAndSettle();
      expect(requests, 2);
    });
  }
  testWidgets('shows button information and separate record statuses', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              name: '签到',
              buttonType: 1,
              buttonStatus: 2,
              missSignNum: 1,
            ),
          ),
          activitySignRecordsProvider('1').overrideWith(
            (ref) async => const [
              ActivitySignRecord(name: '签到', date: '日期', status: 3),
              ActivitySignRecord(name: '签退', date: '', status: 99),
            ],
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('签到'), findsOneWidget);
    expect(find.text('已开放 · 缺签 1 次'), findsOneWidget);
    await tester.tap(find.text('查看本活动签到记录'));
    await tester.pumpAndSettle();
    expect(find.text('已完成'), findsOneWidget);
    expect(find.text('签到失败'), findsOneWidget);
  });

  testWidgets('record states follow the original display branches', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activitySignButtonProvider('1').overrideWith(
            (ref) async =>
                const ActivitySignButton(name: '签到', buttonStatus: 9),
          ),
          activitySignRecordsProvider('1').overrideWith(
            (ref) async => [
              for (final value in [1, ' 2 ', '3', 4, null])
                ActivitySignRecord.fromJson({
                  'buttonName': '批次',
                  'signInStatus': value,
                }),
            ],
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('签到'), findsOneWidget);
    expect(find.textContaining('状态未知'), findsNothing);
    await tester.tap(find.text('查看本活动签到记录'));
    await tester.pumpAndSettle();
    expect(find.text('未开始'), findsOneWidget);
    expect(find.text('未签到'), findsOneWidget);
    expect(find.text('已完成'), findsOneWidget);
    expect(find.text('签到失败'), findsNWidgets(2));
  });
  testWidgets('text button status is displayed without enabling actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activitySignButtonProvider('1').overrideWith(
            (ref) async => ActivitySignButton.fromJson({
              'name': '签到',
              'buttonType': 1,
              'buttonStatus': '2',
              'id': 4,
              'isHide': 0,
            }),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ActivitySignStatusSection(activityId: '1')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('签到'), findsOneWidget);
    expect(find.text('已开放'), findsOneWidget);
    expect(find.text('定位签到'), findsNothing);
  });

  testWidgets('status and records reflow during continuous window resizing', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              name: '签到',
              buttonType: 1,
              buttonStatus: 2,
            ),
          ),
          activitySignRecordsProvider('1').overrideWith(
            (ref) async => const [
              ActivitySignRecord(name: '签到', date: '2026/11/05', status: 3),
            ],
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
    await tester.tap(find.text('查看本活动签到记录'));
    await tester.pumpAndSettle();
    for (var width = 1280.0; width >= 320; width -= 80) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
  });
}
