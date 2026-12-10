import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_out_evaluation_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

void main() {
  final query = SignOutEvaluationRuleQuery(
    activityId: 1,
    signId: 2,
    latitude: '',
    longitude: '',
    isEnrolled: 0,
    fileUrl: '',
    fileName: '',
    type: 1,
    isSignOuted: 0,
    checkOutType: 1,
  );
  final rules = [
    SignOutEvaluationRule.fromJson({'id': 1, 'itemName': '活动组织', 'type': 1}),
    SignOutEvaluationRule.fromJson({'id': 2, 'itemName': '意见建议', 'type': 2}),
    SignOutEvaluationRule.fromJson({'id': 3, 'itemName': '其他项目', 'type': 99}),
  ];
  testWidgets('a different account cannot read the originating preview', (
    tester,
  ) async {
    const original = AuthSession(
      openId: 'original',
      littleOpenId: '',
      jwtToken: 'old',
    );
    const other = AuthSession(
      openId: 'other',
      littleOpenId: '',
      jwtToken: 'new',
    );
    var calls = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild((_, _) async => other),
          signOutEvaluationRulesProvider(query).overrideWith((ref) async {
            calls++;
            return SignOutEvaluationPreparation(
              activityFields: SignOutActivityFields.fromJson({}),
              rules: rules,
            );
          }),
        ],
        child: MaterialApp(
          home: SignOutEvaluationPage(
            query: query,
            originatingSession: original,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('登录状态已改变，请返回活动重新查看。'), findsOneWidget);
    expect(calls, 0);
  });
  SignOutEvaluationPreparation prepare(List<SignOutEvaluationRule> items) =>
      SignOutEvaluationPreparation(
        activityFields: SignOutActivityFields.fromJson({}),
        rules: items,
      );
  testWidgets(
    'renders server items and warns before allowing unfinished evaluation',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            signOutEvaluationRulesProvider(query)
                .overrideWith((ref) async => prepare(rules)),
          ],
          child: MaterialApp(home: SignOutEvaluationPage(query: query)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('活动组织'), findsOneWidget);
      expect(find.text('意见建议'), findsOneWidget);
      expect(find.text('其他项目'), findsOneWidget);
      expect(find.text('此评价项目暂不支持，请在小程序中填写。'), findsOneWidget);
      expect(find.textContaining('暂不能提交'), findsOneWidget);
      expect(find.text('提交'), findsNothing);
      await tester.tap(find.byTooltip('活动组织 4 星'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '建议');
      expect(find.textContaining('已选 4 星'), findsOneWidget);
      expect(find.text('建议'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('each rating has independent selectable accessible stars', (
    tester,
  ) async {
    final twoRatings = [
      ...rules.take(1),
      SignOutEvaluationRule.fromJson({'id': 4, 'itemName': '活动内容', 'type': 1}),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signOutEvaluationRulesProvider(query)
              .overrideWith((ref) async => prepare(twoRatings)),
        ],
        child: MaterialApp(home: SignOutEvaluationPage(query: query)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('请选择评分'), findsNWidgets(2));
    await tester.tap(find.byTooltip('活动组织 1 星'));
    await tester.tap(find.byTooltip('活动内容 5 星'));
    await tester.pump();
    expect(find.textContaining('已选 1 星'), findsOneWidget);
    expect(find.textContaining('已选 5 星'), findsOneWidget);
    await tester.tap(find.byTooltip('活动组织 3 星'));
    await tester.pump();
    expect(find.textContaining('已选 3 星'), findsOneWidget);
    expect(find.textContaining('已选 5 星'), findsOneWidget);
  });
  testWidgets('loading, retry and empty response are distinct', (tester) async {
    var calls = 0;
    final first = Completer<SignOutEvaluationPreparation>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signOutEvaluationRulesProvider(query).overrideWith((ref) {
            calls++;
            return calls == 1 ? first.future : Future.value(prepare([]));
          }),
        ],
        child: MaterialApp(home: SignOutEvaluationPage(query: query)),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    first.completeError(Exception('network'));
    await tester.pumpAndSettle();
    expect(find.text('评价项目加载失败。'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('暂无评价项目'), findsOneWidget);
    expect(calls, 2);
  });
  testWidgets('duplicate rule ids cannot crash or submit', (tester) async {
    const session = AuthSession(
      openId: 'open',
      littleOpenId: '',
      jwtToken: 'jwt',
    );
    final duplicate = [rules.first, rules.first];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild((_, _) async => session),
          signOutEvaluationRulesProvider(query).overrideWith(
            (ref) async => SignOutEvaluationPreparation(
              activityFields: SignOutActivityFields.fromJson({}),
              rules: duplicate,
              submissionQuery: query,
            ),
          ),
        ],
        child: MaterialApp(
          home: SignOutEvaluationPage(
            query: query,
            originatingSession: session,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('提交评价并签退'));
    await tester.tap(find.text('提交评价并签退'));
    await tester.pump();
    expect(find.text('评价项目重复，请返回活动后重试。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('large text and continuous resize preserve the form', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signOutEvaluationRulesProvider(query)
              .overrideWith((ref) async => prepare(rules)),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: SignOutEvaluationPage(query: query),
        ),
      ),
    );
    for (var width = 1280.0; width >= 320; width -= 40) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
    await tester.ensureVisible(find.text('其他项目'));
    expect(find.text('此评价项目暂不支持，请在小程序中填写。'), findsOneWidget);
  });
}
