// 批 1 基础组件单测：Toast / EscapePop / StateArtwork / AppPullRefresh，
// 以及 AppEmptyState / AppErrorState 的插画接线。
import 'dart:async';

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/shared/widgets/escape_pop.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child, {ThemeData? theme}) => MaterialApp(
    theme: theme ?? AppTheme.light,
    home: Scaffold(body: child),
  );

  setUp(() {
    debugResetAppToast();
  });

  tearDown(() {
    debugResetAppToast();
  });

  group('AppToast', () {
    testWidgets('shows message above the bottom nav and auto-dismisses', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppToast(context, '已加入预报名'),
              child: const Text('触发'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('触发'));
      await tester.pump();

      expect(find.text('已加入预报名'), findsOneWidget);
      // 原型 `.toast{bottom:92px}`：Toast 位于底部导航之上。
      final positioned = tester.widget<Positioned>(
        find.ancestor(
          of: find.byType(AppToast),
          matching: find.byType(Positioned),
        ),
      );
      expect(positioned.bottom, 92);

      await tester.pump(const Duration(milliseconds: 2400));
      await tester.pump();
      expect(find.text('已加入预报名'), findsNothing);
    });

    testWidgets('a new toast replaces the old one and resets the timer', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => showAppToast(context, '第一条'),
                  child: const Text('一'),
                ),
                TextButton(
                  onPressed: () => showAppToast(context, '第二条'),
                  child: const Text('二'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('一'));
      await tester.pump();
      expect(find.text('第一条'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 2000));
      await tester.tap(find.text('二'));
      await tester.pump();
      expect(find.text('第一条'), findsNothing);
      expect(find.text('第二条'), findsOneWidget);

      // 距第二条显示不足 2400ms，不应消失；满 2400ms 后消失。
      await tester.pump(const Duration(milliseconds: 2000));
      expect(find.text('第二条'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.text('第二条'), findsNothing);
    });

    testWidgets('hideAppToast dismisses immediately', (tester) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppToast(context, '提示'),
              child: const Text('触发'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('触发'));
      await tester.pump();
      expect(find.text('提示'), findsOneWidget);
      hideAppToast();
      await tester.pump();
      expect(find.text('提示'), findsNothing);
    });
  });

  group('EscapePop', () {
    testWidgets('Esc pops the wrapped route', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EscapePop(
                    child: Scaffold(body: Text('第二页')),
                  ),
                ),
              ),
              child: const Text('去第二页'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('去第二页'));
      await tester.pumpAndSettle();
      expect(find.text('第二页'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('第二页'), findsNothing);
    });

    testWidgets('Esc closes the top dialog first, then the page', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EscapePop(
                    child: Scaffold(
                      body: Builder(
                        builder: (inner) => TextButton(
                          onPressed: () => showDialog<void>(
                            context: inner,
                            builder: (_) => const EscapePop(
                              child: AlertDialog(content: Text('弹窗')),
                            ),
                          ),
                          child: const Text('开弹窗'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('去第二页'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('去第二页'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('开弹窗'));
      await tester.pumpAndSettle();
      expect(find.text('弹窗'), findsOneWidget);

      // 第一次 Esc 关弹窗（顶层先响应）。
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('弹窗'), findsNothing);
      expect(find.text('第二页'), findsNothing);

      // 第二次 Esc 关第二页，回到首页。
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('去第二页'), findsOneWidget);
    });
  });

  group('StateArtwork', () {
    testWidgets('renders 64x44 for both empty and error variants', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const Column(
            children: [
              StateArtwork(isError: false),
              StateArtwork(isError: true),
            ],
          ),
        ),
      );
      expect(find.byType(StateArtwork), findsNWidgets(2));
      for (final box in tester.widgetList<SizedBox>(
        find.descendant(
          of: find.byType(StateArtwork),
          matching: find.byType(SizedBox),
        ),
      )) {
        expect(box.width, 64);
        expect(box.height, 44);
      }
    });
  });

  group('AppEmptyState / AppErrorState artwork wiring', () {
    testWidgets('AppEmptyState without icon shows the empty artwork', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const AppEmptyState(title: '暂无活动', description: '换个条件再试试')),
      );
      expect(find.byType(StateArtwork), findsOneWidget);
      expect(find.text('暂无活动'), findsOneWidget);
    });

    testWidgets('AppEmptyState with icon keeps the icon, no artwork', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const AppEmptyState(
            icon: Icons.event_busy_outlined,
            title: '暂无活动',
          ),
        ),
      );
      expect(find.byType(StateArtwork), findsNothing);
      expect(find.byIcon(Icons.event_busy_outlined), findsOneWidget);
    });

    testWidgets('AppErrorState shows the error artwork', (tester) async {
      await tester.pumpWidget(
        host(const AppErrorState(message: '网络连接失败')),
      );
      final artwork = tester.widget<StateArtwork>(find.byType(StateArtwork));
      expect(artwork.isError, isTrue);
      expect(find.text('加载失败'), findsOneWidget);
    });
  });

  group('AppPullRefresh', () {
    Widget pullList({VoidCallback? onRefreshed}) {
      return AppPullRefresh(
        onRefresh: () async {
          onRefreshed?.call();
        },
        child: ListView.builder(
          itemCount: 30,
          itemBuilder: (context, index) => ListTile(title: Text('第 $index 条')),
        ),
      );
    }

    testWidgets('releasing before the threshold springs closed', (
      tester,
    ) async {
      var refreshed = false;
      await tester.pumpWidget(
        host(
          AppPullRefresh(
            onRefresh: () async {
              refreshed = true;
            },
            child: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  ListTile(title: Text('第 $index 条')),
            ),
          ),
        ),
      );
      // 手动控制手势：先按下拖动 40px（不松开），观察提示；再松开。
      final list = find.byType(ListView);
      final restingTop = tester.getTopLeft(list).dy;
      final gesture = await tester.startGesture(tester.getCenter(list));
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump();
      final stretchedTop = tester.getTopLeft(list).dy;
      expect(find.text('下拉刷新'), findsOneWidget);
      expect(refreshed, isFalse);
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        tester.getTopLeft(list).dy,
        allOf(greaterThan(restingTop), lessThan(stretchedTop)),
      );
      await tester.pumpAndSettle();
      expect(find.text('下拉刷新'), findsNothing);
      expect(refreshed, isFalse);
    });

    testWidgets('releasing above the threshold springs to refreshing', (
      tester,
    ) async {
      final completer = Completer<void>();
      await tester.pumpWidget(
        host(
          AppPullRefresh(
            onRefresh: () => completer.future,
            child: ListView.builder(
              itemCount: 30,
              itemBuilder: (context, index) =>
                  ListTile(title: Text('第 $index 条')),
            ),
          ),
        ),
      );
      final list = find.byType(ListView);
      final restingTop = tester.getTopLeft(list).dy;
      final gesture = await tester.startGesture(tester.getCenter(list));
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump();
      expect(find.text('下拉刷新'), findsOneWidget);
      await gesture.moveBy(const Offset(0, 60));
      await tester.pump();
      expect(find.text('松开刷新'), findsOneWidget);
      final stretchedTop = tester.getTopLeft(list).dy;
      await gesture.up();
      await tester.pump();
      expect(find.text('正在刷新'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        tester.getTopLeft(list).dy,
        allOf(greaterThan(restingTop + 48), lessThan(stretchedTop)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getTopLeft(list).dy, restingTop + 48);
      completer.complete();
      await tester.pump();
      expect(find.text('正在刷新'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('正在刷新'), findsNothing);
    });

    for (final (kind, platform) in [
      (PointerDeviceKind.touch, TargetPlatform.android),
      (PointerDeviceKind.touch, TargetPlatform.iOS),
      (PointerDeviceKind.mouse, TargetPlatform.windows),
    ]) {
      testWidgets('elastic drag and release with $kind on $platform', (
        tester,
      ) async {
        var refreshes = 0;
        await tester.pumpWidget(
          host(
            pullList(onRefreshed: () => refreshes++),
            theme: AppTheme.light.copyWith(platform: platform),
          ),
        );
        final list = find.byType(ListView);
        final position = tester
            .state<ScrollableState>(
              find.descendant(of: list, matching: find.byType(Scrollable)),
            )
            .position;
        final restingTop = tester.getTopLeft(list).dy;
        double hintHeight() => tester.getTopLeft(list).dy - restingTop;

        final gesture = await tester.startGesture(
          tester.getCenter(list),
          kind: kind,
        );
        await gesture.moveBy(
          const Offset(0, 60),
          timeStamp: const Duration(milliseconds: 40),
        );
        await tester.pump();
        final firstStretch = hintHeight();
        expect(firstStretch, allOf(greaterThan(0), lessThan(60)));
        expect(find.text('下拉刷新'), findsOneWidget);

        await gesture.moveBy(
          const Offset(0, 60),
          timeStamp: const Duration(milliseconds: 80),
        );
        await tester.pump();
        final secondStretch = hintHeight();
        expect(secondStretch, allOf(greaterThan(60), lessThan(96)));
        expect(secondStretch - firstStretch, lessThan(firstStretch));
        expect(find.text('松开刷新'), findsOneWidget);

        await gesture.moveBy(
          const Offset(0, 120),
          timeStamp: const Duration(milliseconds: 120),
        );
        await tester.pump();
        final longStretch = hintHeight();
        expect(longStretch, allOf(greaterThan(secondStretch), lessThan(96)));

        await gesture.moveBy(
          const Offset(0, -8),
          timeStamp: const Duration(milliseconds: 130),
        );
        await tester.pump();
        expect(hintHeight(), closeTo(longStretch - 8, 0.01));
        expect(position.pixels, 0);

        await gesture.moveBy(
          const Offset(0, -50),
          timeStamp: const Duration(milliseconds: 140),
        );
        await tester.pump();
        final retracted = hintHeight();
        expect(retracted, closeTo(longStretch - 58, 0.01));
        expect(position.pixels, 0);
        expect(find.text('下拉刷新'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 100));
        expect(hintHeight(), retracted);

        await gesture.up(timeStamp: const Duration(milliseconds: 145));
        await tester.pump();
        expect(hintHeight(), retracted);
        await tester.pump(const Duration(milliseconds: 60));
        expect(hintHeight(), allOf(greaterThan(0), lessThan(retracted)));
        expect(find.text('下拉刷新'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(hintHeight(), 0);
        expect(position.pixels, 0);
        expect(refreshes, 0);

        final secondPull = await tester.startGesture(
          tester.getCenter(list),
          kind: kind,
        );
        await secondPull.moveBy(const Offset(0, 120));
        await tester.pump();
        expect(hintHeight(), closeTo(secondStretch, 0.01));
        await secondPull.moveBy(const Offset(0, -120));
        await tester.pump();
        expect(hintHeight(), 0);
        await secondPull.up();
        await tester.pumpAndSettle();
        expect(refreshes, 0);

        await tester.drag(list, const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(position.pixels, greaterThan(0));
      });
    }

    testWidgets('reduced motion keeps dragging and skips the spring', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: pullList(),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ListView)),
      );
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump();
      expect(find.text('下拉刷新'), findsOneWidget);
      await gesture.up();
      await tester.pump();
      expect(find.text('下拉刷新'), findsNothing);
    });

    testWidgets('drag when scrolled down does not pull', (tester) async {
      await tester.pumpWidget(host(pullList()));
      // 先把列表往上滑（内容下移 → 滚动位置 > 0）。
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      // 再往下拉：已不在顶部，不应出现提示。
      await tester.drag(find.byType(ListView), const Offset(0, 80));
      await tester.pump();
      expect(find.text('下拉刷新'), findsNothing);
      expect(find.text('松开刷新'), findsNothing);
    });

    testWidgets('horizontal drag does not pull', (tester) async {
      await tester.pumpWidget(host(pullList()));
      await tester.drag(find.byType(ListView), const Offset(80, 10));
      await tester.pump();
      expect(find.text('下拉刷新'), findsNothing);
    });
  });
}
