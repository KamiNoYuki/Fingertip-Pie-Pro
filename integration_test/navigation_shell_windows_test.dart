import 'dart:convert';
import 'dart:io';

import 'package:fingertip_pie/app/router/animated_branch_container.dart';
import 'package:fingertip_pie/app/router/app_navigation_shell.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/shared/widgets/app_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('NAVIGATION_PROJECT');

  testWidgets('navigation stays fixed through branch changes and resizing', (
    tester,
  ) async {
    expect(project, isNotEmpty);
    final router = GoRouter(
      initialLocation: '/activity',
      routes: [
        StatefulShellRoute(
          pageBuilder: (_, state, shell) => MaterialPage<void>(
            key: state.pageKey,
            child: AppNavigationShell(
              navigationShell: shell,
              location: state.uri.path,
            ),
          ),
          navigatorContainerBuilder: (_, shell, children) =>
              AnimatedBranchContainer(
                currentIndex: shell.currentIndex,
                children: children,
              ),
          branches: [
            for (final path in ['/activity', '/schedule', '/profile'])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (_, _) => Scaffold(
                      appBar: AppBar(title: Text(path)),
                      body: Center(child: Text('页面 $path')),
                    ),
                    routes: [
                      if (path == '/profile')
                        GoRoute(
                          path: 'settings',
                          builder: (_, _) => const Scaffold(body: Text('设置页面')),
                        ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pump(const Duration(milliseconds: 300));

    Future<Map<String, dynamic>> resize({
      int? width,
      bool continuous = false,
    }) async {
      final result = await tester.runAsync(
        () => Process.run('powershell.exe', [
          '-NoProfile',
          '-File',
          '$project/tool/test_native_window.ps1',
          '-ProcessId',
          '$pid',
          if (continuous) '-Continuous',
          if (width != null) ...['-Width', '$width'],
        ]),
      );
      expect(result, isNotNull);
      expect(result!.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
      return jsonDecode(result.stdout as String) as Map<String, dynamic>;
    }

    await resize(width: 390);
    final nav = find.byType(AppNavigation);
    expect(nav, findsOneWidget);
    final before = tester.getRect(nav);
    await tester.tap(find.text('日程'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getRect(nav), before);
    expect(find.byType(AppNavigation), findsOneWidget);
    final result = await resize(continuous: true);
    expect(result['count'], 66);
    await resize(width: 390);
    router.go('/profile');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AppNavigation), findsOneWidget);
    router.go('/profile/settings');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AppNavigation), findsNothing);
    expect(find.text('设置页面'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
