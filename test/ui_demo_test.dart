import 'package:fingertip_pie/ui_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('demo switches theme and opens the dialog', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const UiDemoApp());
    expect(find.text('校园工具组件展示'), findsOneWidget);
    await tester.tap(find.byTooltip('切换深色主题'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('切换浅色主题'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('打开对话框'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('打开对话框'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('确认操作'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('确认操作'), findsNothing);
  });

  testWidgets('demo remains usable across changing widths and larger text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final width in [320.0, 400.0, 600.0, 900.0, 1200.0, 800.0, 320.0]) {
      tester.view.physicalSize = Size(width, 1000);
      await tester.pumpWidget(const UiDemoApp());
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('加载、空与错误'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 10000));
      await tester.pump();
    }
  });
}
