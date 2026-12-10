import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/app/theme/app_motion.dart';
import 'package:fingertip_pie/app/theme/app_spacing.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/domain/activity_business_state.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_status_badge.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/capacity_indicator.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/registration_countdown.dart';
import 'package:fingertip_pie/core/image/app_network_image.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup_button.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_tag_list.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup/signup_action_bar.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup/signup_action_panel.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:fingertip_pie/shared/widgets/proto_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';

import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app(Widget child) => MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: Center(child: child)),
  );

  // 08 按钮都是 ProtoDetailButton（TextButton 底）：预报名是 Row 里的
  // 第一个，主按钮是最后一个（Row 顺序 [预报名，主按钮]）。
  Finder preRegButton() => find.byType(ProtoDetailButton).first;
  Finder primaryButton() => find.byType(ProtoDetailButton).last;

  // ProtoDetailButton 外包了一层 SizedBox，getSemantics 直接用它会拿到
  // 祖先节点——语义断言要取里面的 TextButton。
  Finder buttonSemantics(Finder button) =>
      find.descendant(of: button, matching: find.byType(TextButton));

  // U6 保留态：预报名收窄到固有宽度、不可点，主按钮 Expanded 占主要空间。
  void expectNarrowPreReg(WidgetTester tester) {
    final pre = tester.getRect(preRegButton());
    final primary = tester.getRect(primaryButton());
    expect(pre.center.dy, closeTo(primary.center.dy, 0.1));
    expect(pre.right, lessThan(primary.left));
    expect(pre.width, lessThan(primary.width));
  }

  // 用户 2026-11-20 22:49 的配置态排布：预报名宽、主按钮窄且禁用。
  void expectWidePreReg(WidgetTester tester) {
    final pre = tester.getRect(preRegButton());
    final primary = tester.getRect(primaryButton());
    expect(pre.center.dy, closeTo(primary.center.dy, 0.1));
    expect(pre.right, lessThan(primary.left));
    expect(pre.width, greaterThan(primary.width));
  }

  void expectMatchingSingleLineLabels(
    WidgetTester tester,
    String primaryLabel,
  ) {
    double fontSize(String label) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: label.length),
      );
      expect(boxes, isNotEmpty);
      expect(
        boxes.map((box) => box.top).toSet(),
        hasLength(1),
        reason:
            '$label ${paragraph.text.style} ${paragraph.textScaler} ${paragraph.size}',
      );
      for (final box in boxes) {
        expect(box.left, greaterThanOrEqualTo(-1));
        expect(box.right, lessThanOrEqualTo(paragraph.size.width + 1));
      }
      expect(paragraph.text.style!.fontSize, 13);
      return paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
    }

    expect(fontSize(primaryLabel), closeTo(fontSize('预报名'), 0.01));
  }

  testWidgets(
    'signup actions split and merge horizontally without restarting on countdown',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var configuring = false;
      var reduceMotion = false;
      late StateSetter change;
      final opens = tester.binding.clock.now().add(const Duration(seconds: 60));
      await tester.pumpWidget(
        app(
          Padding(
            padding: const EdgeInsets.all(AppSpacing.pageRegular),
            child: StatefulBuilder(
              builder: (context, setState) {
                change = setState;
                return MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(disableAnimations: reduceMotion),
                  child: SignupButton(
                    state: state(
                      action: configuring
                          ? ActivityAction.configureEnrollment
                          : ActivityAction.enroll,
                      label: '立即报名',
                      enabled: true,
                      remaining: 10,
                    ),
                    registrationOpensAt: opens,
                    now: () => tester.binding.clock.now(),
                    onPressed: () => fail('Layout must not submit'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fullWidth = tester.getSize(primaryButton()).width;
      change(() => configuring = true);
      await tester.pump();
      expect(tester.getSize(primaryButton()).width, fullWidth);
      await tester.pump(AppMotion.stateChange ~/ 2);
      final splittingWidth = tester.getSize(primaryButton()).width;
      expect(splittingWidth, lessThan(fullWidth));
      await tester.pump(AppMotion.stateChange);
      // 配置态（用户 2026-11-20 22:49）：预报名宽、主按钮窄且禁用，
      // 不再是各占一半。
      expectWidePreReg(tester);
      final narrowWidth = tester.getSize(primaryButton()).width;
      expect(splittingWidth, greaterThan(narrowWidth));
      final settled = tester.getRect(primaryButton());
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('立即报名(0分59秒)'), findsOneWidget);
      expect(tester.getRect(primaryButton()), settled);
      expectWidePreReg(tester);

      change(() => configuring = false);
      await tester.pump();
      await tester.pump(AppMotion.stateChange ~/ 2);
      final mergingWidth = tester.getSize(primaryButton()).width;
      expect(mergingWidth, greaterThan(narrowWidth));
      expect(mergingWidth, lessThan(fullWidth));
      await tester.pump(AppMotion.stateChange);
      expect(tester.getSize(primaryButton()).width, fullWidth);
      expect(find.text('预报名'), findsNothing);
      change(() {
        configuring = true;
        reduceMotion = true;
      });
      await tester.pump();
      expectWidePreReg(tester);
      expect(tester.getSize(primaryButton()).width, narrowWidth);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'signup countdown crosses one minute locally and never shows zero seconds',
    (tester) async {
      final start = tester.binding.clock.now();
      final opens = start.add(const Duration(seconds: 61));
      var builds = 0;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) {
              builds++;
              return SignupButton(
                state: state(
                  action: ActivityAction.configureEnrollment,
                  label: '预报名',
                  enabled: true,
                  remaining: 10,
                ),
                registrationOpensAt: opens,
                now: () => tester.binding.clock.now(),
                // 用户 2026-11-20 22:49：未开启时主按钮不可点，
                // 文案实时跟随开启倒计时（与详情页倒计时行同格式），
                // 不再是 U5 的手动尝试入口（本测试不点按钮）。
                onPressed: () {},
                onConfigure: () {},
              );
            },
          ),
        ),
      );
      // 61 秒即显示倒计时（格式与详情页倒计时行一致），不再只在
      // 最后一分钟才显示。
      expect(find.text('立即报名(1分01秒)'), findsOneWidget);
      expectMatchingSingleLineLabels(tester, '立即报名(1分01秒)');
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('立即报名(1分00秒)'), findsOneWidget);
      expectMatchingSingleLineLabels(tester, '立即报名(1分00秒)');
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('立即报名(1分00秒)'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 36500));
      expect(find.text('立即报名(0分23秒)'), findsOneWidget);
      expectMatchingSingleLineLabels(tester, '立即报名(0分23秒)');
      await tester.pump(const Duration(milliseconds: 22999));
      expect(find.text('立即报名(0分01秒)'), findsOneWidget);
      expectMatchingSingleLineLabels(tester, '立即报名(0分01秒)');
      expect(
        tester.widget<ProtoDetailButton>(primaryButton()).onPressed,
        isNull,
      );
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('立即报名(0分00秒)'), findsNothing);
      expect(find.text('立即报名'), findsOneWidget);
      expect(builds, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'automatic waiting button layout resizes: $brightness $scale',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final semantics = tester.ensureSemantics();
          final now = DateTime(2026, 10, 20, 12);
          final widget = MaterialApp(
            theme: brightness == Brightness.dark
                ? AppTheme.dark
                : AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
                padding: const EdgeInsets.only(bottom: 24),
              ),
              child: child!,
            ),
            home: Scaffold(
              bottomNavigationBar: SignupActionBar(
                state: state(
                  action: ActivityAction.configureEnrollment,
                  label: '预报名',
                  enabled: true,
                  remaining: 10,
                ),
                action: SignupButton(
                  state: state(
                    action: ActivityAction.configureEnrollment,
                    label: '预报名',
                    enabled: true,
                    remaining: 10,
                  ),
                  registrationOpensAt: now.add(const Duration(seconds: 60)),
                  now: () => now,
                  // 用户 2026-11-20 22:49：配置态主按钮不可点（倒计时文案），
                  // 传回调也不启用；断言据此取禁用态。
                  onPressed: () {},
                  onConfigure: () {},
                  onCancelAutomatic: () {},
                ),
              ),
            ),
          );
          for (final width in [
            320,
            390,
            600,
            840,
            1280,
            1920,
            for (var w = 320; w <= 1600; w += 40) w,
            for (var w = 1600; w >= 320; w -= 40) w,
          ]) {
            tester.view.physicalSize = Size(width.toDouble(), 844);
            await tester.pumpWidget(widget);
            await tester.pump();
            expect(find.text('立即报名(1分00秒)'), findsOneWidget);
            // 配置态（用户 2026-11-20 22:49）：预报名宽、主按钮窄且禁用。
            expectWidePreReg(tester);
            expectMatchingSingleLineLabels(tester, '立即报名(1分00秒)');
            // 用户 2026-11-20：脚上方「取消自动报名」文字链已整体删除
            // （脚上方文字加按钮全部去掉，提示信息走浮动提示卡片），
            // 配置态也不再显示；取消队列只走排队态脚按钮「取消预报名」。
            expect(find.text('取消自动报名'), findsNothing);
            expect(
              tester.widget<ProtoDetailButton>(primaryButton()).onPressed,
              isNull,
            );
            expect(
              tester
                  .getSemantics(buttonSemantics(primaryButton()))
                  .flagsCollection
                  .isEnabled,
              Tristate.isFalse,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: 'width=$width scale=$scale',
            );
            expect(
              tester.getRect(primaryButton()).bottom,
              lessThanOrEqualTo(820),
            );
          }
          semantics.dispose();
        },
        variant: TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.windows,
        }),
      );
    }
  }

  testWidgets('retained configuration disables a held press at opening', (
    tester,
  ) async {
    var configured = 0;
    var submitted = 0;
    var open = false;
    late StateSetter change;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) {
            change = setState;
            return SignupButton(
              state: state(
                action: open
                    ? ActivityAction.enroll
                    : ActivityAction.configureEnrollment,
                label: '立即报名',
                enabled: true,
                remaining: 10,
              ),
              onPressed: () => submitted++,
              onConfigure: () => configured++,
              retainConfiguration: true,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pointer = await tester.startGesture(
      tester.getCenter(find.text('预报名')),
    );
    change(() => open = true);
    await tester.pump();
    await pointer.up();
    await tester.pumpAndSettle();
    expect(configured, 0);
    expect(submitted, 0);
    expect(find.text('预报名'), findsOneWidget);
    await tester.tap(find.text('立即报名'));
    await tester.pumpAndSettle();
    expect(submitted, 1);
  });

  for (final brightness in Brightness.values) {
    for (final reduceMotion in [false, true]) {
      testWidgets(
        'retained configuration animates disabled color $brightness reduced=$reduceMotion',
        (tester) async {
          var open = false;
          late StateSetter change;
          final semantics = tester.ensureSemantics();
          await tester.pumpWidget(
            MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.dark
                  : AppTheme.light,
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    change = setState;
                    return MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(disableAnimations: reduceMotion),
                      child: SignupButton(
                        state: state(
                          action: open
                              ? ActivityAction.enroll
                              : ActivityAction.configureEnrollment,
                          label: '立即报名',
                          enabled: true,
                          remaining: 10,
                        ),
                        retainConfiguration: true,
                        onConfigure: () =>
                            fail('Disabled configuration must not run'),
                        onPressed: () => fail('Configuration must not submit'),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          Color? color() =>
              DefaultTextStyle.of(tester.element(find.text('预报名'))).style.color;
          final enabledColor = color();
          final before = tester.getRect(preRegButton());
          change(() => open = true);
          await tester.pump();
          expect(
            tester
                .widget<ProtoDetailButton>(preRegButton())
                .onPressed,
            isNull,
          );
          expect(
            tester
                .getSemantics(buttonSemantics(preRegButton()))
                .flagsCollection
                .isEnabled,
            Tristate.isFalse,
          );
          final firstColor = color();
          // 宽度动画在 reduceMotion 下为零时长（换态后立即收窄），
          // 颜色仍按 Material 200ms 过渡（AnimatedDefaultTextStyle
          // 不响应 disableAnimations），故首帧仍是启用色。
          final firstSize = tester.getRect(preRegButton()).size;
          await tester.tap(find.text('预报名'));
          await tester.pump(AppMotion.stateChange ~/ 2);
          final halfwayColor = color();
          await tester.pump(AppMotion.stateChange);
          final disabledColor = color();
          expect(disabledColor, isNot(enabledColor));
          if (reduceMotion) {
            expect(firstSize.width, lessThan(before.width));
          } else {
            expect(firstSize.width, before.width);
          }
          expect(firstColor, enabledColor);
          expect(halfwayColor, isNot(enabledColor));
          expect(halfwayColor, isNot(disabledColor));
          // U6：开启后预报名收窄到固有宽度、主按钮占主要空间，尺寸随宽度动画变化。
          final after = tester.getRect(preRegButton());
          expect(after.width, lessThan(before.width));
          expectNarrowPreReg(tester);
          expectMatchingSingleLineLabels(tester, '立即报名');
          semantics.dispose();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('entering open signup hides configuration even with a callback', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        SignupButton(
          state: state(
            action: ActivityAction.enroll,
            label: '立即报名',
            enabled: true,
            remaining: 10,
          ),
          onConfigure: () => fail('Open activity must not configure'),
          onPressed: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('预报名'), findsNothing);
    expect(find.text('立即报名'), findsOneWidget);
  });

  testWidgets('a held configuration press cannot turn into signup at opening', (
    tester,
  ) async {
    var configured = 0;
    var submitted = 0;
    var open = false;
    late StateSetter change;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) {
            change = setState;
            return SignupButton(
              state: state(
                action: open
                    ? ActivityAction.enroll
                    : ActivityAction.configureEnrollment,
                label: open ? '立即报名' : '预报名',
                enabled: true,
                remaining: 10,
              ),
              onPressed: () {
                if (open) {
                  submitted++;
                } else {
                  configured++;
                }
              },
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pointer = await tester.startGesture(
      tester.getCenter(find.text('预报名')),
    );
    change(() => open = true);
    await tester.pump();
    await pointer.up();
    await tester.pumpAndSettle();
    expect(configured, 0);
    expect(submitted, 0);
    expect(find.text('预报名'), findsNothing);
    await tester.tap(find.text('立即报名'));
    await tester.pumpAndSettle();
    expect(submitted, 1);
  });

  testWidgets(
    'keyboard focus transfers on opening and requires a fresh activation',
    (tester) async {
      var submitted = 0;
      var open = false;
      late StateSetter change;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) {
              change = setState;
              return SignupButton(
                state: state(
                  action: open
                      ? ActivityAction.enroll
                      : ActivityAction.configureEnrollment,
                  label: open ? '立即报名' : '预报名',
                  enabled: true,
                  remaining: 10,
                ),
                onPressed: () {
                  if (open) submitted++;
                },
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        tester
            .widget<ProtoDetailButton>(preRegButton())
            .focusNode!
            .hasFocus,
        isTrue,
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      change(() => open = true);
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(submitted, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(submitted, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(submitted, 2);
    },
  );

  testWidgets(
    'signup semantics expose two real buttons and remove hidden configuration',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          SignupButton(
            state: state(
              action: ActivityAction.configureEnrollment,
              label: '预报名',
              enabled: true,
              remaining: 10,
            ),
            onPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final primary = tester.getSemantics(buttonSemantics(primaryButton()));
      final pre = tester.getSemantics(buttonSemantics(preRegButton()));
      expect(primary.flagsCollection.isButton, isTrue);
      expect(primary.flagsCollection.isEnabled, isNot(Tristate.none));
      // 用户 2026-11-20 22:49：配置态主按钮不可点（倒计时文案），
      // 语义为禁用；「预报名」可点，语义为启用。
      expect(primary.flagsCollection.isEnabled, Tristate.isFalse);
      expect(pre.flagsCollection.isEnabled, Tristate.isTrue);
      await tester.pumpWidget(
        app(
          SignupButton(
            state: state(
              action: ActivityAction.enroll,
              label: '立即报名',
              enabled: true,
              remaining: 10,
            ),
            onPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProtoDetailButton), findsNWidgets(1));
      expect(
        tester
            .getSemantics(buttonSemantics(primaryButton()))
            .flagsCollection
            .isEnabled,
        Tristate.isTrue,
      );
      semantics.dispose();
    },
  );

  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'open signup layout scales and continuously resizes: $brightness $scale',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final key = GlobalKey();
          final widget = MaterialApp(
            theme: brightness == Brightness.dark
                ? AppTheme.dark
                : AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
                padding: const EdgeInsets.only(top: 24, bottom: 24),
                viewInsets: const EdgeInsets.only(bottom: 100),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: const SingleChildScrollView(child: Text('活动正文')),
              bottomNavigationBar: SignupActionBar(
                state: state(
                  action: ActivityAction.enroll,
                  label: '立即报名',
                  enabled: true,
                  remaining: 10,
                ),
                action: SignupButton(
                  key: key,
                  state: state(
                    action: ActivityAction.enroll,
                    label: '立即报名',
                    enabled: true,
                    remaining: 10,
                  ),
                  onPressed: () {},
                  onConfigure: () {},
                  retainConfiguration: true,
                ),
              ),
            ),
          );
          for (final width in [
            320,
            375,
            600,
            840,
            1280,
            1920,
            for (var size = 320; size <= 1600; size += 40) size,
            for (var size = 1600; size >= 320; size -= 40) size,
          ]) {
            tester.view.physicalSize = Size(
              width.toDouble(),
              width == 600 ? 375 : 720,
            );
            await tester.pumpWidget(widget);
            await tester.pump();
            expect(find.text('预报名'), findsOneWidget);
            expect(find.text('立即报名'), findsOneWidget);
            expectNarrowPreReg(tester);
            expectMatchingSingleLineLabels(tester, '立即报名');
            expect(
              tester.takeException(),
              isNull,
              reason: 'width=$width, scale=$scale, $brightness',
            );
            // 08 按钮固定 44 高（所有平台一致）。
            expect(tester.getSize(preRegButton()).height, 44);
            expect(
              tester.getRect(primaryButton()).bottom,
              lessThanOrEqualTo(tester.view.physicalSize.height - 24),
            );
          }
        },
        variant: TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.windows,
        }),
      );
    }
  }

  testWidgets('ActivityStatusBadge covers all semantic activity states', (
    tester,
  ) async {
    const types = ActivityStatusBadgeType.values;
    await tester.pumpWidget(
      app(
        Wrap(
          children: [for (final type in types) ActivityStatusBadge(type: type)],
        ),
      ),
    );

    for (final label in ['即将开始报名', '报名中', '已报名', '名额已满', '进行中', '已结束']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byType(AppBadge), findsNWidgets(types.length));
  });

  testWidgets('ActivityCard variants compose foundation components', (
    tester,
  ) async {
    final activity = Activity(
      id: 'activity',
      title: '校园活动',
      location: '活动中心',
      startsAt: DateTime(2026, 10, 1, 19),
      organizer: '学生会',
      category: '校园文化',
      totalNumber: 100,
      applicantsNumber: 80,
      labels: const ['完满教育'],
      statusName: '报名中',
    );

    for (final variant in ActivityCardVariant.values) {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: variant == ActivityCardVariant.compact ? 320 : 720,
            child: ActivityCard(activity: activity, variant: variant),
          ),
        ),
      );
      // 08 行式卡片：封面 + 徽章 + meta 行 + 容量行；不再用 AppCard/AppText/
      // AppBadge/ActivityTagList（组织者与标签只留语义）。
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(AppText), findsNothing);
      expect(find.byType(AppBadge), findsNothing);
      expect(find.byType(ActivityTagList), findsNothing);
      expect(find.byType(AppNetworkImage), findsOneWidget);
      expect(find.byType(ProtoIcon), findsWidgets);
      expect(find.text('校园活动'), findsOneWidget);
      expect(find.text('活动中心'), findsOneWidget);
      expect(find.text('学生会'), findsNothing);
      expect(find.text('完满教育'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('RegistrationCountdown updates without rebuilding its parent', (
    tester,
  ) async {
    var parentBuilds = 0;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) {
            parentBuilds++;
            return RegistrationCountdown(
              target: DateTime.now().add(const Duration(minutes: 2)),
              phase: RegistrationCountdownPhase.beforeRegistration,
            );
          },
        ),
      ),
    );
    final initialBuilds = parentBuilds;
    expect(find.textContaining('距报名开启剩余'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(parentBuilds, initialBuilds);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('CapacityIndicator exposes normal warning and full states', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CapacityIndicator(current: 20, total: 100),
            CapacityIndicator(
              current: 95,
              total: 100,
              warningLevel: SlotWarningLevel.tight,
            ),
            CapacityIndicator(current: 100, total: 100),
          ],
        ),
      ),
    );

    // 08 名额条：「已报名 X / Y 人」+ RichText「剩余 N 人」（数字 15px 加粗），
    // 不再有「报名人数：X / Y」「剩余 N」「已满」三段文案。
    expect(find.text('已报名 20 / 100 人'), findsOneWidget);
    expect(find.text('已报名 95 / 100 人'), findsOneWidget);
    expect(find.text('已报名 100 / 100 人'), findsOneWidget);
    Finder remainingRichText(String plain) => find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText() == plain,
    );
    expect(remainingRichText('剩余 80 人'), findsOneWidget);
    expect(remainingRichText('剩余 5 人'), findsOneWidget);
    expect(remainingRichText('剩余 0 人'), findsOneWidget);
    expect(find.text('已满'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(3));
  });

  testWidgets('capacity keeps overflow counts and degrades unknown counts', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CapacityIndicator(current: 12, total: 10),
            CapacityIndicator(current: -1, total: 0),
            CapacityIndicator(current: 0, total: null, inline: true),
          ],
        ),
      ),
    );
    // current > total 时 remaining 为 null（不按 0 算），08 文案是「剩余待确认」。
    expect(find.text('已报名 12 / 10 人'), findsOneWidget);
    expect(find.text('已满'), findsNothing);
    expect(find.text('报名0人'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      1,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'list tags fit one line with accurate overflow while detail still wraps',
    (tester) async {
      const tags = [
        ActivityTag(' ', ActivityTagType.education),
        ActivityTag('体育运动', ActivityTagType.category),
        ActivityTag('体育运动', ActivityTagType.category),
        ActivityTag('校园文化', ActivityTagType.education),
        ActivityTag('志愿服务', ActivityTagType.education),
        ActivityTag('讲座', ActivityTagType.education),
        ActivityTag('竞赛', ActivityTagType.education),
        ActivityTag('养成教育', ActivityTagType.education),
      ];
      for (final width in [600.0, 360.0, 150.0, 50.0, 0.0, 150.0, 600.0]) {
        await tester.pumpWidget(
          app(
            SizedBox(
              width: width,
              child: ActivityTagList(
                tags: tags,
                maxVisible: tags.length,
                singleLine: true,
              ),
            ),
          ),
        );
        final badges = tester
            .widgetList<AppBadge>(find.byType(AppBadge))
            .toList();
        final visible = badges
            .where((badge) => !badge.label.startsWith('+'))
            .length;
        if (visible < 6) {
          expect(badges.last.label, '+${6 - visible}');
        } else {
          expect(visible, 6);
          expect(badges.last.label, '养成教育');
        }
        if (width >= 360) expect(visible, greaterThan(2));
        if (width >= 600) expect(visible, 6);
        final heights = tester.getSize(find.byType(ActivityTagList));
        expect(heights.height, lessThan(40));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(
        app(const SizedBox(width: 180, child: ActivityTagList(tags: tags))),
      );
      expect(find.byType(AppChip), findsNWidgets(4));
      expect(find.text('+3'), findsOneWidget);
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 600,
            child: ActivityTagList(tags: tags, maxVisible: 2, singleLine: true),
          ),
        ),
      );
      expect(find.byType(AppBadge), findsNWidgets(3));
      expect(find.text('+4'), findsOneWidget);
    },
  );

  testWidgets('single line tags use all space before reserving overflow', (
    tester,
  ) async {
    const tags = [
      ActivityTag('校园文化', ActivityTagType.category),
      ActivityTag('i', ActivityTagType.education),
    ];
    Future<void> pump(double width) => tester.pumpWidget(
      app(
        SizedBox(
          width: width,
          child: const ActivityTagList(tags: tags, singleLine: true),
        ),
      ),
    );
    await pump(600);
    final badges = find.byType(AppBadge);
    final exactWidth =
        tester.getSize(badges.at(0)).width +
        tester.getSize(badges.at(1)).width +
        AppSpacing.space1;
    await pump(exactWidth);
    expect(find.text('校园文化'), findsOneWidget);
    expect(find.text('i'), findsOneWidget);
    expect(find.text('+2'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long first tag folds into a double digit hidden count', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 100,
          child: ActivityTagList(
            tags: [
              ActivityTag('校园文化' * 20, ActivityTagType.category),
              for (var i = 0; i < 11; i++)
                ActivityTag('标签$i', ActivityTagType.education),
            ],
            maxVisible: 12,
            singleLine: true,
          ),
        ),
      ),
    );
    expect(find.byType(AppBadge), findsOneWidget);
    expect(find.text('+12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'compact opening countdown uses one unit and hides expired labels',
    (tester) async {
      final now = DateTime(2026, 10, 16, 16);
      for (final row in [
        (const Duration(microseconds: 1), '1秒'),
        (const Duration(seconds: 59), '59秒'),
        (const Duration(seconds: 59, milliseconds: 999), '59秒'),
        (const Duration(minutes: 1), '1分'),
        (const Duration(minutes: 10, seconds: 1), '10分'),
        (const Duration(minutes: 59, seconds: 59), '59分'),
        (const Duration(hours: 1), '1小时'),
        (const Duration(hours: 23, minutes: 59), '23小时'),
        (const Duration(days: 1), '1天'),
        (const Duration(days: 1, hours: 23), '1天'),
        (const Duration(days: 2), '2天'),
      ]) {
        await tester.pumpWidget(
          app(
            RegistrationCountdown(
              target: now.add(row.$1),
              phase: RegistrationCountdownPhase.beforeRegistration,
              compact: true,
              now: () => now,
            ),
          ),
        );
        expect(find.text('${row.$2}后可报名'), findsOneWidget);
      }
      for (final target in [now, now.subtract(const Duration(seconds: 1))]) {
        await tester.pumpWidget(
          app(
            RegistrationCountdown(
              target: target,
              phase: RegistrationCountdownPhase.beforeRegistration,
              compact: true,
              now: () => now,
            ),
          ),
        );
        expect(find.textContaining('后可报名'), findsNothing);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('opening countdown changes units at their time boundaries', (
    tester,
  ) async {
    final start = DateTime(2026, 10, 26, 12);
    for (final (duration, before, after) in [
      (const Duration(days: 1), '1天', '23小时'),
      (const Duration(hours: 1), '1小时', '59分'),
      (const Duration(minutes: 1), '1分', '59秒'),
      (const Duration(seconds: 1), '1秒', null),
    ]) {
      var clock = start;
      var parentBuilds = 0;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (_) {
              parentBuilds++;
              return RegistrationCountdown(
                target: start.add(duration),
                phase: RegistrationCountdownPhase.beforeRegistration,
                compact: true,
                now: () => clock,
              );
            },
          ),
        ),
      );
      expect(find.text('$before后可报名'), findsOneWidget);
      final initialBuilds = parentBuilds;
      clock = clock.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      if (after == null) {
        expect(find.textContaining('后可报名'), findsNothing);
      } else {
        expect(find.text('$after后可报名'), findsOneWidget);
      }
      expect(parentBuilds, initialBuilds);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('detail and closing countdowns retain their existing format', (
    tester,
  ) async {
    final now = DateTime(2026, 10, 26, 12);
    for (final compact in [false, true]) {
      for (final phase in RegistrationCountdownPhase.values) {
        if (compact && phase == RegistrationCountdownPhase.beforeRegistration) {
          continue;
        }
        await tester.pumpWidget(
          app(
            RegistrationCountdown(
              target: now.add(const Duration(hours: 2, minutes: 30)),
              phase: phase,
              compact: compact,
              now: () => now,
            ),
          ),
        );
        expect(find.textContaining('2小时30分钟'), findsOneWidget);
        if (compact) {
          expect(find.text('2小时30分钟后截止'), findsOneWidget);
        }
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('opening countdown refreshes elapsed time on foreground resume', (
    tester,
  ) async {
    var clock = DateTime(2026, 10, 26, 12);
    final target = clock.add(const Duration(days: 2));
    await tester.pumpWidget(
      app(
        RegistrationCountdown(
          target: target,
          phase: RegistrationCountdownPhase.beforeRegistration,
          compact: true,
          now: () => clock,
        ),
      ),
    );
    expect(find.text('2天后可报名'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    clock = target.subtract(const Duration(seconds: 59));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('59秒后可报名'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    clock = target.add(const Duration(seconds: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.textContaining('后可报名'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('SignupButton follows evaluated action and full state', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        SignupButton(
          state: state(
            action: ActivityAction.enroll,
            label: '立即报名',
            enabled: true,
            remaining: 3,
          ),
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('立即报名'));
    expect(taps, 1);

    await tester.pumpWidget(
      app(
        SignupButton(
          state: state(
            action: ActivityAction.enroll,
            label: '立即报名',
            enabled: true,
            remaining: 0,
          ),
          onPressed: () => taps++,
        ),
      ),
    );
    expect(find.text('名额已满'), findsOneWidget);
    await tester.tap(find.text('名额已满'));
    expect(taps, 1);

    await tester.pumpWidget(
      app(
        SignupButton(
          state: state(
            action: ActivityAction.configureEnrollment,
            label: '提前配置报名',
            enabled: true,
            remaining: 0,
          ),
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('预报名'), findsOneWidget);
    // 用户 2026-11-20 22:49：配置态主按钮不可点（倒计时文案），
    // 只有「预报名」可点；点「预报名」走 onPressed 回调。
    expect(
      tester.widget<ProtoDetailButton>(primaryButton()).onPressed,
      isNull,
    );
    expect(
      tester.widget<ProtoDetailButton>(preRegButton()).onPressed,
      isNotNull,
    );
    await tester.tap(find.text('预报名'));
    expect(taps, 2);
  });

  testWidgets('signup action surfaces reuse signup states and loading', (
    tester,
  ) async {
    final signupState = state(
      action: ActivityAction.enroll,
      label: '立即报名',
      enabled: true,
      remaining: 3,
    );
    await tester.pumpWidget(
      app(SignupActionBar(state: signupState, loading: true)),
    );
    // 08 底部栏不用 SafeArea（padding.bottom 已含安全区），只断言栏与按钮本体。
    expect(find.byType(SignupActionBar), findsOneWidget);
    expect(find.byType(SignupButton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final cancelState = state(
      action: ActivityAction.cancelEnrollment,
      label: '取消报名',
      enabled: true,
      remaining: 3,
      isRegistered: true,
    );
    await tester.pumpWidget(app(SignupActionPanel(state: cancelState)));
    expect(find.text('报名操作'), findsOneWidget);
    expect(find.text('取消报名'), findsOneWidget);
    expect(find.byType(SignupButton), findsOneWidget);
  });
}

ActivityBusinessState state({
  required ActivityAction action,
  required String label,
  required bool enabled,
  required int remaining,
  bool isRegistered = false,
}) => ActivityBusinessState(
  activityStatus: ActivityStatus.pending,
  activityTimeState: ActivityTimeState.upcoming,
  registrationTimeState: RegistrationTimeState.open,
  enrollmentStatus: EnrollmentStatus.notRegistered,
  cancelEnrollmentState: CancelEnrollmentState.notRegistered,
  action: action,
  actionLabel: label,
  actionEnabled: enabled,
  remainingSlots: remaining,
  isRegistered: isRegistered,
  rankingPriority: ActivityRankingPriority.open,
  slotWarningLevel: SlotWarningLevel.available,
);
