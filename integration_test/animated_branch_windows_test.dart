import 'dart:convert';
import 'dart:io';

import 'package:fingertip_pie/app/router/animated_branch_container.dart';
import 'package:fingertip_pie/app/theme/app_motion.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('BRANCH_PROJECT');

  testWidgets('branch transition retains state during native window resizing', (
    tester,
  ) async {
    expect(project, isNotEmpty);
    final branch = ValueNotifier(0);
    addTearDown(branch.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: branch,
            builder: (_, index, _) => AnimatedBranchContainer(
              currentIndex: index,
              children: const [
                Center(child: TextField(key: Key('retainedInput'))),
                Center(child: Text('活动页面')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('retainedInput')), '保留状态');
    branch.value = 1;
    await tester.pump(AppMotion.pageTransition);
    expect(find.text('活动页面'), findsOneWidget);
    branch.value = 0;
    await tester.pump();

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
    expect(result, isNotNull);
    expect(result!.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    expect((jsonDecode(result.stdout as String) as Map)['count'], 66);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('保留状态'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
