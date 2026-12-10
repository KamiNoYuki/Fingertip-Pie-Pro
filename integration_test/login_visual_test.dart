import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

class _SignedOutAuth extends Auth {
  @override
  Future<AuthSession?> build() async => null;

  @override
  Future<bool> login({
    required String openId,
    String littleOpenId = '',
    String password = '',
  }) async => false;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('native login artwork resize and input', (tester) async {
    final root = GlobalKey();
    final project = const String.fromEnvironment('LOGIN_PROJECT_DIR');
    final output = Directory(
      Platform.isWindows
          ? '$project/build/login-redesign/native-windows'
          : '${Directory.systemTemp.path}/native-login',
    )..createSync(recursive: true);
    final report = <String, Object?>{
      'platform': Platform.operatingSystem,
      'scope': 'Native UI with signed-out provider fixture; no HTTP or credential writes.',
      'screenshots': <String>[],
      'checks': <String>[],
      'softKeyboardObserved': false,
    };
    binding.reportData = report;
    void check(String name) {
      expect(tester.takeException(), isNull, reason: name);
      (report['checks'] as List<String>).add(name);
    }

    Future<void> capture(String name) async {
      await tester.pump(const Duration(milliseconds: 400));
      if (Platform.isWindows) {
        final viewport =
            tester.view.physicalSize / tester.view.devicePixelRatio;
        final card = tester.getRect(find.byKey(const Key('desktopLoginCard')));
        final footer = tester.getRect(
          find.byKey(const Key('desktopLoginFooter')),
        );
        expect(find.byType(SingleChildScrollView), findsNothing);
        expect(card.top, greaterThanOrEqualTo(46));
        expect(card.bottom, lessThanOrEqualTo(viewport.height + 0.01));
        expect(footer.left, inInclusiveRange(0, 60));
        expect(footer.right, lessThanOrEqualTo(viewport.width));
        expect(footer.top, greaterThanOrEqualTo(46));
        expect(viewport.height - footer.bottom, inInclusiveRange(0, 24));
        if (viewport.width < 1100) {
          expect(card.bottom, lessThanOrEqualTo(footer.top + 0.01));
        }
      }
      final image =
          await (root.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('${output.path}/$name.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
      (report['screenshots'] as List<String>).add(name);
      check(name);
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_SignedOutAuth.new),
          savedLoginIdentityProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: RepaintBoundary(key: root, child: const LoginPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (
      var attempt = 0;
      attempt < 30 && tester.view.physicalSize.isEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    if (Platform.isWindows) {
      Future<void> resize(List<String> options) async {
        final result = await Process.run('powershell.exe', [
          '-NoProfile',
          '-WindowStyle',
          'Hidden',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          '$project/tool/test_native_window.ps1',
          '-ProcessId',
          '$pid',
          ...options,
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        await tester.pump(const Duration(milliseconds: 200));
        report['lastResize'] = jsonDecode('${result.stdout}');
      }

      await resize(['-Width', '1460', '-Height', '904']);
      await capture('desktop-reference');
      await resize(['-Width', '1920', '-Height', '1031']);
      await capture('desktop-background-continuity');
      await resize(['-Width', '1460', '-Height', '904']);
      await resize(['-Inspect']);
      expect((report['lastResize'] as Map)['frameHeight'], 0);
      expect((report['lastResize'] as Map)['cornerHit'], 13);
      check('custom frame keeps native resize corner');
      await tester.tap(find.byTooltip('最大化'));
      await tester.pump(const Duration(milliseconds: 400));
      await resize(['-Inspect']);
      expect((report['lastResize'] as Map)['maximized'], true);
      await capture('maximized');
      await tester.tap(find.byTooltip('还原窗口'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byTooltip('最小化'));
      await resize(['-Inspect']);
      expect((report['lastResize'] as Map)['minimized'], true);
      await resize(['-Restore', '-Width', '1460', '-Height', '904']);
      check('native maximize restore and minimize buttons');

      for (final width in [320, 600, 840, 1100, 1280, 1600]) {
        await resize(['-Width', '$width']);
        expect(
          tester.view.physicalSize.width / tester.view.devicePixelRatio,
          closeTo(width, 2),
        );
        await capture('width-$width');
      }
      await resize(['-Continuous', '-VaryHeight']);
      expect((report['lastResize'] as Map)['count'], 66);
      check('66 native window width and height resize steps');
      for (final size in [
        const Size(320, 360),
        const Size(600, 480),
        const Size(1280, 540),
        const Size(1920, 720),
      ]) {
        await resize([
          '-Width',
          '${size.width.toInt()}',
          '-Height',
          '${size.height.toInt()}',
        ]);
        await capture('bounded-${size.width.toInt()}x${size.height.toInt()}');
      }
      await resize(['-Restore', '-Width', '1460', '-Height', '904']);
    } else {
      await capture('portrait');
    }

    final open = find.byKey(const Key('openIdField'));
    final little = find.byKey(const Key('passwordField'));
    for (final entry in [(open, 'preview-open'), (little, 'preview-little')]) {
      final before = Platform.isWindows
          ? tester.getRect(find.byKey(const Key('desktopLoginCard')))
          : null;
      await tester.ensureVisible(entry.$1);
      if (Platform.isWindows) {
        final point = tester.getCenter(entry.$1);
        binding.shouldPropagateDevicePointerEvents = true;
        try {
          final click = await Process.run('powershell.exe', [
            '-NoProfile',
            '-WindowStyle',
            'Hidden',
            '-ExecutionPolicy',
            'Bypass',
            '-File',
            '$project/tool/test_native_window.ps1',
            '-ProcessId',
            '$pid',
            '-ClickX',
            '${point.dx.round()}',
            '-ClickY',
            '${point.dy.round()}',
            '-TypeText',
            entry.$2,
          ]);
          expect(click.exitCode, 0, reason: '${click.stderr}');
          expect((jsonDecode('${click.stdout}') as Map)['clicked'], true);
        } finally {
          binding.shouldPropagateDevicePointerEvents = false;
        }
      } else {
        await tester.tap(entry.$1);
      }
      await tester.pump(const Duration(milliseconds: 200));
      if (before != null) {
        expect(
          tester.getRect(find.byKey(const Key('desktopLoginCard'))),
          before,
        );
      }
      final editable = find.descendant(
        of: entry.$1,
        matching: find.byType(EditableText),
      );
      final editableState = tester.state<EditableTextState>(editable);
      if (!Platform.isWindows) {
        editableState.requestKeyboard();
        editableState.updateEditingValue(TextEditingValue(text: entry.$2));
      }
      await tester.pump(const Duration(seconds: 1));
      if (Platform.isAndroid) {
        for (
          var attempt = 0;
          attempt < 30 && tester.view.viewInsets.bottom == 0;
          attempt++
        ) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }
      // Scaffold removes the consumed inset from its body's MediaQuery.
      expect(
        tester.widget<EditableText>(editable).focusNode.hasFocus,
        isTrue,
        reason:
            '${entry.$2}, lifecycle=${binding.lifecycleState}, primary=${FocusManager.instance.primaryFocus?.debugLabel}',
      );
      expect(tester.widget<EditableText>(editable).controller.text, entry.$2);
      final keyboard =
          tester.view.viewInsets.bottom / tester.view.devicePixelRatio;
      if (keyboard > 0) report['softKeyboardObserved'] = true;
      expect(
        tester.getBottomRight(entry.$1).dy,
        lessThanOrEqualTo(
          tester.view.physicalSize.height / tester.view.devicePixelRatio -
              keyboard,
        ),
      );
      check(
        keyboard > 0
            ? 'input ${entry.$2} above native keyboard'
            : 'input ${entry.$2} within viewport; no system keyboard exposed by driver',
      );
    }
    await capture('input-keyboard');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('loginButton')));
    await capture('filled-form');
    if (Platform.isWindows) {
      binding.shouldPropagateDevicePointerEvents = true;
      try {
        final result = await Process.run('powershell.exe', [
          '-NoProfile',
          '-WindowStyle',
          'Hidden',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          '$project/tool/test_native_window.ps1',
          '-ProcessId',
          '$pid',
          '-DragTitle',
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final drag = jsonDecode('${result.stdout}') as Map;
        expect(drag['deltaX'], greaterThan(0));
        expect(drag['deltaY'], greaterThan(0));
        check('native title bar drag moves the window');
      } finally {
        binding.shouldPropagateDevicePointerEvents = false;
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 400));
      final result = await Process.run('powershell.exe', [
        '-NoProfile',
        '-WindowStyle',
        'Hidden',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        '$project/tool/test_native_window.ps1',
        '-ProcessId',
        '$pid',
        '-Inspect',
      ]);
      expect(result.exitCode, 0);
      expect(
        (jsonDecode('${result.stdout}') as Map)['frameHeight'],
        greaterThan(0),
      );
      check('leaving login restores the standard Windows frame');
    }
    report['passed'] = true;
    report['manualKeyboardRequired'] =
        Platform.isAndroid && report['softKeyboardObserved'] != true;
    await File('${output.path}/result.json')
        .writeAsString(const JsonEncoder.withIndent('  ').convert(report));
  });
}
