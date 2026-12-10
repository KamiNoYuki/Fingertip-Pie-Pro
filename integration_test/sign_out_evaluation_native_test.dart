import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_out_evaluation_provider.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('EVALUATION_TEST_PROJECT');
  testWidgets('evaluation controls remain usable while resizing', (
    tester,
  ) async {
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
      SignOutEvaluationRule.fromJson({'id': 3, 'itemName': '其他项目', 'type': 9}),
    ];
    final theme = ValueNotifier(ThemeMode.light);
    addTearDown(theme.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signOutEvaluationRulesProvider(query).overrideWith(
            (ref) async => SignOutEvaluationPreparation(
              activityFields: SignOutActivityFields.fromJson({}),
              rules: rules,
            ),
          ),
        ],
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: theme,
          builder: (context, mode, _) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: SignOutEvaluationPage(query: query),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('活动组织 4 星'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '建议');
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    if (Platform.isWindows) {
      expect(project, isNotEmpty);
      final result = await tester.runAsync(
        () => Process.run('powershell.exe', [
          '-NoProfile',
          '-File',
          '$project/tool/test_native_window.ps1',
          '-ProcessId',
          '$pid',
          '-Continuous',
        ]),
      );
      expect(result!.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      expect((jsonDecode(result.stdout as String) as Map)['count'], 66);
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('已选 4 星'), findsOneWidget);
    expect(find.text('建议'), findsOneWidget);
    expect(find.textContaining('暂不能提交'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
