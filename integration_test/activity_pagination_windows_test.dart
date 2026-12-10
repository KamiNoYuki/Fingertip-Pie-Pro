import 'dart:convert';
import 'dart:io';

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/ranked_activity_grid.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('PAGINATION_PROJECT');

  testWidgets('buffered activity list survives native window resizing', (
    tester,
  ) async {
    expect(project, isNotEmpty);
    final activities = [
      for (var i = 0; i < 100; i++)
        Activity(
          id: '$i',
          title: '校园活动 $i',
          location: '校园活动中心',
          startsAt: DateTime(2099, 1, 1),
          endsAt: DateTime(2099, 1, 2),
        ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild((_, _) async => null),
          activityPageProvider.overrideWith(
            (ref, query) async =>
                ActivityPageResult(records: activities, pages: 1, total: 100),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const ActivityPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<RankedActivityGrid>(find.byType(RankedActivityGrid))
          .activities,
      hasLength(15),
    );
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
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    final more = find.byKey(const Key('activityLoadMoreButton'));
    await tester.scrollUntilVisible(
      more,
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<RankedActivityGrid>(find.byType(RankedActivityGrid))
          .activities,
      hasLength(30),
    );
    expect(tester.takeException(), isNull);
  });
}
