import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('SKELETON_PROJECT');

  testWidgets('activity skeleton follows theme during native window resize', (
    tester,
  ) async {
    expect(project, isNotEmpty);
    final root = GlobalKey();
    final theme = ValueNotifier(ThemeMode.dark);
    addTearDown(theme.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<ThemeMode>(
        valueListenable: theme,
        builder: (context, mode, _) => MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          themeAnimationDuration: Duration.zero,
          home: RepaintBoundary(
            key: root,
            child: const Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(child: ActivityPlaceholder()),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // 1-2：Skeletonizer 已删，骨架改自定义灰条；断言灰条底色
    // （高光渐变块用 decoration 不带 color，不会误判）。
    void expectBlockColor(Color color) {
      expect(
        find.byWidgetPredicate((w) => w is Container && w.color == color),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    }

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

    Future<void> capture(String name) async {
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await File('$project/build/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    }

    await resize(width: 390);
    expectBlockColor(const Color(0xFF302D29));
    await capture('activity-skeleton-theme-dark');
    theme.value = ThemeMode.light;
    await tester.pump(const Duration(milliseconds: 200));
    expectBlockColor(const Color(0xFFEEECE8));
    await capture('activity-skeleton-theme-light');
    final result = await resize(continuous: true);
    expect(result['count'], 66);
    expectBlockColor(const Color(0xFFEEECE8));
    theme.value = ThemeMode.dark;
    await tester.pump(const Duration(milliseconds: 200));
    expectBlockColor(const Color(0xFF302D29));
  });
}
