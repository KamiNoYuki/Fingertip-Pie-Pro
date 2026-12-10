import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/app/theme/proto_tokens.dart';
import 'package:fingertip_pie/core/image/app_network_image.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/domain/activity_ranking_service.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card_grid.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_metadata_row.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_placeholder.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/ranked_activity_grid.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:fingertip_pie/shared/widgets/foundation/proto_badge.dart';
import 'package:fingertip_pie/shared/widgets/proto_icon.dart';

void main() {
  final now = DateTime(2026, 10, 16, 16);
  final activity = Activity(
    id: '42131',
    title: '解锁与室友的100件小事',
    location: '',
    status: 4,
    statusName: '待开始',
    startsAt: DateTime(2026, 10, 19, 9),
    endsAt: DateTime(2026, 10, 31, 18),
    enrollBeginAt: DateTime(2026, 10, 12, 20),
    enrollEndAt: DateTime(2026, 10, 16, 18),
    canEnroll: true,
    participates: false,
    organizer: '学生社团管理中心',
    applicantsNumber: 1180,
    totalNumber: 1200,
    labels: const ['体育运动', '养成教育', '校园文化', '志愿服务', '讲座', '竞赛'],
  );
  Widget app(Widget child, {ThemeData? theme}) => MaterialApp(
    theme: theme ?? AppTheme.light,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  testWidgets('activity metadata preserves layout across card variants', (
    tester,
  ) async {
    const text = '示例校区综合教学楼大学生活动中心东区一号报告厅入口';
    const variants = [
      (ActivityMetadataRow(icon: 'pin', text: text), 10.0, 1.5, 5.0, 17.0),
      (
        ActivityMetadataRow(icon: 'pin', text: text, topSpacing: 3),
        10.0,
        1.5,
        3.0,
        17.0,
      ),
      (
        ActivityMetadataRow.myActivities(icon: 'pin', text: text),
        10.0,
        1.35,
        5.0,
        17.0,
      ),
      (
        ActivityMetadataRow.plaza(icon: 'pin', text: text),
        9.0,
        null,
        0.0,
        22.0,
      ),
    ];

    for (final (widget, fontSize, lineHeight, top, leading) in variants) {
      for (final width in [60.0, 80.0, 100.0, 120.0, 140.0]) {
        await tester.pumpWidget(
          app(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: MediaQuery(
                  data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                  child: widget,
                ),
              ),
            ),
          ),
        );
        final value = find.text(text);
        final row = tester.getTopLeft(find.byType(Row));
        final offset = tester.getTopLeft(value) - row;
        final style = tester.widget<Text>(value).style!;
        expect(offset.dx, leading);
        expect(row.dy - tester.getTopLeft(find.byWidget(widget)).dy, top);
        expect(style.fontSize, fontSize);
        expect(style.height, lineHeight);
        expect(tester.widget<Text>(value).overflow, TextOverflow.ellipsis);
        expect(
          tester.renderObject<RenderParagraph>(value).didExceedMaxLines,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('my activities can always show the server status and semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final a in [
      activity.copyWith(participates: true),
      activity.copyWith(
        participates: true,
        enrollBeginAt: now.add(const Duration(hours: 1)),
        enrollEndAt: now.add(const Duration(hours: 2)),
      ),
      activity.copyWith(participates: true, enrollBeginAt: null),
      activity.copyWith(participates: true, enrollEndAt: null),
      activity.copyWith(
        participates: true,
        enrollBeginAt: now.add(const Duration(hours: 2)),
        enrollEndAt: now.add(const Duration(hours: 1)),
      ),
      activity.copyWith(participates: true, enrollEndAt: now),
      activity.copyWith(
        participates: true,
        enrollEndAt: now.subtract(const Duration(milliseconds: 1)),
      ),
      activity.copyWith(participates: true, statusName: null),
    ]) {
      final label = a.statusName ?? '状态待确认';
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 320,
            child: ActivityCard(
              activity: a,
              now: () => now,
              alwaysShowActivityStatus: true,
            ),
          ),
        ),
      );
      // 08 徽章是 ProtoActivityBadge（文案见 protoCardBadges），
      // 不再是旧的 ActivityStatusBadge。
      final badges = tester
          .widgetList<ProtoActivityBadge>(find.byType(ProtoActivityBadge))
          .map((badge) => badge.text)
          .toList();
      expect(badges, containsAllInOrder(['已报名', label]));
      expect(find.bySemanticsLabel(RegExp('已报名，$label，活动时间：')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    for (final width in [320.0, 390.0, 600.0, 960.0, 1600.0, 960.0, 320.0]) {
      await tester.pumpWidget(
        app(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: width,
              child: ActivityCard(
                activity: activity.copyWith(participates: true),
                now: () => now,
                alwaysShowActivityStatus: true,
              ),
            ),
          ),
        ),
      );
      expect(find.text('待开始'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'width=$width');
    }
    semantics.dispose();
  });

  testWidgets(
    'card separates cover and readable compact content with one navigation target',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 390,
            child: ActivityCard(
              activity: activity,
              now: () => now,
              onTap: () => taps++,
            ),
          ),
        ),
      );
      expect(find.text('待开始'), findsNothing);
      // 08 日期格式：M月d日 HH:mm，跨日用 ' — '。
      expect(find.text('10月19日 09:00 — 10月31日 18:00'), findsOneWidget);
      // 组织者与标签只留在无障碍语义里，不再画出来。
      expect(find.text('学生社团管理中心'), findsNothing);
      expect(find.text('剩余 20 人', findRichText: true), findsOneWidget);
      for (final label in activity.labels) {
        expect(find.text(label), findsNothing);
      }
      expect(find.text('+4'), findsNothing);
      expect(find.text('校园活动'), findsNothing);
      expect(find.text('已报名优先展示'), findsNothing);
      expect(find.byType(ImageFiltered), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      // 08 行式：封面在标题左侧（宽 43% 上限 163），不是上下结构。
      final image = find.byType(AppNetworkImage);
      expect(
        tester.getTopLeft(image).dx,
        lessThan(tester.getTopLeft(find.text(activity.title)).dx),
      );
      expect(tester.getSize(image).width, 163);
      for (final target in [
        find.byType(AppNetworkImage),
        find.text(activity.title),
        find.text('报名进行中'),
        find.text('剩余 20 人', findRichText: true),
      ]) {
        final before = taps;
        await tester.tapAt(tester.getCenter(target));
        expect(taps, before + 1);
      }
      final size = tester.getSize(find.byType(ActivityCard));
      expect(size.height, lessThan(230));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('remaining-mode fraction sits at the far right edge', (
    tester,
  ) async {
    // 用户 2026-11-20：剩余人数右边的 x/x 要在屏幕最右边，
    // 不要贴在剩余人数右边（剩余态才有独立分数，报名态的 x/x
    // 在文案里、是另一回事）。
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 390,
          child: ActivityCard(activity: activity, now: () => now),
        ),
      ),
    );
    expect(find.text('剩余 20 人', findRichText: true), findsOneWidget);
    final fraction = find.text('1180 / 1200');
    expect(fraction, findsOneWidget);
    final cardRight = tester.getTopRight(find.byType(ActivityCard)).dx;
    expect(tester.getTopRight(fraction).dx, closeTo(cardRight, 1.0));
    // 文案是 Expanded，盒子右缘就是分数左缘；比的是字形位置：
    // 文案字形结束处（盒左 + 固有宽）与分数左缘之间须留出空隙，
    // 分数不是贴在文案右边的。
    final labelFinder = find.text('剩余 20 人', findRichText: true);
    final labelLeft = tester.getTopLeft(labelFinder).dx;
    final labelTextWidth = tester
        .renderObject<RenderParagraph>(labelFinder)
        .computeMaxIntrinsicWidth(double.infinity);
    expect(
      tester.getTopLeft(fraction).dx,
      greaterThan(labelLeft + labelTextWidth + 10),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'registered card keeps neutral counts and no recruitment urgency',
    (tester) async {
      final a = activity.copyWith(
        participates: true,
        canEnroll: false,
        applicantsNumber: 2756,
        totalNumber: 3000,
      );
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 390,
            child: ActivityCard(activity: a, now: () => now),
          ),
        ),
      );
      expect(find.text('待开始'), findsNothing);
      expect(find.text('已报名'), findsOneWidget);
      // 08 徽章：报名进行中 + 已报名 + 2 小时内截止倒计时。
      expect(
        tester
            .widgetList<ProtoActivityBadge>(find.byType(ProtoActivityBadge))
            .map((badge) => badge.text),
        ['报名进行中', '已报名', '2小时0分钟后截止'],
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label?.startsWith(
                    '${a.title}，报名进行中，已报名，活动时间：',
                  ) ==
                  true,
        ),
        findsOneWidget,
      );
      expect(find.text('报名 2756 / 3000 ', findRichText: true), findsOneWidget);
      expect(find.text('10月16日 18:00 截止'), findsNothing);
      expect(
        tester.getBottomLeft(find.text('2小时0分钟后截止')).dy,
        lessThan(tester.getTopLeft(find.byType(ActivityMetadataRow).first).dy),
      );
      expect(find.textContaining('244'), findsNothing);
      // 倒计时已并进徽章（'2小时0分钟后截止'），卡片里不再有倒计时组件。
    },
  );

  testWidgets(
    'registration reminders keep activity state hidden until registration ends',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final pending = activity.copyWith(
        enrollBeginAt: now.add(const Duration(minutes: 5)),
        enrollEndAt: now.add(const Duration(hours: 1)),
        canEnroll: false,
      );
      for (final variant in ActivityCardVariant.values) {
        // (活动，徽章文案，语义里的正式提醒文案）：08 徽章是倒计时文案，
        // 语义仍用正式项目的提醒文案（报名待开启/即将开始报名/报名进行中/
        // 报名已结束），两者在 24 小时边界处不再联动。
        for (final (a, badgeText, reminderLabel) in [
          (activity, '报名进行中', '报名进行中'),
          (pending, '5分00秒后开始报名', '即将开始报名'),
          (
            pending.copyWith(
              enrollBeginAt: now.add(const Duration(days: 2)),
              enrollEndAt: now.add(const Duration(days: 3)),
            ),
            '2天0小时后开始报名',
            '报名待开启',
          ),
          (
            activity.copyWith(
              enrollEndAt: now.subtract(const Duration(milliseconds: 1)),
            ),
            '报名已结束',
            '报名已结束',
          ),
        ]) {
          var taps = 0;
          await tester.pumpWidget(
            app(
              SizedBox(
                width: 320,
                child: ActivityCard(
                  activity: a,
                  variant: variant,
                  now: () => now,
                  onTap: () => taps++,
                ),
              ),
            ),
          );
          expect(
            tester
                .widgetList<ProtoActivityBadge>(find.byType(ProtoActivityBadge))
                .map((badge) => badge.text),
            switch (badgeText) {
              '报名进行中' => ['报名进行中', '2小时0分钟后截止'],
              '报名已结束' => ['报名已结束', '待开始'],
              _ => [badgeText],
            },
          );
          final badges = tester.widgetList<ProtoActivityBadge>(
            find.byType(ProtoActivityBadge),
          );
          expect(badges.first.tone, switch (badgeText) {
            '报名已结束' => ProtoBadgeTone.finished,
            '报名进行中' => ProtoBadgeTone.open,
            _ => ProtoBadgeTone.soon,
          });
          expect(
            find.bySemanticsLabel(
              RegExp(
                '$reminderLabel，${a.enrollEndAt!.isBefore(now) ? '待开始，' : ''}活动时间：',
              ),
            ),
            findsOneWidget,
          );
          await tester.tapAt(tester.getCenter(find.text(badgeText)));
          expect(taps, 1);
          expect(tester.takeException(), isNull);
        }
      }
      semantics.dispose();
    },
  );

  testWidgets(
    'activity state appears only after a confirmed registration end',
    (tester) async {
      final semantics = tester.ensureSemantics();
      for (final (status, label) in [
        (4, '待开始'),
        (5, '进行中'),
        (6, '完结审核中'),
        (8, '已完结'),
        (99, '服务器扩展状态'),
        (null, '状态待确认'),
      ]) {
        final a = activity.copyWith(
          status: status,
          statusName: status == null ? null : label,
        );
        for (final at in [
          a.enrollBeginAt!.subtract(const Duration(milliseconds: 1)),
          a.enrollBeginAt!,
          a.enrollEndAt!,
          a.enrollEndAt!.add(const Duration(milliseconds: 1)),
        ]) {
          final ended = at.isAfter(a.enrollEndAt!);
          await tester.pumpWidget(
            app(ActivityCard(activity: a, now: () => at)),
          );
          // 状态名徽章：status 8 常显；空名字（null）在非常显模式下不画徽章；
          // 其余只在报名截止后出现。
          final expectBadge = status == 8 || (status != null && ended);
          expect(
            find.text(label),
            expectBadge ? findsOneWidget : findsNothing,
            reason: 'status=$status at=$at',
          );
          final cardSemantics = tester.widget<Semantics>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.label?.startsWith('${a.title}，') == true,
            ),
          );
          expect(cardSemantics.properties.label!.contains('，$label，'), ended);
          // 标签只留在语义里，不再画出来。
          expect(find.text('体育运动'), findsNothing);
        }
      }
      for (final a in [
        activity.copyWith(enrollBeginAt: null),
        activity.copyWith(enrollEndAt: null),
        activity.copyWith(
          enrollBeginAt: activity.enrollEndAt!.add(const Duration(seconds: 1)),
        ),
      ]) {
        await tester.pumpWidget(
          app(
            ActivityCard(
              activity: a,
              now: () => activity.enrollEndAt!.add(const Duration(days: 1)),
            ),
          ),
        );
        expect(find.text('待开始'), findsNothing);
        expect(find.text('体育运动'), findsNothing);
      }
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('completed cards hide ended reminders in every variant', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final completed = activity.copyWith(
      status: 8,
      statusName: '已完结',
      enrollEndAt: now.subtract(const Duration(seconds: 1)),
    );
    for (final variant in ActivityCardVariant.values) {
      for (final participates in [false, true, null]) {
        await tester.pumpWidget(
          app(
            ActivityCard(
              activity: completed.copyWith(participates: participates),
              variant: variant,
              now: () => now,
            ),
          ),
        );
        expect(
          tester
              .widgetList<ProtoActivityBadge>(find.byType(ProtoActivityBadge))
              .map((badge) => badge.text),
          [if (participates == true) '已报名', '已完结'],
        );
        expect(find.text('报名已结束'), findsNothing);
        expect(find.bySemanticsLabel(RegExp('报名已结束')), findsNothing);
        expect(tester.takeException(), isNull);
      }
    }
    semantics.dispose();
  });

  testWidgets(
    'ended reminder follows refreshed participation and personal evidence',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final ended = activity.copyWith(
        enrollEndAt: now.subtract(const Duration(seconds: 1)),
      );
      for (final participates in [false, true, null, false]) {
        final a = ended.copyWith(participates: participates);
        await tester.pumpWidget(app(ActivityCard(activity: a, now: () => now)));
        expect(
          find.text('报名已结束'),
          participates == false ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('已报名'),
          participates == true ? findsOneWidget : findsNothing,
        );
      }
      for (final (personal, label, reminder) in [
        (const EnrollmentInfo(statusName: '已取消'), '已取消', true),
        (const EnrollmentInfo(status: 1), '已有报名申请', false),
        (const EnrollmentInfo(statusName: '取消报名审核中~'), '取消报名审核中~', false),
      ]) {
        final state = const ActivityRankingService().evaluate(
          ended,
          now,
          enrollment: personal,
        );
        await tester.pumpWidget(
          app(
            ActivityCard(activity: ended, businessState: state, now: () => now),
          ),
        );
        expect(
          tester
              .widgetList<ProtoActivityBadge>(find.byType(ProtoActivityBadge))
              .map((b) => b.text),
          // 08 徽章按活动字段推导：报名截止后「报名已结束」照常出现，
          // 再叠加本人报名状态与状态名（正式项目不压掉截止提醒）。
          ['报名已结束', label, '待开始'],
        );
        expect(
          find.bySemanticsLabel(
            RegExp('${reminder ? '报名已结束，' : ''}$label，待开始'),
          ),
          findsOneWidget,
        );
      }
      semantics.dispose();
    },
  );

  testWidgets('registration reminder recalculates on foreground resume', (
    tester,
  ) async {
    var clock = now;
    final pending = activity.copyWith(
      enrollBeginAt: now.add(const Duration(days: 2)),
      enrollEndAt: now.add(const Duration(days: 3)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              RankedActivityGrid(
                activities: [pending],
                now: () => clock,
                smartSort: false,
                onTap: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('2天0小时后开始报名'), findsOneWidget);
    for (final (at, label) in [
      (
        pending.enrollBeginAt!.subtract(const Duration(hours: 1)),
        '1小时0分钟后开始报名',
      ),
      (pending.enrollBeginAt!, '报名进行中'),
      (pending.enrollEndAt!.add(const Duration(seconds: 1)), '报名已结束'),
    ]) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      clock = at;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text(label), findsOneWidget);
      expect(find.text('2天0小时后开始报名'), findsNothing);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'every card variant shows a single opening unit with its reminder',
    (tester) async {
      for (final variant in ActivityCardVariant.values) {
        for (final (remaining, label) in [
          (const Duration(days: 1, hours: 1), '1天1小时'),
          (const Duration(hours: 23, minutes: 59), '23小时59分钟'),
          // >10 分钟时 formatDuration 只取整分钟（59分59秒 → 59分钟）。
          (const Duration(minutes: 59, seconds: 59), '59分钟'),
          (const Duration(seconds: 59), '0分59秒'),
        ]) {
          final pending = activity.copyWith(
            enrollBeginAt: now.add(remaining),
            enrollEndAt: now.add(const Duration(days: 2)),
            canEnroll: false,
          );
          await tester.pumpWidget(
            app(
              SizedBox(
                width: 320,
                child: ActivityCard(
                  activity: pending,
                  variant: variant,
                  now: () => now,
                ),
              ),
            ),
          );
          // 08 只有一枚倒计时徽章（formatDuration + '后开始报名'），
          // 24 小时边界不换文案，也没有「即将开始报名/报名待开启」。
          expect(find.text('$label后开始报名'), findsOneWidget);
          expect(
            tester
                .widgetList<ProtoActivityBadge>(find.byType(ProtoActivityBadge))
                .map((badge) => badge.text),
            ['$label后开始报名'],
          );
          expect(find.text('待开始'), findsNothing);
          expect(tester.takeException(), isNull);
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'registration reminder refreshes at both boundaries without interaction',
    (tester) async {
      var clock = now;
      final pending = activity.copyWith(
        enrollBeginAt: now.add(const Duration(hours: 24, milliseconds: 100)),
        enrollEndAt: now.add(const Duration(hours: 25)),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                RankedActivityGrid(
                  activities: [pending],
                  now: () => clock,
                  onTap: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      // 08 徽章文案在 24 小时边界处不换（都是「1天0小时后开始报名」），
      // 正式项目「报名待开启/即将开始报名」的两档区分只留在语义里。
      expect(find.text('1天0小时后开始报名'), findsOneWidget);
      clock = clock.add(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('待开始'), findsNothing);
      expect(find.text('1天0小时后开始报名'), findsOneWidget);
      clock = pending.enrollBeginAt!;
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('待开始'), findsNothing);
      expect(find.text('1天0小时后开始报名'), findsNothing);
      expect(find.text('报名进行中'), findsOneWidget);
      clock = pending.enrollEndAt!;
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('报名已结束'), findsNothing);
      expect(find.text('报名进行中'), findsOneWidget);
      expect(find.text('待开始'), findsNothing);
      clock = clock.add(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('报名已结束'), findsOneWidget);
      expect(find.text('报名进行中'), findsNothing);
      expect(find.text('待开始'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'card and skeleton survive widths thresholds themes and text scales',
    (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const widths = [
        320,
        360,
        390,
        430,
        599,
        600,
        768,
        959,
        960,
        1024,
        1280,
        1499,
        1500,
        1920,
        3840,
      ];
      const serverStatus = '服务器返回的较长活动状态文案（完整保留）';
      final long = activity.copyWith(
        title: List.filled(5, '超长校园活动标题').join(),
        organizer: List.filled(6, '学生社团管理中心').join(),
        location: '示例大学东校区活动中心多功能报告厅',
        participates: true,
      );
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        for (final scale in [1.0, 1.3, 2.0]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          for (final width in widths) {
            tester.view.physicalSize = Size(width.toDouble(), 800);
            await tester.pumpWidget(
              app(
                Column(
                  children: [
                    ActivityCardGrid(
                      itemCount: 9,
                      itemBuilder: (_, index) => ActivityCard(
                        activity: long.copyWith(
                          id: '$index',
                          status: index == 8 ? 8 : long.status,
                          statusName: switch (index) {
                            2 => serverStatus,
                            8 => '已完结',
                            _ => long.statusName,
                          },
                          participates: index >= 3 ? false : true,
                          enrollBeginAt: switch (index) {
                            3 => now.add(const Duration(minutes: 5)),
                            4 => now.add(const Duration(days: 1, hours: 1)),
                            5 => now.add(const Duration(seconds: 59)),
                            _ => long.enrollBeginAt,
                          },
                          enrollEndAt: switch (index) {
                            4 => now.add(const Duration(days: 2)),
                            6 => now.subtract(const Duration(milliseconds: 1)),
                            8 => now.subtract(const Duration(milliseconds: 1)),
                            _ => long.enrollEndAt,
                          },
                        ),
                        now: () => index >= 3
                            ? now
                            : [
                                now,
                                long.startsAt!,
                                long.endsAt!.add(
                                  const Duration(milliseconds: 1),
                                ),
                              ][index % 3],
                      ),
                    ),
                    const ActivityPlaceholder(itemCount: 2),
                  ],
                ),
                theme: theme,
              ),
            );
            await tester.pump();
            for (final (id, label) in [
              ('1', '待开始'),
              ('2', serverStatus),
              ('3', '5分00秒后开始报名'),
              ('4', '1天1小时后开始报名'),
              ('5', '0分59秒后开始报名'),
              ('6', '报名已结束'),
              ('7', '报名进行中'),
              ('8', '已完结'),
            ]) {
              expect(
                find.descendant(
                  of: find.byWidgetPredicate(
                    (widget) =>
                        widget is ActivityCard && widget.activity.id == id,
                  ),
                  matching: find.text(label),
                ),
                findsOneWidget,
              );
            }
            expect(
              find.bySemanticsLabel(RegExp(RegExp.escape(serverStatus))),
              findsOneWidget,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: 'width=$width scale=$scale theme=${theme.brightness}',
            );
          }
        }
      }
      for (final width in [
        for (var w = 320; w <= 1600; w += 40) w,
        for (var w = 1600; w >= 320; w -= 40) w,
      ]) {
        tester.view.physicalSize = Size(width.toDouble(), 800);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'continuous=$width');
      }
      final images = tester.widgetList<AppNetworkImage>(
        find.byType(AppNetworkImage),
      );
      final imageFinders = find.byType(AppNetworkImage).evaluate().toList();
      for (var i = 0; i < images.length; i++) {
        final size = tester.getSize(find.byWidget(imageFinders[i].widget));
        expect(images.elementAt(i).memCacheHeight, isNull);
        expect(images.elementAt(i).maxHeightDiskCache, isNull);
        expect(images.elementAt(i).memCacheWidth, size.width.round());
      }
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'full title semantic label is unique and keyboard activation works',
    (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      final a = activity.copyWith(title: List.filled(6, '完整活动标题').join());
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 320,
            child: ActivityCard(
              activity: a,
              now: () => now,
              onTap: () => taps++,
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel(RegExp(a.title)), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(taps, 2);
      handle.dispose();
    },
  );

  testWidgets(
    'calendar labels retain years and midnight without inventing dates',
    (tester) async {
      final a = activity.copyWith(
        startsAt: DateTime(2026, 12, 31, 23),
        endsAt: DateTime(2027, 1, 1, 1),
        enrollEndAt: DateTime(2026, 10, 18),
        labels: const [],
      );
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 390,
            child: ActivityCard(activity: a, now: () => now),
          ),
        ),
      );
      expect(find.text('2026年12月31日 23:00 — 2027年1月1日 01:00'), findsOneWidget);
      expect(find.text('10月18日 00:00 截止'), findsOneWidget);
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 390,
            child: ActivityCard(
              activity: a.copyWith(startsAt: null),
              now: () => now,
            ),
          ),
        ),
      );
      expect(find.textContaining('1970'), findsNothing);
      expect(find.text('时间待完善'), findsOneWidget);
    },
  );

  testWidgets('the absolute deadline is a badge above the activity time', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final a = activity.copyWith(
      enrollEndAt: DateTime(2026, 10, 18),
    );
    final label = find.text('10月18日 00:00 截止');
    final badge = find.ancestor(
      of: label,
      matching: find.byType(ProtoActivityBadge),
    );
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpWidget(
        app(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: ActivityCard(activity: a, now: () => now),
          ),
          theme: theme,
        ),
      );
      for (var width = 1280; width >= 320; width -= 40) {
        tester.view.physicalSize = Size(width.toDouble(), 800);
        await tester.pump();
        expect(label, findsOneWidget);
        final deadlineBadge = tester.widget<ProtoActivityBadge>(badge);
        expect(deadlineBadge.icon, ProtoBadgeIcon.clock);
        expect(deadlineBadge.tone, ProtoBadgeTone.soon);
        expect(
          tester.getBottomLeft(badge).dy,
          lessThan(tester.getTopLeft(find.byType(ActivityMetadataRow).first).dy),
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('one hundred real cards still build only visible rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              RankedActivityGrid(
                activities: [
                  for (var i = 0; i < 100; i++) activity.copyWith(id: '$i'),
                ],
                now: () => now,
                onTap: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(ActivityCard).evaluate().length, lessThan(100));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1000));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('body and opaque status badges are legible in both themes', (
    tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 390,
            child: ActivityCard(activity: activity, now: () => now),
          ),
          theme: theme,
        ),
      );
      final isDark = theme.brightness == Brightness.dark;
      // 徽章：文字色与底色按 tone 取（与 ProtoActivityBadge 的解析一致）。
      for (final badge in tester.widgetList<ProtoActivityBadge>(
        find.byType(ProtoActivityBadge),
      )) {
        final foreground = isDark ? badge.tone.darkText : badge.tone.text;
        final background = isDark ? badge.tone.darkFill : badge.tone.fill;
        final high = foreground.computeLuminance();
        final low = background.computeLuminance();
        final ratio = high > low
            ? (high + .05) / (low + .05)
            : (low + .05) / (high + .05);
        expect(background.a, 1);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} badge ${badge.text}',
        );
      }
      // 正文：背景是 Scaffold 底色（卡片本身不再有 Card 底）。
      final pageBackground = Theme.of(tester.element(find.byType(ActivityCard)))
          .scaffoldBackgroundColor;
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        final foreground = text.style?.color;
        if (foreground == null) continue;
        final inBadge = find
            .ancestor(
              of: find.byWidget(text),
              matching: find.byType(ProtoActivityBadge),
            )
            .evaluate()
            .isNotEmpty;
        if (inBadge) continue;
        final high = foreground.computeLuminance();
        final low = pageBackground.computeLuminance();
        final ratio = high > low
            ? (high + .05) / (low + .05)
            : (low + .05) / (high + .05);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason:
              '${theme.brightness} ${text.data ?? text.textSpan?.toPlainText()}',
        );
      }
    }
  });

  testWidgets(
    'all sorts share boundary updates while only smart sorting reorders',
    (tester) async {
      var clock = now;
      final a = activity.copyWith(
        id: 'first',
        title: '先到的活动',
        applicantsNumber: 0,
      );
      final b = activity.copyWith(id: 'second', title: '名额更少的活动');
      Future<void> pump(bool smart) => tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                RankedActivityGrid(
                  activities: [a, b],
                  smartSort: smart,
                  now: () => clock,
                  onTap: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      await pump(false);
      expect(
        tester
            .widgetList<ActivityCard>(find.byType(ActivityCard))
            .map((w) => w.activity.id),
        ['first', 'second'],
      );
      final labels = tester
          .widgetList<ActivityCard>(find.byType(ActivityCard))
          .map((w) => w.businessState!.presentation!.label)
          .toList();
      await pump(true);
      expect(
        tester
            .widgetList<ActivityCard>(find.byType(ActivityCard))
            .map((w) => w.activity.id),
        ['second', 'first'],
      );
      expect(
        tester
            .widgetList<ActivityCard>(find.byType(ActivityCard))
            .map((w) => w.businessState!.presentation!.label),
        labels,
      );
      await pump(false);
      clock = DateTime(2026, 10, 16, 18, 0, 0, 1);
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('待开始'), findsNWidgets(2));
      expect(find.text('报名 1180 人', findRichText: true), findsOneWidget);
      expect(find.text('报名 0 人', findRichText: true), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'card slot icon centers on text and track, with the primary color on the count',
    (tester) async {
      final icon = find.byWidgetPredicate(
        (widget) =>
            widget is ProtoIcon && widget.name == 'people' && widget.size == 15,
      );
      final label = find.text('剩余 20 人', findRichText: true);
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final tokens = theme.extension<ProtoTokens>()!;
        final track = find.byWidgetPredicate(
          (widget) =>
              widget is Container && widget.color == tokens.plazaProgressTrack,
        );
        for (final width in [320.0, 336.0, 390.0, 414.0, 390.0, 336.0, 320.0]) {
          await tester.pumpWidget(
            app(
              SizedBox(
                width: width,
                child: ActivityCard(activity: activity, now: () => now),
              ),
              theme: theme,
            ),
          );
          await tester.pumpAndSettle();
          final content = tester
              .getRect(label)
              .expandToInclude(tester.getRect(track));
          expect(tester.getCenter(icon).dy, closeTo(content.center.dy, 0.01));
          final text = find.ancestor(of: label, matching: find.byType(Text)).first;
          final span = tester.widget<Text>(text).textSpan! as TextSpan;
          expect(span.children![1].style!.color, theme.colorScheme.primary);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'card badges tick without rebuilding the parent and flip at both deadlines',
    (tester) async {
      final start = tester.binding.clock.now();
      DateTime clock() => now.add(tester.binding.clock.now().difference(start));
      final target = now.add(const Duration(minutes: 10, milliseconds: 350));
      final a = activity.copyWith(
        enrollBeginAt: target,
        enrollEndAt: target.add(const Duration(seconds: 3)),
      );
      await tester.pumpWidget(app(ActivityCard(activity: a, now: clock)));
      expect(find.text('10分钟后开始报名'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 349));
      expect(find.text('10分钟后开始报名'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('10分00秒后开始报名'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('9分59秒后开始报名'), findsOneWidget);
      await tester.pump(const Duration(minutes: 9, seconds: 59));
      expect(find.textContaining('后开始报名'), findsNothing);
      expect(find.text('报名进行中'), findsOneWidget);
      expect(find.text('0分03秒后截止'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0分02秒后截止'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining('后截止'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 3));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.textContaining('后截止'), findsNothing);
      expect(find.text('报名已结束'), findsOneWidget);
    },
  );
}
