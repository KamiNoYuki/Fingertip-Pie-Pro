import 'package:fingertip_pie/app/router/animated_branch_container.dart';
import 'package:fingertip_pie/app/theme/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('branch transition retains state and handles rapid changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final branch = ValueNotifier(0);
    addTearDown(branch.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: branch,
            builder: (context, index, _) => AnimatedBranchContainer(
              currentIndex: index,
              children: const [
                TextField(key: Key('first')),
                TextField(key: Key('second')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('first')), '保留输入');
    final firstState = tester.state(find.byKey(const Key('first')));
    branch.value = 1;
    await tester.pump();
    final first = find.byKey(const Key('first'));
    final second = find.byKey(const Key('second'));
    expect(tester.getTopLeft(first).dx, 0);
    expect(tester.getTopLeft(second).dx, tester.view.physicalSize.width);
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(first).dx, lessThan(0));
    expect(tester.getTopLeft(second).dx, greaterThan(0));
    branch.value = 0;
    await tester.pump();
    expect(tester.state(find.byKey(const Key('first'))), same(firstState));
    expect(find.text('保留输入'), findsOneWidget);
    await tester.pump(AppMotion.pageTransition);
    expect(tester.getTopLeft(first).dx, 0);
    branch.value = 1;
    await tester.pump();
    await tester.pump(AppMotion.pageTransition);
    branch.value = 0;
    await tester.pump();
    expect(tester.getTopLeft(first).dx, -tester.view.physicalSize.width);
    expect(tester.getTopLeft(second).dx, 0);
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(first).dx, lessThan(0));
    expect(tester.getTopLeft(second).dx, greaterThan(0));
    await tester.pump(AppMotion.pageTransition);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion switches branches immediately', (tester) async {
    final branch = ValueNotifier(0);
    addTearDown(branch.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ValueListenableBuilder<int>(
            valueListenable: branch,
            builder: (context, index, _) => AnimatedBranchContainer(
              currentIndex: index,
              children: const [Text('首页'), Text('活动')],
            ),
          ),
        ),
      ),
    );
    branch.value = 1;
    await tester.pump();
    expect(tester.getTopLeft(find.text('活动')).dx, 0);
    expect(find.text('活动'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skipping and interrupting branches does not show hidden pages', (
    tester,
  ) async {
    final branch = ValueNotifier(0);
    addTearDown(branch.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: branch,
            builder: (_, index, _) => AnimatedBranchContainer(
              currentIndex: index,
              children: const [
                Center(child: Text('第一页')),
                Center(child: Text('中间页')),
                Center(child: Text('第三页')),
              ],
            ),
          ),
        ),
      ),
    );
    branch.value = 2;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('中间页'), findsNothing);
    expect(find.text('第一页'), findsOneWidget);
    expect(find.text('第三页'), findsOneWidget);
    branch.value = 1;
    await tester.pump();
    await tester.pump(AppMotion.pageTransition);
    expect(find.text('中间页'), findsOneWidget);
    expect(find.text('第一页'), findsNothing);
    expect(find.text('第三页'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
