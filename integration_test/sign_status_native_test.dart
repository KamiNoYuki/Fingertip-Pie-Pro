import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/data/repositories/sign_history_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_history_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_history_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_sign_status_section.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('STATUS_TEST_PROJECT');
  testWidgets('native status dialogs show original branches while resizing', (
    tester,
  ) async {
    final theme = ValueNotifier(ThemeMode.light);
    addTearDown(theme.dispose);
    Widget app(Widget home, {bool signOut = false}) => ProviderScope(
      overrides: [
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'test',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
        activitySignButtonProvider('1').overrideWith(
          (ref) async => signOut
              ? const ActivitySignButton(
                  id: 20,
                  name: '签退',
                  buttonType: 2,
                  buttonStatus: 2,
                  handleStatus: 0,
                )
              : const ActivitySignButton(name: '签到', buttonStatus: 2),
        ),
        activitySignOutCheckProvider('1').overrideWith(
          (ref) async => const ActivitySignOutCheck(
            judgeSignOut: 2,
            checkOutType: 0,
            missingNames: [],
          ),
        ),
        activitySignRecordsProvider('1').overrideWith(
          (ref) async => [
            ActivitySignRecord.fromJson({
              'buttonName': '批次一',
              'signInStatus': '2',
            }),
            ActivitySignRecord.fromJson({
              'buttonName': '批次二',
              'signInStatus': '3',
            }),
            ActivitySignRecord.fromJson({
              'buttonName': '批次三',
              'signInStatus': 4,
            }),
          ],
        ),
        signHistoryPageProvider(1).overrideWith(
          (ref) async => const SignHistoryPageResult(
            records: [
              SignHistoryRecord(
                activityId: 12,
                name: '活动',
                beginTime: '',
                siteName: '',
                signedNumber: 1,
                signNumber: 2,
                signOutNumber: 0,
              ),
            ],
          ),
        ),
        signBatchesProvider((activityId: 12, type: 2)).overrideWith(
          (ref) async => [
            SignBatch.fromJson({'name': '签退批次', 'signStatus': '0'}),
          ],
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
          home: home,
        ),
      ),
    );
    Future<void> resize() async {
      if (!Platform.isWindows) return;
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
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(
      app(
        const Scaffold(
          body: SingleChildScrollView(
            child: ActivitySignStatusSection(activityId: '1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看本活动签到记录'));
    await tester.pumpAndSettle();
    expect(find.text('未签到'), findsOneWidget);
    expect(find.text('已完成'), findsOneWidget);
    expect(find.text('签到失败'), findsOneWidget);
    await resize();
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(find.text('签到失败'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(const SignHistoryPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('签退 0'));
    await tester.pumpAndSettle();
    expect(find.text('未签退'), findsOneWidget);
    await resize();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      app(
        const Scaffold(
          body: SingleChildScrollView(
            child: ActivitySignStatusSection(activityId: '1'),
          ),
        ),
        signOut: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看签退情况'));
    await tester.pumpAndSettle();
    expect(find.text('查看评价项目（预览）'), findsOneWidget);
    expect(find.text('定位检查'), findsOneWidget);
    expect(find.text('可先检查位置；此步骤不会完成签退。'), findsOneWidget);
    await resize();
    expect(tester.takeException(), isNull);
    if (Platform.isWindows) {
      await tester.tap(find.text('定位检查'));
      await tester.pumpAndSettle();
      expect(find.text('当前设备尚不支持定位签退检查。'), findsOneWidget);
    }
  });
}
