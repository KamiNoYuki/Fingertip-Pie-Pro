import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_placeholder.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card_grid.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/ranked_activity_grid.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/shared/widgets/app_navigation.dart';
import 'package:fingertip_pie/shared/widgets/foundation/side_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 读广场当前展示的活动 id：桌面读网格数据，移动端读卡片。
/// 移动端列表是 ListView(children:) 懒加载，只建可见卡片，所以先回
/// 到顶部、临时拉高视口让全部卡片进树，读完恢复视口。
Future<List<String>> _cardIds(WidgetTester tester) async {
  final grids = find.byType(RankedActivityGrid);
  if (grids.evaluate().isNotEmpty) {
    return tester
        .widget<RankedActivityGrid>(grids)
        .activities
        .map((item) => item.id)
        .toList();
  }
  final list = find.byKey(const Key('activityList'));
  if (list.evaluate().isNotEmpty) {
    tester
        .state<ScrollableState>(
          find.descendant(of: list, matching: find.byType(Scrollable)),
        )
        .position
        .jumpTo(0);
    await tester.pump();
  }
  final size = tester.view.physicalSize;
  tester.view.physicalSize = Size(size.width, 12000);
  await tester.pump();
  final ids = tester
      .widgetList<ActivityCard>(find.byType(ActivityCard))
      .map((card) => card.activity.id)
      .toList();
  tester.view.physicalSize = size;
  await tester.pump();
  return ids;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'sliver grid builds visible rows and survives continuous resizing',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 700);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final built = <int>{};
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              controller: controller,
              slivers: [
                ActivityCardGrid(
                  asSliver: true,
                  itemCount: 100,
                  itemBuilder: (context, index) {
                    built.add(index);
                    return Padding(
                      key: ValueKey('lazy-card-$index'),
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        List.filled(4 + index % 3, '校园活动 $index').join(' '),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(built.length, lessThan(100));
      expect(find.byKey(const ValueKey('lazy-card-99')), findsNothing);
      final initialCount = built.length;
      controller.jumpTo(1200);
      await tester.pumpAndSettle();
      expect(built.length, greaterThan(initialCount));

      for (var width = 320; width <= 1600; width += 32) {
        tester.view.physicalSize = Size(width.toDouble(), 700);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width=$width');
      }
      for (var width = 1600; width >= 320; width -= 32) {
        tester.view.physicalSize = Size(width.toDouble(), 700);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width=$width');
      }
    },
  );

  testWidgets('shows the responsive activity placeholder while loading', (
    tester,
  ) async {
    final pending = Completer<ActivityPageResult>();
    await _pumpPage(tester, load: (_) => pending.future);

    expect(find.byType(ActivityPlaceholder), findsOneWidget);
    expect(find.bySemanticsLabel('活动列表加载中'), findsOneWidget);
  });

  testWidgets('submits search only when the user confirms it', (tester) async {
    final queries = <ActivityQuery>[];
    await _pumpPage(
      tester,
      load: (query) async {
        queries.add(query);
        return _page();
      },
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('activitySearchField')),
      '志愿服务',
    );
    await tester.pump();
    expect(queries.last.keyword, isEmpty);

    // 08 原型没有搜索按钮，提交走键盘搜索动作。
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(queries.last.keyword, '志愿服务');
  });

  testWidgets('uses the shared empty state', (tester) async {
    await _pumpPage(tester, load: (_) async => _page(records: const []));
    await tester.pumpAndSettle();

    // 08 空态文案（_StatePanel）。
    expect(find.text('暂无符合条件的活动'), findsOneWidget);
    expect(find.text('试试更换搜索词或筛选条件'), findsOneWidget);
  });

  testWidgets('retries the failed provider request', (tester) async {
    var attempts = 0;
    await _pumpPage(
      tester,
      load: (_) async {
        attempts++;
        if (attempts == 1) throw Exception('network failed');
        return _page(records: const []);
      },
    );
    await tester.pumpAndSettle();

    // 08 错误态文案（_StatePanel）。
    expect(find.text('活动加载失败'), findsOneWidget);
    expect(find.text('请稍后重试'), findsOneWidget);
    await tester.tap(find.text('重新加载'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('暂无符合条件的活动'), findsOneWidget);
  });

  testWidgets('switches activity plate through the side indicator', (
    tester,
  ) async {
    final queries = <ActivityQuery>[];
    await _pumpPage(
      tester,
      load: (query) async {
        queries.add(query);
        return _page(records: const []);
      },
    );
    await tester.pumpAndSettle();

    expect(find.text('待开始'), findsOneWidget);
    expect(queries.last.status, 4);
    expect(find.text('默认排序'), findsOneWidget);
    final indicator = find.byKey(const Key('sideHit'));
    final picker = find.byKey(const Key('platePicker'));
    await tester.tap(indicator);
    await tester.pump();
    expect(find.byKey(const Key('plateHint')), findsOneWidget);
    expect(picker, findsNothing);

    final gesture = await tester.startGesture(tester.getCenter(indicator));
    await tester.pump(const Duration(milliseconds: 199));
    expect(picker, findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    expect(picker, findsOneWidget);
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    expect(queries.last.plate, 1);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(queries.last.plate, 2);
  });

  testWidgets('completed filter uses the documented name and status 8', (
    tester,
  ) async {
    final queries = <ActivityQuery>[];
    await _pumpPage(
      tester,
      load: (query) async {
        queries.add(query);
        return _page(records: const []);
      },
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('activityStatusMenu')));
    await tester.pumpAndSettle();
    expect(find.text('已结束'), findsNothing);
    await tester.tap(find.text('已完结'));
    await tester.pumpAndSettle();
    expect(queries.last.status, 8);
    expect(find.text('已完结'), findsOneWidget);
  });

  testWidgets(
    'registration filters use local windows and keep pending entries until switched',
    (tester) async {
      var now = DateTime(2026, 11, 5, 10);
      final pending = _activity('pending', '即将报名').copyWith(
        startsAt: now.add(const Duration(days: 1)),
        endsAt: now.add(const Duration(days: 2)),
        enrollBeginAt: now.add(const Duration(seconds: 2)),
        enrollEndAt: now.add(const Duration(hours: 1)),
      );
      final active = pending.copyWith(
        id: 'open',
        title: '正在报名',
        enrollBeginAt: now.subtract(const Duration(hours: 1)),
      );
      final closed = pending.copyWith(
        id: 'closed',
        title: '已截止',
        enrollBeginAt: now.subtract(const Duration(hours: 2)),
        enrollEndAt: now.subtract(const Duration(hours: 1)),
      );
      final queries = <ActivityQuery>[];
      await _pumpPage(
        tester,
        now: () => now,
        load: (query) async {
          queries.add(query);
          return _page(records: [closed, active, pending]);
        },
      );
      await tester.pumpAndSettle();
      await _selectStatus(tester, '待报名');
      expect(queries.last.status, isNull);
      expect(find.text('智能排序'), findsOneWidget);
      expect(find.text('即将报名'), findsOneWidget);
      expect(find.text('正在报名'), findsNothing);
      now = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('即将报名'), findsOneWidget);
      expect(find.text('报名进行中'), findsOneWidget);
      await _selectStatus(tester, '报名中');
      expect(find.text('智能排序'), findsOneWidget);
      expect(find.text('正在报名'), findsOneWidget);
      expect(find.text('即将报名'), findsOneWidget);
      expect(find.text('已截止'), findsNothing);
      await _selectStatus(tester, '待报名');
      expect(find.text('即将报名'), findsNothing);
    },
  );

  testWidgets(
    'default status is pending and registration filters are offered',
    (tester) async {
      final queries = <ActivityQuery>[];
      await _pumpPage(
        tester,
        load: (query) async {
          queries.add(query);
          return _page();
        },
      );
      await tester.pumpAndSettle();
      expect(queries.single.status, 4);
      expect(find.text('待开始'), findsOneWidget);
      expect(find.text('默认排序'), findsOneWidget);
      await tester.tap(find.byKey(const Key('activityStatusMenu')));
      await tester.pumpAndSettle();
      for (final label in ['全部', '待报名', '报名中', '待开始', '进行中', '已完结']) {
        expect(find.text(label), findsWidgets);
      }
      await tester.tap(find.text('进行中').last);
      await tester.pumpAndSettle();
      expect(queries.last.status, 5);
      await _selectStatus(tester, '全部');
      expect(queries.last.status, isNull);
    },
  );

  testWidgets('registration filter continues through a page with no matches', (
    tester,
  ) async {
    final now = DateTime.now();
    final closed = _activity('closed', '已截止').copyWith(
      enrollBeginAt: now.subtract(const Duration(days: 2)),
      enrollEndAt: now.subtract(const Duration(days: 1)),
    );
    final upcoming = _activity('next', '后页待报名').copyWith(
      enrollBeginAt: now.add(const Duration(hours: 1)),
      enrollEndAt: now.add(const Duration(hours: 2)),
    );
    final repository = _TestActivityRepository(
      nextPage: _page(records: [upcoming], current: 2, pages: 2),
    );
    await _pumpPage(
      tester,
      repository: repository,
      load: (_) async => _page(records: [closed], pages: 2),
    );
    await tester.pumpAndSettle();
    await _selectStatus(tester, '待报名');
    expect(find.text('已加载活动中暂无符合条件的活动'), findsOneWidget);
    expect(find.textContaining('报名状态仅筛选已加载的活动'), findsNothing);
    final more = find.byKey(const Key('activityLoadMoreButton'));
    await tester.scrollUntilVisible(
      more,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(
      find.byKey(const Key('activityList')),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(repository.requestedCurrent, 2);
    expect(repository.requestedQuery?.status, isNull);
    expect(find.text('后页待报名'), findsOneWidget);
    expect(find.text('已截止'), findsNothing);
  });

  testWidgets(
    'reveals buffered activities in batches before requesting another page',
    (tester) async {
      final now = DateTime.now();
      Activity upcoming(int id) => _activity('$id', '活动$id').copyWith(
        enrollBeginAt: now.add(Duration(minutes: 100 - id)),
        enrollEndAt: now.add(const Duration(days: 1)),
      );
      final repository = _TestActivityRepository(
        nextPage: _page(
          records: [upcoming(32), for (var i = 33; i <= 52; i++) upcoming(i)],
          current: 2,
          pages: 2,
        ),
      );
      await _pumpPage(
        tester,
        repository: repository,
        load: (query) async {
          expect(query.size, 100);
          return _page(
            records: [for (var i = 1; i <= 32; i++) upcoming(i)],
            pages: 2,
          );
        },
      );
      await tester.pumpAndSettle();
      expect(await _cardIds(tester), hasLength(15));
      expect((await _cardIds(tester)).first, '32');
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (var width = 320; width <= 1280; width += 80) {
        tester.view.physicalSize = Size(width.toDouble(), 800);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width=$width');
        expect(await _cardIds(tester), hasLength(15));
      }
      tester.view.physicalSize = const Size(800, 600);
      await tester.pumpAndSettle();
      Future<void> more() async {
        final button = find.byKey(const Key('activityLoadMoreButton'));
        await tester.scrollUntilVisible(
          button,
          500,
          scrollable: find.descendant(
            of: find.byKey(const Key('activityList')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await more();
      expect(await _cardIds(tester), hasLength(30));
      expect(repository.requestedCurrent, isNull);
      await more();
      expect(await _cardIds(tester), hasLength(32));
      expect(repository.requestedCurrent, isNull);
      await more();
      expect(repository.requestedCurrent, 2);
      expect(await _cardIds(tester), hasLength(47));
      expect((await _cardIds(tester)).take(32).first, '32');
      expect((await _cardIds(tester)).toSet(), hasLength(47));
      await more();
      expect(await _cardIds(tester), hasLength(52));
      expect(find.byKey(const Key('activityLoadMoreButton')), findsNothing);
    },
  );

  testWidgets('keeps displayed records and retries a failed next page', (
    tester,
  ) async {
    final repository = _RetryActivityRepository();
    await _pumpPage(
      tester,
      repository: repository,
      load: (_) async => _page(records: [_activity('1', '原活动')], pages: 2),
    );
    await tester.pumpAndSettle();
    final more = find.byKey(const Key('activityLoadMoreButton'));
    await tester.scrollUntilVisible(
      more,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(
      find.byKey(const Key('activityList')),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('原活动'), findsOneWidget);
    expect(find.text('测试加载失败'), findsOneWidget);
    expect(repository.attempts, 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(repository.attempts, 2);
    expect(find.text('新活动'), findsOneWidget);
  });

  // 回前台刷新只在数据已旧时才触发（用户 2026-11-20）：以前每次回前台
  // 都重新拉，列表闪一下；现在 5 分钟内直接用缓存。
  testWidgets('returning from background quickly keeps cached data', (
    tester,
  ) async {
    var requests = 0;
    final now = DateTime(2026, 11, 20, 14, 0);
    await _pumpPage(
      tester,
      now: () => now,
      load: (_) async {
        requests++;
        return _page(records: [_activity('$requests', '第$requests次')]);
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('第1次'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(find.text('第1次'), findsOneWidget);
    expect(find.text('第2次'), findsNothing);
  });

  for (final minutes in [6, 120]) {
    testWidgets(
      'returning after $minutes minutes in background refreshes the list',
      (tester) async {
        final background = Duration(minutes: minutes);
        var requests = 0;
        var now = DateTime(2026, 11, 20, 14, 0);
        await _pumpPage(
          tester,
          now: () => now,
          load: (_) async {
            requests++;
            return _page(records: [_activity('$requests', '第$requests次')]);
          },
        );
        await tester.pumpAndSettle();
        expect(find.text('第1次'), findsOneWidget);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        now = now.add(background);
        await tester.pump(background);
        expect(requests, 1);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(requests, 2);
        expect(find.text('第2次'), findsOneWidget);
        expect(find.text('第1次'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  // 键盘弹出不顶起底部布局与三点板块指示器（用户 2026-11-20）：
  // 用 viewInsets 模拟 300px 软键盘，前后指示器的位置必须一点不动。
  testWidgets(
    'keyboard does not push up the bottom layout and plate indicator',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      await _pumpPage(tester, load: (_) async => _page());
      await tester.pumpAndSettle();
      final indicator = find.byType(SideIndicatorOverlay);
      expect(indicator, findsOneWidget);
      final before = tester.getRect(indicator);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(indicator), before);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('session changes discard buffered activities and reload', (
    tester,
  ) async {
    var requests = 0;
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_PageTestAuth.new),
        activityPageProvider.overrideWith((ref, query) async {
          requests++;
          return _page(records: [_activity('$requests', '会话活动$requests')]);
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const ActivityPage()),
      ),
    );
    await tester.pumpAndSettle();
    final before = requests;
    expect(find.text('会话活动$before'), findsOneWidget);
    (container.read(authProvider.notifier) as _PageTestAuth).changeAccount();
    await tester.pumpAndSettle();
    expect(requests, before + 1);
    expect(find.text('会话活动$before'), findsNothing);
    expect(find.text('会话活动$requests'), findsOneWidget);
  });

  testWidgets(
    'explicit ordering is preserved in the buffer and later requests',
    (tester) async {
      final repository = _TestActivityRepository(
        nextPage: _page(records: [_activity('3', '第三项')], current: 2, pages: 2),
      );
      await _pumpPage(
        tester,
        repository: repository,
        load: (_) async => _page(
          records: [_activity('2', '第二项'), _activity('1', '第一项')],
          pages: 2,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('activityOrderMenu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('最新发布').last);
      await tester.pumpAndSettle();
      expect(await _cardIds(tester), ['2', '1']);
      final more = find.byKey(const Key('activityLoadMoreButton'));
      await tester.scrollUntilVisible(
        more,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(
        find.byKey(const Key('activityList')),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(repository.requestedQuery?.orderBy, 2);
      expect(await _cardIds(tester), ['2', '1', '3']);
    },
  );

  testWidgets('loads the next page with the existing repository flow', (
    tester,
  ) async {
    final repository = _TestActivityRepository(
      nextPage: _page(records: [_activity('2', '第二页活动')], current: 2, pages: 2),
    );
    await _pumpPage(
      tester,
      repository: repository,
      load: (_) async => _page(records: [_activity('1', '第一页活动')], pages: 2),
    );
    await tester.pumpAndSettle();

    final loadMore = find.byKey(const Key('activityLoadMoreButton'));
    await tester.scrollUntilVisible(
      loadMore,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(loadMore);
    await tester.pumpAndSettle();

    expect(repository.requestedCurrent, 2);
    expect(find.text('第一页活动'), findsOneWidget);
    expect(find.text('第二页活动'), findsOneWidget);
    expect(find.byKey(const Key('activityLoadMoreButton')), findsNothing);
  });

  testWidgets('discards a late page after the search changes', (tester) async {
    final repository = _DelayedActivityRepository();
    await _pumpPage(
      tester,
      repository: repository,
      load: (query) async => query.keyword.isEmpty
          ? _page(records: [_activity('1', '原活动')], pages: 2)
          : _page(records: [_activity('3', '新搜索活动')]),
    );
    await tester.pumpAndSettle();
    final loadMore = find.byKey(const Key('activityLoadMoreButton'));
    await tester.scrollUntilVisible(
      loadMore,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(
      find.byKey(const Key('activityList')),
      const Offset(0, -200),
    );
    await tester.pump();
    await tester.tap(loadMore);
    await tester.pump();
    await tester.drag(
      find.byKey(const Key('activityList')),
      const Offset(0, 1000),
    );
    await tester.pump();
    await tester.enterText(find.byKey(const Key('activitySearchField')), '新搜索');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    repository.pending.complete(
      ApiResult.success(
        _page(records: [_activity('2', '迟到活动')], current: 2, pages: 2),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('新搜索活动'), findsOneWidget);
    expect(find.text('迟到活动'), findsNothing);
  });

  testWidgets(
    'non-registration default ranks first page once and appends later pages',
    (tester) async {
      final now = DateTime.now();
      Activity upcoming(String id, int hours) =>
          _activity(id, '活动$id').copyWith(
            enrollBeginAt: now.add(Duration(hours: hours)),
            enrollEndAt: now.add(const Duration(days: 1)),
          );
      final repository = _TestActivityRepository(
        nextPage: _page(records: [upcoming('3', 1)], current: 2, pages: 2),
      );
      await _pumpPage(
        tester,
        repository: repository,
        load: (_) async =>
            _page(records: [upcoming('1', 5), upcoming('2', 3)], pages: 2),
      );
      await tester.pumpAndSettle();
      expect(find.text('待开始'), findsOneWidget);
      expect(find.text('默认排序'), findsOneWidget);
      await tester.tap(find.byKey(const Key('activityOrderMenu')));
      await tester.pumpAndSettle();
      expect(find.text('智能排序'), findsNothing);
      await tester.tap(find.text('默认排序').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<ActivityCard>(find.byType(ActivityCard))
            .first
            .activity
            .id,
        '2',
      );
      final more = find.byKey(const Key('activityLoadMoreButton'));
      await tester.scrollUntilVisible(
        more,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(
        find.byKey(const Key('activityList')),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(more);
      await tester.pumpAndSettle();
      // 移动端没有 RankedActivityGrid：默认排序（非智能排序）由卡片顺序
      // 本身验证（首页面内按报名开始升序、第二页追加不重排）。
      expect(await _cardIds(tester), ['2', '1', '3']);
    },
  );

  testWidgets('adapts navigation, grid and content width', (tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final records = [
      _activity('1', '活动一'),
      _activity('2', '活动二'),
      _activity('3', '活动三'),
    ];
    tester.view
      ..physicalSize = const Size(390, 900)
      ..devicePixelRatio = 1;
    await _pumpPage(tester, load: (_) async => _page(records: records));
    await tester.pumpAndSettle();

    expect(find.byType(AppNavigation), findsOneWidget);
    expect(find.byType(DesktopNavigation), findsNothing);
    final mobileFirst = tester.getTopLeft(
      find.byKey(const ValueKey('activity-1')),
    );
    final mobileSecond = tester.getTopLeft(
      find.byKey(const ValueKey('activity-2')),
    );
    expect(mobileSecond.dy, greaterThan(mobileFirst.dy));

    tester.view.physicalSize = const Size(1900, 1000);
    await tester.pumpAndSettle();

    expect(find.byType(AppNavigation), findsNothing);
    expect(find.byType(DesktopNavigation), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('activityList'))).width,
      lessThanOrEqualTo(1600),
    );
    final desktopFirst = tester.getTopLeft(
      find.byKey(const ValueKey('activity-1')),
    );
    final desktopSecond = tester.getTopLeft(
      find.byKey(const ValueKey('activity-2')),
    );
    expect(desktopSecond.dy, desktopFirst.dy);
    expect(tester.takeException(), isNull);
    for (var width = 320; width <= 1600; width += 32) {
      tester.view.physicalSize = Size(width.toDouble(), 900);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width=$width');
    }
    for (var width = 1600; width >= 320; width -= 32) {
      tester.view.physicalSize = Size(width.toDouble(), 900);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width=$width');
    }
  });

  testWidgets(
    'tapping active bottom activity tab scrolls activity list back to top',
    (tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      var requests = 0;
      final records = List.generate(15, (i) => _activity('${i + 1}', '活动${i + 1}'));
      await _pumpPage(
        tester,
        load: (_) async {
          requests++;
          return _page(records: records);
        },
      );
      await tester.pumpAndSettle();
      expect(requests, 1);

      final list = find.byKey(const Key('activityList'));
      final scrollable = find.descendant(
        of: list,
        matching: find.byType(Scrollable),
      );
      await tester.drag(list, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        greaterThan(0),
      );

      final navActivityTab = find.descendant(
        of: find.byType(AppNavigation),
        matching: find.text('活动'),
      );
      await tester.tap(navActivityTab);
      await tester.pumpAndSettle();

      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        closeTo(0, 0.1),
      );
      expect(requests, 1);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required Future<ActivityPageResult> Function(ActivityQuery query) load,
  ActivityRepository? repository,
  DateTime Function()? now,
}) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      activityPageProvider.overrideWith((ref, query) => load(query)),
      activityRepositoryProvider.overrideWithValue(
        repository ?? _TestActivityRepository(nextPage: _page()),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: ActivityPage(now: now ?? DateTime.now),
    ),
  ),
);

Future<void> _selectStatus(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(const Key('activityStatusMenu')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

ActivityPageResult _page({
  List<Activity>? records,
  int current = 1,
  int pages = 1,
}) => ActivityPageResult(
  records: records ?? [_activity('1', '校园活动')],
  current: current,
  pages: pages,
  total: records?.length ?? 1,
);

Activity _activity(String id, String title) => Activity(
  id: id,
  title: title,
  location: '校园活动中心',
  startsAt: DateTime.now().add(const Duration(days: 2)),
  endsAt: DateTime.now().add(const Duration(days: 3)),
  enrollBeginAt: DateTime.now().subtract(const Duration(days: 1)),
  enrollEndAt: DateTime.now().add(const Duration(days: 1)),
  status: 4,
  statusName: '待开始',
  totalNumber: 100,
  applicantsNumber: 40,
);

class _TestActivityRepository extends ActivityRepository {
  _TestActivityRepository({required this.nextPage}) : super(Dio());

  final ActivityPageResult nextPage;
  int? requestedCurrent;
  ActivityQuery? requestedQuery;

  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async {
    requestedCurrent = current;
    requestedQuery = query;
    return ApiResult.success(nextPage);
  }
}

class _DelayedActivityRepository extends ActivityRepository {
  _DelayedActivityRepository() : super(Dio());
  final pending = Completer<ApiResult<ActivityPageResult>>();

  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) => pending.future;
}

class _RetryActivityRepository extends ActivityRepository {
  _RetryActivityRepository() : super(Dio());
  int attempts = 0;

  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async {
    attempts++;
    if (attempts == 1) return const ApiResult.failure(ApiException('测试加载失败'));
    return ApiResult.success(
      _page(records: [_activity('2', '新活动')], current: 2, pages: 2),
    );
  }
}

class _PageTestAuth extends Auth {
  @override
  Future<AuthSession?> build() async =>
      const AuthSession(openId: 'first', littleOpenId: '', jwtToken: 'token');

  void changeAccount() {
    state = const AsyncData(
      AuthSession(openId: 'second', littleOpenId: '', jwtToken: 'token'),
    );
  }
}
