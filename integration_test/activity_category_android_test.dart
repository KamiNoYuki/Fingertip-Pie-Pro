import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/ranked_activity_grid.dart';

class NativeBinding extends IntegrationTestWidgetsFlutterBinding {
  final exceptions = <String>[];
  @override
  void reportExceptionNoticed(FlutterErrorDetails details) {
    exceptions.add(details.toString());
    super.reportExceptionNoticed(details);
  }
}

class FixtureRepository extends ActivityRepository {
  FixtureRepository(this.page) : super(Dio());
  final ActivityPageResult page;
  int calls = 0;
  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async {
    calls++;
    return ApiResult.success(page);
  }
}

Activity item(String id, int status, DateTime begin, DateTime end) => Activity(
  id: id,
  title: '分类活动$id',
  location: '校园活动中心',
  status: status,
  statusName: status == 5
      ? '进行中'
      : status == 8
      ? '已完结'
      : '待开始',
  startsAt: DateTime.now().add(const Duration(days: 2)),
  endsAt: DateTime.now().add(const Duration(days: 3)),
  enrollBeginAt: begin,
  enrollEndAt: end,
);

void main() {
  final binding = NativeBinding();
  final output = Directory(
    '${Directory.systemTemp.path}/activity-category-native',
  )..createSync(recursive: true);
  final report = <String, dynamic>{
    'passed': false,
    'checks': <String>[],
    'screenshots': <String>[],
    'exceptions': binding.exceptions,
  };
  void save() =>
      File('${output.path}/result.json')
          .writeAsStringSync(jsonEncode(report), flush: true);
  void checked(WidgetTester tester, String name) {
    expect(tester.takeException(), isNull, reason: name);
    (report['checks'] as List<String>).add(name);
    save();
  }

  save();
  tearDownAll(() {
    report['frameworkFailures'] = binding.failureMethodsDetails
        .map((e) => '$e')
        .toList();
    report['passed'] =
        binding.failureMethodsDetails.isEmpty && binding.exceptions.isEmpty;
    save();
  });
  testWidgets('Android classification and page routing', (tester) async {
    final now = DateTime.now();
    final old = now.subtract(const Duration(days: 2));
    final future = now.add(const Duration(days: 2));
    final first = [
      item('1', 5, old, future),
      item('2', 4, future, future.add(const Duration(days: 1))),
      item('3', 8, old, now),
    ];
    final second = [
      item('4', 5, old, future),
      item('5', 4, old, future),
      item('6', 4, old, now.subtract(const Duration(days: 1))),
      item('7', 6, old, now),
    ];
    final repository = FixtureRepository(
      ActivityPageResult(records: second, current: 2, pages: 2, total: 7),
    );
    final root = GlobalKey();
    Future<void> capture(String name) async {
      await tester.pump(const Duration(milliseconds: 400));
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 1);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${output.path}/$name.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
      img.dispose();
      (report['screenshots'] as List<String>).add(name);
      save();
    }

    Future<void> select(String label) async {
      final finder = find.byKey(const Key('activityStatusMenu'));
      await tester.ensureVisible(finder);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(finder);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    List<String> ids() => tester
        .widget<RankedActivityGrid>(find.byType(RankedActivityGrid))
        .activities
        .map((a) => a.id)
        .toList();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityPageProvider.overrideWith(
            (ref, query) async => ActivityPageResult(
              records: first,
              current: 1,
              pages: 2,
              total: 7,
            ),
          ),
          activityRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: RepaintBoundary(key: root, child: const ActivityPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('待开始'), findsOneWidget);
    expect(find.text('默认排序'), findsOneWidget);
    expect(ids(), ['2', '1', '3']);
    expect(
      tester
          .widget<RankedActivityGrid>(find.byType(RankedActivityGrid))
          .smartSort,
      isFalse,
    );
    checked(tester, 'pending status and first page sorting');
    await capture('initial');
    final more = find.byKey(const Key('activityLoadMoreButton'));
    await tester.scrollUntilVisible(
      more,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(repository.calls, 1);
    expect(ids(), ['2', '1', '3', '4', '5', '6', '7']);
    checked(tester, 'pagination loads all records');
    await select('全部');
    expect(ids(), ['2', '1', '3']);
    checked(tester, 'status change reloads the first page');
    await capture('all');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
