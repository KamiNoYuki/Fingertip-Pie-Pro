import 'dart:async';

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    Stream<LicenseEntry> Function() loader,
  ) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: OpenSourceLicensesPage(loader: loader),
    ),
  );

  testWidgets('license page exposes loading and loaded details', (
    tester,
  ) async {
    final controller = StreamController<LicenseEntry>();
    await mount(tester, () => controller.stream);
    await tester.pump();
    expect(find.byType(AppLoading), findsOneWidget);

    controller.add(
      const LicenseEntryWithLineBreaks(
        ['sample_package'],
        'Sample license text.',
      ),
    );
    await tester.pump();
    await controller.close();
    await tester.pumpAndSettle();
    expect(find.text('sample_package'), findsOneWidget);
    expect(find.byType(AppLoading), findsNothing);

    await tester.tap(find.text('sample_package'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sample license text.'), findsOneWidget);
  });

  testWidgets('license page exposes an empty state', (tester) async {
    await mount(tester, () => const Stream<LicenseEntry>.empty());
    await tester.pumpAndSettle();
    expect(find.byType(AppEmptyState), findsOneWidget);
    expect(find.text('暂无开源许可信息'), findsOneWidget);
  });

  testWidgets('license page exposes an error and retry action', (tester) async {
    var attempts = 0;
    await mount(tester, () {
      attempts++;
      if (attempts == 1) {
        return Stream<LicenseEntry>.error(StateError('failed'));
      }
      return const Stream<LicenseEntry>.empty();
    });
    await tester.pumpAndSettle();
    expect(find.byType(AppErrorState), findsOneWidget);
    expect(find.text('许可信息加载失败'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(AppEmptyState), findsOneWidget);
  });

  // 流式分批 + 懒加载（用户 2026-11-20 真机反馈：1649 项一次性加载
  // 卡死）：120 条进流后计数实时长到 120，末尾行不在可视区内不建、
  // 列表底有「正在加载许可…」，流关闭后加载行消失。
  testWidgets('license entries stream in batches and rows build lazily', (
    tester,
  ) async {
    final controller = StreamController<LicenseEntry>();
    await mount(tester, () => controller.stream);
    await tester.pump();
    expect(find.byType(AppLoading), findsOneWidget);

    for (var i = 0; i < 120; i++) {
      controller.add(
        LicenseEntryWithLineBreaks(
          ['pkg_${i.toString().padLeft(3, '0')}'],
          'License text $i.',
        ),
      );
    }
    // 120 个流事件分多轮投递，单 pump 不一定收齐，用 pumpAndSettle 等收完。
    await tester.pumpAndSettle();
    expect(find.text('120 项'), findsOneWidget);
    expect(find.text('pkg_000'), findsOneWidget);
    expect(find.text('pkg_119'), findsNothing);
    // 加载行在列表最末尾：滚到底才可见，关流后消失。
    await tester.scrollUntilVisible(find.text('正在加载许可…'), 500);
    expect(find.text('正在加载许可…'), findsOneWidget);

    await controller.close();
    await tester.pumpAndSettle();
    expect(find.text('正在加载许可…'), findsNothing);
    // 关流后回到顶部再断言计数：滚到底时页头（计数行）已滑出 builder
    // 的可视范围，不在树上；往回滚用负 delta。
    await tester.scrollUntilVisible(find.text('许可列表'), -500);
    expect(find.text('120 项'), findsOneWidget);
  });
}
