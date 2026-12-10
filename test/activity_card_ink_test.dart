import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/image/app_network_image.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const capture = Key('inkCapture');
  final now = DateTime(2026, 10, 25);
  final activity = Activity(
    id: 'ink-test',
    title: '活动卡片水波纹',
    location: '活动中心',
    status: 4,
    statusName: '待开始',
    startsAt: now.add(const Duration(days: 2)),
  );

  Widget host(Widget child, ThemeData theme) => RepaintBoundary(
    key: capture,
    child: MaterialApp(
      theme: theme.copyWith(
        splashFactory: InkRipple.splashFactory,
        highlightColor: Colors.transparent,
      ),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 390, child: child),
          ),
        ),
      ),
    ),
  );

  Future<List<int>> pixels(WidgetTester tester, List<Offset> points) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(capture),
    );
    return (await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      try {
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return [
          for (final point in points)
            data.getUint32(
              (point.dy.floor() * image.width + point.dx.floor()) * 4,
              Endian.big,
            ),
        ];
      } finally {
        image.dispose();
      }
    }))!;
  }

  // 广场去水波纹（用户 2026-11-20 14:45）：卡片 InkWell 用 NoSplash +
  // 透明 overlay，按下时卡片本体、封面、分隔线下方三处像素都不变，
  // 但 onTap 照常触发。`AppCard` 的整卡墨水测试在下面，动的是共享
  // 组件、不是广场卡片，保持原断言不动。
  testWidgets(
    'plaza card shows no press ripple',
    (tester) async {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        for (final variant in ActivityCardVariant.values) {
          var taps = 0;
          await tester.pumpWidget(
            host(
              ActivityCard(
                activity: activity,
                variant: variant,
                now: () => now,
                onTap: () => taps++,
              ),
              theme,
            ),
          );
          await tester.pumpAndSettle();
          // 08 卡片是扁平行（InkWell + 底部分隔线），没有 Material Card，
          // 也没有圆角裁剪。探针点与旧墨水测试相同：封面点（不透明封面
          // 本来就盖住墨水）、卡片底部 padding 条、分隔线下方 7px 的
          // margin 区；去水波纹后三处按下时都必须不变。
          final card = tester.getRect(find.byType(ActivityCard));
          final cover = tester.getRect(find.byType(AppNetworkImage));
          final coverPoint = Offset(cover.right - 30, cover.center.dy);
          final bodyPoint = Offset(card.right - 30, cover.bottom + 6);
          final feedbackPoint = Offset(
            card.center.dx,
            card.bottom - 14 - 7,
          );
          final marginPoint = Offset(card.center.dx, card.bottom - 7);
          final points = [coverPoint, feedbackPoint, marginPoint];
          for (final origin in [coverPoint, bodyPoint]) {
            final before = await pixels(tester, points);
            final gesture = await tester.startGesture(origin);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 600));
            final pressed = await pixels(tester, points);
            expect(
              pressed[0],
              before[0],
              reason: 'cover stays unchanged',
            );
            expect(
              pressed[1],
              before[1],
              reason: 'no ripple in the card body',
            );
            expect(
              pressed[2],
              before[2],
              reason: 'margin below divider stays unchanged',
            );
            expect(taps, 0);
            await gesture.up();
            await tester.pumpAndSettle();
            expect(taps, 1);
            expect(await pixels(tester, points), before);
            taps = 0;
          }
          expect(tester.takeException(), isNull);
        }
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('whole-card ripple paints above an opaque loaded image', (
    tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        host(
          AppCard(
            padding: EdgeInsets.zero,
            onTap: () {},
            child: Image.asset('assets/images/app_logo.png', height: 160),
          ),
          theme,
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/images/app_logo.png'),
          tester.element(find.byType(AppCard)),
        ),
      );
      await tester.pumpAndSettle();
      final image = tester.getRect(find.byType(Image));
      final point = image.center + const Offset(10, 10);
      final before = await pixels(tester, [point]);
      final gesture = await tester.startGesture(point);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(await pixels(tester, [point]), isNot(equals(before)));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(await pixels(tester, [point]), before);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('cards without a whole-card action keep child controls usable', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      host(
        AppCard(
          child: AppButton(label: '内部操作', onPressed: () => presses++),
        ),
        AppTheme.light,
      ),
    );
    await tester.tap(find.text('内部操作'));
    await tester.pumpAndSettle();
    expect(presses, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('non-interactive activity card has no pressed feedback', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(ActivityCard(activity: activity, now: () => now), AppTheme.light),
    );
    await tester.pumpAndSettle();
    final point = tester.getCenter(find.byType(AppNetworkImage));
    final before = await pixels(tester, [point]);
    final gesture = await tester.startGesture(point);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(await pixels(tester, [point]), before);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'whole-card action keeps its visible text in one semantic target',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        host(AppCard(onTap: () {}, child: const Text('卡片内容')), AppTheme.light),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('卡片内容'));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      semantics.dispose();
    },
  );

  testWidgets('scrolling from the cover cancels card activation', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        SingleChildScrollView(
          child: Column(
            children: [
              ActivityCard(
                activity: activity,
                now: () => now,
                onTap: () => taps++,
              ),
              const SizedBox(height: 1600),
            ],
          ),
        ),
        AppTheme.light,
      ),
    );
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(AppNetworkImage)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, -120));
    await tester.pump();
    await gesture.moveBy(const Offset(0, -80));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 0);
    expect(tester.getTopLeft(find.byType(ActivityCard)).dy, lessThan(16));
    expect(tester.takeException(), isNull);
  });
}
