import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/ranked_activity_grid.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

class _NativeBinding extends IntegrationTestWidgetsFlutterBinding {
  final exceptions = <String>[];
  @override
  void reportExceptionNoticed(FlutterErrorDetails details) {
    exceptions.add(details.toString());
    super.reportExceptionNoticed(details);
  }
}

class _FixtureRepository extends ActivityRepository {
  _FixtureRepository(this.records) : super(Dio());
  final List<Activity> records;
  int calls = 0;
  final queries = <ActivityQuery>[];
  final pages = <int>[];

  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async {
    calls++;
    queries.add(query);
    pages.add(current);
    if (calls == 1) return const ApiResult.failure(ApiException('分页测试失败'));
    return ApiResult.success(
      ActivityPageResult(records: records, current: 2, pages: 2, total: 120),
    );
  }
}

void main() {
  final binding = _NativeBinding();
  final output = Directory(
    '${Directory.systemTemp.path}/activity-pagination-native',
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

  testWidgets('Android buffered activity pagination', (tester) async {
    final now = DateTime.now();
    Activity item(int id) => Activity(
      id: '$id',
      title: '分页活动$id',
      location: '校园活动中心',
      status: 4,
      statusName: '待开始',
      startsAt: now.add(const Duration(days: 2)),
      endsAt: now.add(const Duration(days: 3)),
      enrollBeginAt: now.add(Duration(minutes: 200 - id)),
      enrollEndAt: now.add(const Duration(days: 1)),
    );
    final first = [for (var id = 1; id <= 100; id++) item(id)];
    final repo = _FixtureRepository([
      item(100),
      for (var id = 101; id <= 120; id++) item(id),
    ]);
    final root = GlobalKey();
    final theme = ValueNotifier(ThemeMode.light);
    final firstQueries = <ActivityQuery>[];
    addTearDown(theme.dispose);
    Future<void> capture(String name) async {
      await tester.pump(const Duration(milliseconds: 200));
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${output.path}/$name.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
      (report['screenshots'] as List<String>).add(name);
      save();
    }

    List<String> ids() => tester
        .widget<RankedActivityGrid>(find.byType(RankedActivityGrid))
        .activities
        .map((a) => a.id)
        .toList();
    Future<void> more() async {
      final button = find.byKey(const Key('activityLoadMoreButton'));
      await tester.scrollUntilVisible(
        button,
        1200,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 80,
      );
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWithBuild((_, _) async => null),
        activityPageProvider.overrideWith((ref, query) async {
          firstQueries.add(query);
          return ActivityPageResult(
            records: first,
            current: 1,
            pages: 2,
            total: 120,
          );
        }),
        activityRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: theme,
          builder: (context, mode, _) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            home: RepaintBoundary(key: root, child: const ActivityPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (
      var i = 0;
      i < 30 && find.byType(RankedActivityGrid).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(RankedActivityGrid), findsOneWidget);
    expect(firstQueries, isNotEmpty);
    expect(firstQueries.every((q) => q.size == 100), isTrue);
    expect(ids(), hasLength(15));
    expect(ids().first, '100');
    expect(repo.calls, 0);
    checked(tester, 'first 15 sorted; no later request');
    await capture('initial_light');
    for (final count in [30, 45, 60, 75, 90, 100]) {
      await more();
      expect(ids(), hasLength(count));
      expect(repo.calls, 0);
      checked(tester, 'buffer count $count, no later request');
    }
    await more();
    expect(repo.calls, 1);
    expect(ids(), hasLength(100));
    expect(repo.pages, [2]);
    checked(tester, 'failed next page keeps data');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await more();
    expect(repo.calls, 2);
    expect(repo.pages, [2, 2]);
    expect(repo.queries.every((q) => q.size == 100 && q.orderBy == 1), isTrue);
    expect(ids(), hasLength(115));
    expect(ids().take(100).first, '100');
    expect(ids().toSet(), hasLength(115));
    checked(tester, 'retry appends 15, preserves order and deduplicates');
    await more();
    expect(ids(), hasLength(120));
    expect(repo.calls, 2);
    expect(find.byKey(const Key('activityLoadMoreButton')), findsNothing);
    checked(tester, 'final 5, no further request');
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    checked(tester, 'dark theme');
    await capture('final_dark');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
