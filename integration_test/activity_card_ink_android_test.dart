import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/image/app_network_image.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'activity_card_ink_test.dart' as ink_tests;

class _InkAndroidBinding extends IntegrationTestWidgetsFlutterBinding {
  final exceptions = <String>[];

  @override
  void reportExceptionNoticed(FlutterErrorDetails exception) {
    exceptions.add(exception.toString());
    super.reportExceptionNoticed(exception);
  }
}

void main() {
  const runId = String.fromEnvironment('INK_NATIVE_RUN_ID');
  if (!Platform.isAndroid || !RegExp(r'^ink-\d+$').hasMatch(runId)) {
    throw StateError('Android and INK_NATIVE_RUN_ID are required');
  }
  final binding = _InkAndroidBinding();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final output = Directory('${Directory.systemTemp.path}/activity-ink-native')
    ..createSync(recursive: true);
  final report = <String, dynamic>{
    'runId': runId,
    'stage': 'bootstrap',
    'passed': false,
    'checks': <String>[],
    'screenshots': <String>[],
    'exceptions': binding.exceptions,
  };
  void save() =>
      File('${output.path}/result.json')
          .writeAsStringSync(jsonEncode(report), flush: true);
  void check(WidgetTester tester, String name) {
    expect(tester.takeException(), isNull, reason: name);
    (report['checks'] as List<String>).add(name);
    save();
  }

  save();
  tearDownAll(() {
    report['frameworkFailures'] = binding.failureMethodsDetails
        .map((failure) => '$failure')
        .toList();
    report['passed'] = binding.failureMethodsDetails.isEmpty;
    report['stage'] = 'complete';
    save();
    binding.reportData = report;
  });
  ink_tests.main();

  testWidgets('Android default splash renders across the activity card', (
    tester,
  ) async {
    report['stage'] = 'android-default-splash';
    save();
    final root = GlobalKey();
    final now = DateTime(2026, 10, 25);
    final activity = Activity(
      id: 'android-ink-fixture',
      title: 'Android 活动卡片整卡水波纹验收',
      location: '校园活动中心',
      status: 4,
      statusName: '待开始',
      startsAt: now.add(const Duration(days: 2)),
      organizer: '学生社团管理中心',
      labels: const ['校园文化', '志愿服务', '体育运动'],
    );

    Future<List<int>> capture(String name, List<Offset> points) async {
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      try {
        final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        final path = '${output.path}/$name.png';
        await File(path).writeAsBytes(png.buffer.asUint8List());
        (report['screenshots'] as List<String>).add(path);
        final rgba = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        save();
        return [
          for (final point in points)
            rgba.getUint32(
              (point.dy.floor() * image.width + point.dx.floor()) * 4,
              Endian.big,
            ),
        ];
      } finally {
        image.dispose();
      }
    }

    for (final dark in [false, true]) {
      final mode = dark ? 'dark-large' : 'light';
      var taps = 0;
      await tester.pumpWidget(
        RepaintBoundary(
          key: root,
          child: MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(dark ? 2 : 1)),
              child: child!,
            ),
            home: Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ActivityCard(
                    activity: activity,
                    now: () => now,
                    onTap: () => taps++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final card = tester.getRect(find.byType(Card));
      final cover = tester.getRect(find.byType(AppNetworkImage));
      final points = [
        Offset(cover.right - 30, cover.center.dy),
        Offset(card.right - 30, cover.bottom + 6),
        card.topLeft + const Offset(1, 1),
        card.bottomRight - const Offset(1, 1),
      ];
      final before = await capture('$mode-before', points);
      final gesture = await tester.startGesture(points.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final pressed = await capture('$mode-pressed', points);
      expect(pressed[0], isNot(before[0]), reason: '$mode cover');
      expect(pressed[1], isNot(before[1]), reason: '$mode body');
      expect(pressed.sublist(2), before.sublist(2), reason: '$mode clipping');
      check(tester, '$mode: default splash covers image and body, clipped');
      expect(taps, 0);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(await capture('$mode-restored', points), before);
      check(tester, '$mode: one activation and restored pixels');
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
