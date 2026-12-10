import 'dart:async';

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_metadata.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_type.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_detail_requests.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_queue_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/capacity_indicator.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup_button.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup/signup_action_bar.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup/signup_action_panel.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/stub_adapter.dart';
import 'support/memory_registration_preferences.dart';

void main() {
  final snapshot = ActivityDetailSnapshot(
    activity: Activity(
      id: '41032',
      title: '用于验证活动详情响应式布局的长标题活动',
      location: '示例大学东校区游泳馆旁主干道',
      startsAt: DateTime(2099, 9, 26, 10),
      endsAt: DateTime(2099, 9, 26, 12),
      enrollBeginAt: DateTime(2099, 9, 20, 10),
      enrollEndAt: DateTime(2099, 9, 26, 9),
      status: 4,
      statusName: '待开始',
      plate: 1,
      description:
          '联系电话：13800138000\nQQ群：123456789\n'
          '官网：https://example.com。\n邮箱：test@example.com',
      category: '志愿者服务活动',
      levelName: '校级',
      activityCode: 'ACT-41032',
      scope: 1,
      underOrganizer: '名称很长的青年志愿者协会',
      coOrganizer: '  学生社团管理中心,\n\t青年  志愿者协会，  ',
      channel: '123456789',
      mainOrganizers: const ['学校团委'],
      teachers: const ['指导教师甲', '指导教师乙'],
      enrollmentScopes: const ['信息安全学院', '智能工程学院'],
      organizers: const [
        ActivityContact(name: '活动负责人', phoneNumber: '13800138000'),
      ],
      enrollmentRules: const [
        ActivityRoleRule(
          role: 2,
          roleName: '参加者',
          type: 1,
          typeName: '个人',
          totalNumber: 100,
        ),
      ],
      scoreRules: const [
        ActivityRoleRule(role: 2, roleName: '参加者', score: 3),
        ActivityRoleRule(role: 3, roleName: '观摩者', score: 2),
      ],
      totalNumber: 100,
      applicantsNumber: 68,
      siteRegistrationEnabled: 1,
      signInCount: 2,
      qrCodeType: 1,
      signInHidden: 0,
      checkOutType: 1,
      signOuted: 0,
      cancellationEnabled: 1,
      cancellationReviewRequired: 0,
      cancellationTimeLimitHours: 2,
      habitEducation: 1,
      participationType: 2,
    ),
    enrollment: const EnrollmentInfo(
      statusName: '未报名',
      isEnroll: false,
      isEnrollNotes: '报名尚未开始',
    ),
  );

  for (final (
        label,
        registrationStart,
        registrationEnd,
        activityStart,
        activityEnd,
      )
      in [
        ('报名未开启', 1, 2, 3, 4),
        ('报名进行中', -1, 2, 3, 4),
        ('活动待开始', -2, -1, 3, 4),
        ('活动进行中', -3, 1, -1, 1),
        ('活动已结束', -4, -3, -2, -1),
      ]) {
    for (final registered in [true, false]) {
      testWidgets('detail chip order for $label, registered=$registered', (
        tester,
      ) async {
        final now = DateTime(2099, 9, 25);
        DateTime at(int hours) => now.add(Duration(hours: hours));
        final detail = ActivityDetailSnapshot(
          activity: snapshot.activity.copyWith(
            category: '书院B类',
            status: label == '活动进行中' ? 5 : 4,
            startsAt: at(activityStart),
            endsAt: at(activityEnd),
            enrollBeginAt: at(registrationStart),
            enrollEndAt: at(registrationEnd),
          ),
          enrollment: EnrollmentInfo(
            status: registered ? 1 : '',
            isEnroll: true,
          ),
        );
        final theme = registered ? AppTheme.dark : AppTheme.light;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activityDetailSnapshotProvider.overrideWith(
                (ref, id) async => detail,
              ),
              activityRegistrationNowProvider.overrideWithValue(() => now),
              activityEnrollmentAvailabilityProvider.overrideWithBuild(
                (_, _) async => const EnrollmentTypeInfo(),
              ),
              currentUserProvider.overrideWith(_EmptyCurrentUser.new),
            ],
            child: MaterialApp(
              theme: theme,
              home: const ActivityDetailPage(id: '41032'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final chips = find.byType(ProtoDetailChip);
        expect(
          tester.widgetList<ProtoDetailChip>(chips).map((chip) => chip.label),
          ['书院B类', if (label != '报名未开启') registered ? '已报名' : '未报名', label],
        );
        final categoryChip = chips.first;
        final container = tester.widget<Container>(
          find.descendant(of: categoryChip, matching: find.byType(Container)),
        );
        final labelText = tester.widget<Text>(
          find.descendant(of: categoryChip, matching: find.text('书院B类')),
        );
        expect(
          (container.decoration as BoxDecoration).color,
          theme.colorScheme.primaryContainer,
        );
        expect(labelText.style?.color, theme.colorScheme.onPrimaryContainer);
      });
    }
  }

  testWidgets('signup explains when the current profile is unavailable', (
    tester,
  ) async {
    final profile = Completer<UserModel?>();
    final detail = ActivityDetailSnapshot(
      activity: snapshot.activity,
      enrollment: const EnrollmentInfo(isEnroll: true),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith((_, _) async => detail),
          activityRegistrationNowProvider.overrideWithValue(
            () => DateTime(2099, 9, 25),
          ),
          activityEnrollmentAvailabilityProvider.overrideWithBuild(
            (_, _) async => const EnrollmentTypeInfo(),
          ),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'profile-owner',
              littleOpenId: '',
              jwtToken: 'test-token',
            ),
          ),
          currentUserProvider.overrideWithBuild((_, _) => profile.future),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ActivityDetailPage(id: '41032'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final signup = find.text('立即报名');
    expect(signup, findsOneWidget);
    await tester.tap(signup);
    await tester.pump();
    expect(find.text('正在加载个人资料，请稍后再试。'), findsOneWidget);
    profile.complete(null);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(signup);
    await tester.pump();
    expect(find.text('个人资料暂不可用，请在「我的」刷新后再试。'), findsOneWidget);
    expect(find.text('正在校验报名信息'), findsNothing);
  });

  testWidgets(
    'visible quick links reach each section before its first scroll',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 820);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityDetailSnapshotProvider.overrideWith(
              (ref, id) async => snapshot,
            ),
            currentUserProvider.overrideWith(_EmptyCurrentUser.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ActivityDetailPage(id: '41032'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final (label, destination) in [
        ('组织', '组织与反馈'),
        ('规则', '规则与说明'),
        ('内容', '活动简介'),
        ('报名', '报名与名额'),
      ]) {
        final button = find.text(label);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        final top = tester.getTopLeft(find.text(destination)).dy;
        expect(top, inInclusiveRange(45, 600), reason: label);
      }
      expect(find.text('学生社团管理中心、青年 志愿者协会'), findsOneWidget);
      expect(find.text('当前能否取消仍需按报名状态和服务端结果判断。'), findsNothing);
    },
  );

  testWidgets(
    'detail aligns short values and preserves long values on resize',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 4000);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      const longLocation = '示例大学东校区非常长的完整活动场地名称以及楼层和入口说明';
      final detail = ActivityDetailSnapshot(
        activity: snapshot.activity.copyWith(location: longLocation),
        enrollment: snapshot.enrollment,
      );
      var scale = 1.0;
      late StateSetter rebuild;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityDetailSnapshotProvider.overrideWith(
              (ref, id) async => detail,
            ),
            currentUserProvider.overrideWith(_EmptyCurrentUser.new),
          ],
          child: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return MaterialApp(
                theme: AppTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: const ActivityDetailPage(id: '41032'),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final label = find.text('签到次数');
      final value = find.text('2 次');
      expect(tester.getRect(label).overlaps(tester.getRect(value)), isFalse);
      expect(
        (tester.getCenter(label).dy - tester.getCenter(value).dy).abs(),
        lessThan(8),
      );
      // The quick-info row keeps the 60px label on the first line while the
      // long value wraps inside its own column (08 layout: plain Text,
      // not SelectableText, and no separate line under the label).
      expect(find.text(longLocation), findsOneWidget);
      final locationValue = tester.getRect(find.text(longLocation));
      final locationLabel = tester.getRect(find.text('活动地点'));
      expect(locationValue.height, greaterThan(locationLabel.height));
      expect((locationValue.top - locationLabel.top).abs(), lessThan(8));
      // 反馈渠道 is a section in the new layout (title above the body),
      // not a key/value row: the channel body sits directly below its title.
      expect(
        tester.getTopLeft(find.text('123456789', findRichText: true)).dy,
        greaterThan(tester.getBottomLeft(find.text('反馈渠道')).dy),
      );
      expect(
        tester.getTopLeft(find.text('123456789', findRichText: true)).dy -
            tester.getBottomLeft(find.text('反馈渠道')).dy,
        lessThan(16),
      );
      for (final textScale in [1.0, 1.3, 2.0]) {
        rebuild(() => scale = textScale);
        final widths = [
          for (var width = 320.0; width <= 1600; width += 40) width,
        ];
        for (final width in [...widths, ...widths.reversed]) {
          tester.view.physicalSize = Size(width, 4000);
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$width / $textScale');
        }
      }
      tester.view.physicalSize = const Size(320, 4000);
      await tester.pump();
      // 08 阅读行是 88px 键列 + Expanded 值列（.dt-acc-body .dt-row，
      // align-items:baseline）：320px + 2.0 字号下键在 88px 内换两行，
      // 值仍在首行，首行顶对齐；旧布局的值在键下方，不再适用。
      final cancelReviewLabel = tester.getRect(find.text('取消报名审核'));
      final cancelReviewValue = tester.getRect(find.text('不需要审核'));
      expect(
        (cancelReviewValue.top - cancelReviewLabel.top).abs(),
        lessThan(1),
      );
      expect(cancelReviewLabel.height, greaterThan(cancelReviewValue.height));
    },
  );

  testWidgets('score rules fit compactly and wrap long roles', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 4000);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const longRole = '需要完整显示的很长活动角色名称';
    final detail = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(
        scoreRules: const [
          ActivityRoleRule(roleName: '参加者', score: 3),
          ActivityRoleRule(roleName: '观摩者', score: 2),
          ActivityRoleRule(roleName: '组织者', score: 1),
          ActivityRoleRule(roleName: longRole, score: 4),
        ],
      ),
      enrollment: snapshot.enrollment,
    );
    var scale = 1.0;
    late StateSetter rebuild;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => detail,
          ),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return MaterialApp(
              theme: AppTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const ActivityDetailPage(id: '41032'),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final first = tester.getRect(find.text('参加者 3 分', findRichText: true));
    final second = tester.getRect(find.text('观摩者 2 分', findRichText: true));
    final third = tester.getRect(find.text('组织者 1 分', findRichText: true));
    // The section title sits above the chip row (not beside it): the first
    // chip starts just below the title.
    expect(
      first.top - tester.getBottomLeft(find.text('获分规则')).dy,
      lessThan(17),
    );
    expect(first.top, greaterThan(tester.getTopLeft(find.text('获分规则')).dy));
    expect(first.top, second.top);
    expect(first.right, lessThan(second.left));
    expect(third.top, greaterThanOrEqualTo(second.top));
    expect(
      tester.getTopLeft(find.text('$longRole 4 分', findRichText: true)).dy,
      greaterThan(first.top),
    );
    tester.view.physicalSize = const Size(320, 4000);
    await tester.pumpAndSettle();
    // Same stacked placement at 320px: the first chip sits just below the
    // section title, not beside it.
    final narrowFirst = tester.getRect(
      find.text('参加者 3 分', findRichText: true),
    );
    expect(
      narrowFirst.top - tester.getBottomLeft(find.text('获分规则')).dy,
      lessThan(17),
    );
    rebuild(() => scale = 2.0);
    await tester.pumpAndSettle();
    expect(find.text('$longRole 4 分', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets(
      'detail keeps server status across business phases at $width',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 1000);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final now = DateTime(2026, 10, 24, 12);
        for (final (status, name, registered) in [
          (4, '待开始', false),
          (4, '待开始', true),
          (5, '进行中', false),
          (6, '完结审核中', false),
          (8, '已完结', false),
          (4, '服务器扩展的活动状态', false),
          (8, null, false),
          (7, '未知代码但有文案', false),
        ]) {
          final activity = snapshot.activity.copyWith(
            status: status,
            statusName: name,
            startsAt: now.add(Duration(hours: status == 5 ? -2 : 24)),
            endsAt: now.add(Duration(hours: status == 5 ? -1 : 26)),
            enrollBeginAt: now.subtract(const Duration(hours: 3)),
            enrollEndAt: now.add(Duration(hours: registered ? -1 : 1)),
            cancellationEnabled: 0,
          );
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authProvider.overrideWithBuild(
                  (_, _) async => const AuthSession(
                    openId: 'status-owner',
                    littleOpenId: '',
                    jwtToken: 'status-token',
                  ),
                ),
                activityRegistrationNowProvider.overrideWithValue(() => now),
                activityDetailSnapshotProvider.overrideWith(
                  (ref, id) async => ActivityDetailSnapshot(
                    activity: activity,
                    enrollment: EnrollmentInfo(
                      status: registered ? 2 : null,
                      statusName: registered ? '报名通过' : '未报名',
                      isEnroll: !registered,
                    ),
                  ),
                ),
                activityEnrollmentAvailabilityProvider.overrideWithBuild(
                  (_, _) async => const EnrollmentTypeInfo(),
                ),
                currentUserProvider.overrideWith(_EmptyCurrentUser.new),
              ],
              child: MaterialApp(
                theme: AppTheme.light,
                home: const ActivityDetailPage(id: '41032'),
              ),
            ),
          );
          await tester.pumpAndSettle();
          // The 08 overview shows no server status-name chip: the stage
          // chip is phase-derived (upcoming/in-progress/ended). The server
          // statusName is preserved in the snapshot but not rendered as a
          // chip; assert the phase mapping instead.
          // The stage chip is phase-derived from status + times, not from
          // the status code alone: this test's status-5 activity already
          // ended (endsAt is in the past), so it maps to ended like 8.
          final stageLabel = switch (status) {
            5 || 8 => '活动已结束',
            _ when registered => '活动待开始',
            4 => '报名进行中',
            _ => '活动状态待确认',
          };
          expect(find.byType(ProtoDetailChip), findsNWidgets(3));
          expect(
            tester
                .widget<ProtoDetailChip>(find.byType(ProtoDetailChip).last)
                .label,
            stageLabel,
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.windows,
      }),
    );
  }

  for (final width in [390.0, 1280.0]) {
    for (final entry in ['before', 'open', 'delayed']) {
      testWidgets(
        'pre-registration follows page entry $entry at width $width',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 1000);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final opens = DateTime(2026, 10, 21, 12);
          var now = entry == 'open'
              ? opens
              : opens.subtract(const Duration(seconds: 2));
          var id = '41032';
          var loads = 0;
          var failRefresh = false;
          final firstLoad = Completer<void>();
          late StateSetter change;
          final container = ProviderContainer(
            overrides: [
              authProvider.overrideWithBuild(
                (_, _) async => const AuthSession(
                  openId: 'entry-owner',
                  littleOpenId: 'little',
                  jwtToken: 'token',
                ),
              ),
              activityRegistrationNowProvider.overrideWithValue(() => now),
              currentUserProvider.overrideWith(_TestCurrentUser.new),
              activityEnrollmentAvailabilityProvider.overrideWithBuild(
                (ref, id) async => const EnrollmentTypeInfo(),
              ),
              activityDetailSnapshotProvider.overrideWith((
                ref,
                activityId,
              ) async {
                loads++;
                if (entry == 'delayed' && loads == 1) await firstLoad.future;
                if (failRefresh) throw const ApiException('刷新失败');
                return ActivityDetailSnapshot(
                  activity: snapshot.activity.copyWith(
                    id: activityId,
                    startsAt: opens.add(const Duration(days: 1)),
                    endsAt: opens.add(const Duration(days: 1, hours: 2)),
                    enrollBeginAt: opens,
                    enrollEndAt: opens.add(const Duration(hours: 1)),
                  ),
                  enrollment: const EnrollmentInfo(
                    isEnroll: false,
                    statusName: '未报名',
                  ),
                );
              }),
            ],
          );
          addTearDown(container.dispose);
          await container.read(authProvider.future);
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                home: StatefulBuilder(
                  builder: (context, setState) {
                    change = setState;
                    return ActivityDetailPage(id: id);
                  },
                ),
              ),
            ),
          );
          if (entry == 'delayed') {
            await tester.pump();
            now = opens;
            await tester.pump(const Duration(seconds: 2));
            firstLoad.complete();
          }
          await tester.pumpAndSettle();
          if (entry == 'before') {
            expect(
              tester
                  .widget<TextButton>(
                    find.descendant(
                      of: find.byType(ProtoDetailButton).first,
                      matching: find.byType(TextButton),
                    ),
                  )
                  .onPressed,
              isNotNull,
            );
            now = opens;
            await tester.pump(const Duration(seconds: 2));
            await tester.pumpAndSettle();
          }
          void expectEntry() {
            expect(
              find.text('预报名'),
              entry == 'open' ? findsNothing : findsOneWidget,
            );
            if (entry != 'open') {
              expect(
                tester
                    .widget<TextButton>(
                      find.descendant(
                        of: find.byType(ProtoDetailButton).first,
                        matching: find.byType(TextButton),
                      ),
                    )
                    .onPressed,
                isNull,
              );
            }
            expect(find.text('立即报名'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }

          expectEntry();
          expect(loads, 1); // Opening only changes local state.
          if (entry == 'before') {
            for (final resizedWidth in [
              for (var w = 320; w <= 1600; w += 40) w,
              for (var w = 1600; w >= 320; w -= 40) w,
            ]) {
              tester.view.physicalSize = Size(resizedWidth.toDouble(), 1000);
              await tester.pumpAndSettle();
              expectEntry();
            }
          }
          failRefresh = true;
          container.invalidate(activityDetailSnapshotProvider(id));
          await tester.pumpAndSettle();
          expectEntry();
          failRefresh = false;
          container.invalidate(activityDetailSnapshotProvider(id));
          await tester.pumpAndSettle();
          expectEntry();
          change(() => id = '41033');
          await tester.pumpAndSettle();
          expect(find.text('预报名'), findsNothing);
          expect(find.text('立即报名'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final size in const [
    Size(320, 640),
    Size(390, 844),
    Size(700, 720),
    Size(1024, 768),
    Size(1440, 900),
  ]) {
    testWidgets('activity detail reflows without overflow at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityDetailSnapshotProvider.overrideWith(
              (ref, id) async => snapshot,
            ),
            currentUserProvider.overrideWith(_EmptyCurrentUser.new),
          ],
          child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
        ),
      );
      await tester.pumpAndSettle();

      // The capacity bar lives in the overview at the top: assert it before
      // scrolling, because the ListView drops off-screen children from the
      // tree once they leave the cache extent.
      expect(find.byType(CapacityIndicator), findsOneWidget);
      final pageScroll = find.byType(Scrollable).first;
      // Overview chips: stage + registration + personal (08). The old
      // ActivityStatusBadge and the tag list under the overview are gone;
      // category/level now surface in the 活动信息 group.
      expect(find.byType(ProtoDetailChip), findsNWidgets(2));
      expect(find.byType(SignupButton), findsOneWidget);
      if (size.width < 900) {
        expect(find.byType(SignupActionBar), findsOneWidget);
        expect(find.byType(SignupActionPanel), findsNothing);
      } else {
        expect(find.byType(SignupActionBar), findsNothing);
        expect(find.byType(SignupActionPanel), findsOneWidget);
      }
      expect(find.text('活动地点'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('报名与名额'),
        300,
        scrollable: pageScroll,
      );
      expect(find.text('报名与名额'), findsOneWidget);
      expect(find.text('报名范围'), findsOneWidget);
      expect(find.text('报名条件'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('活动简介'),
        300,
        scrollable: pageScroll,
      );
      expect(find.text('活动简介'), findsOneWidget);
      final separators = find.byWidgetPredicate((widget) {
        if (widget case DecoratedBox(decoration: BoxDecoration(:final border))) {
          return border is Border &&
              border.left.style == BorderStyle.none &&
              border.right.style == BorderStyle.none &&
              (border.top.style == BorderStyle.solid ||
                  border.bottom.style == BorderStyle.solid);
        }
        return false;
      });
      for (final title in ['规则与说明', '组织与反馈']) {
        final group = find.ancestor(of: find.text(title), matching: separators);
        expect(group, findsOneWidget);
        expect(find.descendant(of: group, matching: separators), findsNothing);
      }
      await tester.scrollUntilVisible(
        find.text('报名提示'),
        -300,
        scrollable: pageScroll,
      );
      expect(find.text('报名尚未开始'), findsWidgets);
      if (size.width < 900) {
        // Configuring footer（用户 2026-11-20 22:49）：主按钮禁用
        // （倒计时）且窄，「预报名」可点占主要空间——不再是各占一半。
        expect(
          tester.getSize(find.byType(ProtoDetailButton).first).width,
          greaterThan(
            tester.getSize(find.byType(ProtoDetailButton).last).width,
          ),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('activity detail error state retries the detail provider', (
    tester,
  ) async {
    var loadCount = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith((ref, id) async {
            loadCount++;
            if (loadCount == 1) throw const ApiException('详情暂时不可用');
            return snapshot;
          }),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorState), findsOneWidget);
    expect(find.text('详情暂时不可用'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();

    expect(loadCount, 2);
    expect(find.byType(AppErrorState), findsNothing);
    expect(find.text(snapshot.activity.title), findsOneWidget);
  });

  testWidgets('pull refresh keeps the visible detail when reload fails', (
    tester,
  ) async {
    var loads = 0;
    final retained = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(title: '保留的活动详情'),
      enrollment: snapshot.enrollment,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith((ref, id) async {
            if (loads++ == 0) return retained;
            throw const ApiException('刷新失败');
          }),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();

    await tester
        .widget<AppPullRefresh>(find.byType(AppPullRefresh))
        .onRefresh();
    await tester.pumpAndSettle();

    expect(loads, 2);
    expect(find.text('保留的活动详情'), findsOneWidget);
    expect(find.text('刷新失败'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pull refresh replaces the visible detail after a successful reload',
    (tester) async {
      var loads = 0;
      final oldSnapshot = ActivityDetailSnapshot(
        activity: snapshot.activity.copyWith(title: '旧活动详情'),
        enrollment: snapshot.enrollment,
      );
      final latestSnapshot = ActivityDetailSnapshot(
        activity: snapshot.activity.copyWith(title: '刷新后的活动详情'),
        enrollment: snapshot.enrollment,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activityDetailSnapshotProvider.overrideWith(
              (ref, id) async => loads++ == 0 ? oldSnapshot : latestSnapshot,
            ),
            currentUserProvider.overrideWith(_EmptyCurrentUser.new),
          ],
          child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
        ),
      );
      await tester.pumpAndSettle();

      await tester
          .widget<AppPullRefresh>(find.byType(AppPullRefresh))
          .onRefresh();
      await tester.pumpAndSettle();

      expect(loads, 2);
      expect(find.text('刷新后的活动详情'), findsOneWidget);
      expect(find.text('旧活动详情'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('entering a closed or registered activity clears its draft', (
    tester,
  ) async {
    for (final registered in [false, true]) {
      final now = DateTime.now();
      final latest = ActivityDetailSnapshot(
        activity: snapshot.activity.copyWith(
          enrollEndAt: registered
              ? now.add(const Duration(hours: 1))
              : now.subtract(const Duration(minutes: 1)),
          cancellationEnabled: 0,
        ),
        enrollment: registered
            ? const EnrollmentInfo(status: 2, statusName: '报名通过')
            : snapshot.enrollment,
      );
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'draft-owner',
              littleOpenId: 'little-owner',
              jwtToken: 'token',
            ),
          ),
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => latest,
          ),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      container
          .read(activityRegistrationDraftStoreProvider.notifier)
          .save(
            ActivityRegistrationDraft(
              activityId: '41032',
              currentUserId: 'draft-owner',
              role: 2,
              enrollWay: 1,
              updatedAt: now,
            ),
          );
      expect(
        container.read(activityRegistrationDraftStoreProvider),
        hasLength(1),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(activityRegistrationDraftStoreProvider), isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('pre-start configuration saves only a user choice draft', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        activityRegistrationNowProvider.overrideWithValue(
          () => snapshot.activity.enrollBeginAt!.subtract(
            const Duration(hours: 1),
          ),
        ),
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(preferences: MemoryRegistrationPreferences()),
        ),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'draft-owner',
            littleOpenId: 'little-owner',
            jwtToken: 'token',
          ),
        ),
        activityDetailSnapshotProvider.overrideWith(
          (ref, id) async => snapshot,
        ),
        currentUserProvider.overrideWith(_TestCurrentUser.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('预报名'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('预报名说明'), findsOneWidget);
    await tester.tap(find.text('开始配置'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('开启预报名'), findsOneWidget);
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    final drafts = container.read(activityRegistrationDraftStoreProvider);
    expect(drafts, hasLength(1));
    final draft = drafts.values.single;
    expect(draft.activityId, '41032');
    expect(draft.currentUserId, 'draft-owner');
    expect(draft.role, 2);
    expect(draft.enrollWay, 1);
    expect(draft.teamId, isNull);
    expect(find.text('配置已保存，已加入自动报名队列，可离开此页面。'), findsOneWidget);
    container
        .read(activityRegistrationQueueProvider.notifier)
        .cancel(container.read(activityRegistrationQueueProvider));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a valid draft completes live checks at the registration boundary',
    (tester) async {
      var detailLoads = 0;
      var typeCalls = 0;
      var verifyCalls = 0;
      var confirmCalls = 0;
      final dio = Dio();
      addTearDown(dio.close);
      dio.httpClientAdapter = StubAdapter((request) {
        switch (request.path) {
          case ApiEndpoints.enrollType:
            typeCalls++;
            return jsonResponse({
              'code': 0,
              'message': '成功',
              'data': {
                'countNumber': 10,
                'attendNumber': 10,
                'maleNumber': 10,
                'femaleNumber': 10,
                'plate': 2,
                'ruleVoList': [
                  {'role': 2, 'type': 1},
                  {'role': 3, 'type': 1},
                ],
              },
            });
          case ApiEndpoints.verifyEnroll:
            verifyCalls++;
            final data = request.data as Map<String, dynamic>;
            expect(data['role'], 2);
            expect(data['enrollWay'], 1);
            expect(data['plate'], 2);
            return jsonResponse({
              'code': 0,
              'message': '成功',
              'data': {'roleName': '参加者'},
            });
          case ApiEndpoints.confirmEnroll:
            confirmCalls++;
            return jsonResponse({'code': 0, 'message': '成功', 'data': '报名成功'});
        }
        fail('Unexpected request: ${request.path}');
      });
      final now = DateTime.now();
      final start = tester.binding.clock.now();
      final opens = now.add(const Duration(seconds: 4, milliseconds: 345));
      DateTime clock() => now.add(tester.binding.clock.now().difference(start));
      final open = ActivityDetailSnapshot(
        activity: snapshot.activity.copyWith(
          startsAt: now.add(const Duration(days: 2)),
          endsAt: now.add(const Duration(days: 2, hours: 2)),
          enrollBeginAt: opens,
          enrollEndAt: now.add(const Duration(hours: 1)),
          plate: 2,
          enrollmentRules: const [
            ActivityRoleRule(role: 2, roleName: '参加者', type: 1),
            ActivityRoleRule(role: 3, roleName: '观摩者', type: 1),
          ],
        ),
        enrollment: const EnrollmentInfo(isEnroll: false, statusName: '未报名'),
      );
      final registered = ActivityDetailSnapshot(
        activity: open.activity,
        enrollment: const EnrollmentInfo(
          status: 2,
          isEnroll: true,
          statusName: '报名通过',
        ),
      );
      final container = ProviderContainer(
        overrides: [
          activityRegistrationNowProvider.overrideWithValue(clock),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'draft-owner',
              littleOpenId: 'little-owner',
              jwtToken: 'token',
            ),
          ),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith((ref, id) async {
            detailLoads++;
            return detailLoads >= 2 ? registered : open;
          }),
          currentUserProvider.overrideWith(_TestCurrentUser.new),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
        ),
      );
      await tester.pumpAndSettle();
      container
          .read(activityRegistrationDraftStoreProvider.notifier)
          .save(
            ActivityRegistrationDraft(
              activityId: '41032',
              currentUserId: 'draft-owner',
              role: 2,
              enrollWay: 1,
              updatedAt: now,
            ),
          );

      Future<void> expectCountdown(Duration remaining, String label) async {
        await tester.pump(opens.difference(clock()) - remaining);
        expect(find.text('$label后开放报名'), findsOneWidget);
        final button = find.widgetWithText(ProtoDetailButton, '立即报名($label)');
        expect(tester.widget<ProtoDetailButton>(button).onPressed, isNull);
      }

      await expectCountdown(const Duration(seconds: 3), '0分03秒');
      await expectCountdown(const Duration(seconds: 2), '0分02秒');
      await expectCountdown(const Duration(seconds: 1), '0分01秒');
      await expectCountdown(const Duration(milliseconds: 1), '0分01秒');
      expect(verifyCalls, 0);
      expect(confirmCalls, 0);

      await tester.pump(const Duration(milliseconds: 1));
      expect(clock(), opens);
      expect(find.textContaining('后开放报名'), findsNothing);
      expect(
        tester.widget<ProtoDetailButton>(
          find.widgetWithText(ProtoDetailButton, '立即报名'),
        ).onPressed,
        isNotNull,
      );
      await tester.tap(find.text('立即报名'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(detailLoads, 2);
      expect(typeCalls, 1);
      expect(verifyCalls, 1);
      expect(find.text('选择报名类型'), findsNothing);
      expect(find.text('确认报名'), findsNothing);

      await tester.pumpAndSettle();

      // 提交后的类型重读要等 ActivityReadRequests 的 2.2s 最小间隔，
      // pumpAndSettle 推不过这段冷却（提交尚未完成、Toast 也还没出现），
      // 所以每 500ms 推一次，冷却一到就立即断言：此时 Toast（2.4s）
      // 刚出现不久，不会过期。
      expect(detailLoads, 2);
      expect(typeCalls, 1);
      expect(verifyCalls, 1);
      expect(confirmCalls, 1);
      for (var i = 0; i < 6 && typeCalls < 2; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(typeCalls, 2); // Post-submission state is read independently.
      expect(find.text('报名成功'), findsOneWidget);
      expect(container.read(activityRegistrationDraftStoreProvider), isEmpty);
      expect(
        tester.widget<SignupButton>(find.byType(SignupButton)).loading,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('activity detail shows documented business fields', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 4000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => snapshot,
          ),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();

    for (final text in const [
      '报名范围',
      '全校学生',
      '承办单位',
      '名称很长的青年志愿者协会',
      '是否养成教育',
      '报名参加',
      '是否现场报名',
      '报名提示',
      '雷达/扫码',
      '扫码（无需定位）',
      '是否现场签退',
      '活动开始前2小时',
      '不需要审核',
      '反馈渠道',
      '123456789',
    ]) {
      expect(find.text(text, findRichText: true), findsOneWidget, reason: text);
    }
    expect(find.text('报名尚未开始'), findsOneWidget);
    expect(find.text('预报名'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('活动简介')).dx,
      lessThan(tester.getTopLeft(find.text(snapshot.activity.title)).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('long activity description expands and collapses', (
    tester,
  ) async {
    final longDescription = List.filled(80, '活动说明').join('，');
    final longSnapshot = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(description: longDescription),
      enrollment: snapshot.enrollment,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => longSnapshot,
          ),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();
    final expandButton = find.widgetWithText(TextButton, '展开');
    await tester.scrollUntilVisible(
      expandButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(expandButton);
    await tester.pumpAndSettle();

    expect(expandButton, findsOneWidget);
    await tester.tap(expandButton);
    await tester.pump();
    expect(find.text('收起'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown and absent activity detail fields stay hidden', (
    tester,
  ) async {
    final unknown = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(
        scope: 99,
        enrollmentScopes: const [],
        enrollmentRules: const [],
        underOrganizer: null,
        channel: null,
        siteRegistrationEnabled: 99,
        qrCodeType: 99,
        signInHidden: 99,
        checkOutType: 99,
        signOuted: 99,
        cancellationEnabled: 99,
        cancellationReviewRequired: 99,
        cancellationTimeLimitHours: null,
        habitEducation: 99,
        participationType: 99,
        scoreRules: const [],
      ),
      enrollment: const EnrollmentInfo(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => unknown,
          ),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('报名范围'), findsNothing);
    expect(find.text('报名条件'), findsNothing);
    expect(find.text('报名与名额'), findsNothing);
    expect(find.text('报名'), findsNothing);
    expect(find.text('内容'), findsOneWidget);
    expect(find.text('承办单位'), findsNothing);
    expect(find.text('是否养成教育'), findsNothing);
    expect(find.text('活动规则'), findsNothing);
    expect(find.text('是否现场报名'), findsNothing);
    expect(find.text('签到方式'), findsNothing);
    expect(find.text('签退方式'), findsNothing);
    expect(find.text('是否现场签退'), findsNothing);
    expect(find.text('取消报名规则'), findsNothing);
    expect(find.text('反馈渠道'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving and re-entering detail renders the latest state', (
    tester,
  ) async {
    var loadCount = 0;
    final retainedSnapshot = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(
        title: '旧活动详情',
        statusName: '服务器旧活动状态',
      ),
      enrollment: snapshot.enrollment.copyWith(statusName: '旧报名状态'),
    );
    final latestSnapshot = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(
        title: '最新活动详情',
        status: 8,
        statusName: '服务器最新完结名称',
      ),
      enrollment: snapshot.enrollment.copyWith(statusName: '最新报名状态'),
    );
    final latestResponse = Completer<ActivityDetailSnapshot>();
    final container = ProviderContainer(
      overrides: [
        activityDetailSnapshotProvider.overrideWith((ref, id) {
          loadCount++;
          if (loadCount == 1) return retainedSnapshot;
          return latestResponse.future;
        }),
        currentUserProvider.overrideWith(_EmptyCurrentUser.new),
      ],
    );
    addTearDown(container.dispose);

    Widget app(Widget home) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: home),
    );

    await tester.pumpWidget(app(const ActivityDetailPage(id: '41032')));
    await tester.pumpAndSettle();
    expect(loadCount, 1);
    expect(find.text('旧活动详情'), findsOneWidget);
    expect(find.text('报名未开启'), findsWidgets);
    expect(find.text('旧报名状态'), findsOneWidget);

    await tester.pumpWidget(app(const SizedBox.shrink()));
    await tester.pump();

    await tester.pumpWidget(app(const ActivityDetailPage(id: '41032')));
    expect(loadCount, 2);
    expect(find.byType(AppLoading), findsOneWidget);
    expect(find.text('旧活动详情'), findsNothing);
    expect(find.text('旧报名状态'), findsNothing);

    latestResponse.complete(latestSnapshot);
    await tester.pumpAndSettle();

    expect(find.text('最新活动详情'), findsOneWidget);
    expect(
      tester.widget<ProtoDetailChip>(find.byType(ProtoDetailChip).last).label,
      '活动已结束',
    );
    expect(find.text('报名未开启'), findsNothing);
    expect(find.text('最新报名状态'), findsOneWidget);
    expect(find.text('旧活动详情'), findsNothing);
    expect(find.text('旧报名状态'), findsNothing);
  });

  testWidgets('changing the activity id never reuses the previous snapshot', (
    tester,
  ) async {
    final next = Completer<ActivityDetailSnapshot>();
    final first = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(id: 'first', title: '第一项活动'),
      enrollment: snapshot.enrollment,
    );
    final second = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(id: 'second', title: '第二项活动'),
      enrollment: snapshot.enrollment,
    );
    final overrides = [
      activityDetailSnapshotProvider.overrideWith(
        (ref, id) async => id == 'first' ? first : next.future,
      ),
      currentUserProvider.overrideWith(_EmptyCurrentUser.new),
    ];
    Widget app(String id) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: ActivityDetailPage(id: id)),
    );

    await tester.pumpWidget(app('first'));
    await tester.pumpAndSettle();
    expect(find.text('第一项活动'), findsOneWidget);

    await tester.pumpWidget(app('second'));
    await tester.pump();
    expect(find.text('第一项活动'), findsNothing);
    expect(find.byType(AppLoading), findsOneWidget);

    next.complete(second);
    await tester.pumpAndSettle();
    expect(find.text('第二项活动'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancellation review stays disabled after loading and reentry', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var enrollmentReads = 0;
    var cancellationReads = 0;
    final cancellationResponse = Completer<ResponseBody>();
    final dio = Dio();
    addTearDown(dio.close);
    dio.httpClientAdapter = StubAdapter((request) {
      expectSync(request.method, 'GET');
      switch (request.path) {
        case ApiEndpoints.myApplicantInfo:
          expectSync(request.queryParameters, {'activityId': '43516'});
          enrollmentReads++;
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'approvalReason': '',
              'status': 2,
              'statusName': '取消报名审核中~',
              'canceled': 0,
              'captained': 1,
              'isEnroll': false,
              'isEnrollNotes': '活动人数已满',
              'releaseDate': '',
              'cancelStatus': '',
              'cancelReason': '取消报名审核中~',
            },
          });
        case ApiEndpoints.activityDetail:
          expectSync(request.queryParameters, {'id': '43516'});
          return jsonResponse({
            'code': 0,
            'data': {
              'id': 43516,
              'name': '取消报名审核回归活动',
              'status': 4,
              'statusName': '待开始',
              'beginTime': '2026-10-23 15:00:00',
              'endTime': '2026-10-23 16:00:00',
              'enrollBeginTime': '2026-10-21 17:00:00',
              'enrollEndTime': '2026-10-23 14:00:00',
              'totalNumber': 30,
              'applicantsNumber': 30,
              'isCancel': 1,
              'isCancelReview': 1,
              'timeLimit': 1,
            },
          });
        case ApiEndpoints.checkCancelable:
          cancellationReads++;
          return cancellationResponse.future;
        default:
          fail('Unexpected request: ${request.path}');
      }
    });
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'test-open',
            littleOpenId: 'test-little',
            jwtToken: 'test-token',
          ),
        ),
        activityRegistrationNowProvider.overrideWithValue(
          () => DateTime(2026, 10, 21, 18),
        ),
        activityDetailRequestsProvider.overrideWith((ref) {
          final start = tester.binding.clock.now();
          final requests = ActivityDetailRequests(
            elapsed: () => tester.binding.clock.now().difference(start),
          );
          ref.onDispose(requests.dispose);
          return requests;
        }),
        activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
        currentUserProvider.overrideWith(_EmptyCurrentUser.new),
      ],
    );
    addTearDown(container.dispose);
    Widget app(Widget home) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: home),
    );
    void expectPending() {
      final signup = tester.widget<SignupButton>(find.byType(SignupButton));
      expect(signup.state.actionEnabled, isFalse);
      expect(signup.onPressed, isNull);
      expect(signup.state.actionLabel, '取消报名审核中');
      expect(find.text('取消报名审核中'), findsOneWidget);
      final note = find.text('取消申请已提交 · 等待审核');
      expect(
        find.ancestor(of: note, matching: find.byType(ProtoFloatingNotice)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SignupActionBar),
          matching: note,
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(SignupActionPanel),
          matching: note,
        ),
        findsNothing,
      );
      expect(find.text('取消报名'), findsNothing);
      expect(find.text('名额已满'), findsNothing);
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(app(const ActivityDetailPage(id: '43516')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SignupButton>(find.byType(SignupButton))
          .state
          .actionEnabled,
      isFalse,
    );
    cancellationResponse.complete(jsonResponse({'code': 0, 'data': true}));
    await tester.pumpAndSettle();
    expectPending();
    expect(cancellationReads, 0);

    final refreshing = tester
        .widget<AppPullRefresh>(find.byType(AppPullRefresh))
        .onRefresh();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await refreshing;
    expectPending();
    expect(enrollmentReads, 2);

    await tester.pumpWidget(app(const SizedBox.shrink()));
    await tester.pump();
    await tester.pumpWidget(app(const ActivityDetailPage(id: '43516')));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expectPending();
    expect(enrollmentReads, 3);
    expect(cancellationReads, 0);

    for (final width in [
      for (var width = 320; width <= 1600; width += 40) width.toDouble(),
      for (var width = 1600; width >= 320; width -= 40) width.toDouble(),
    ]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pumpAndSettle();
      expectPending();
    }
  });

  testWidgets('pending application can cancel and refreshes detail state', (
    tester,
  ) async {
    var loadCount = 0;
    var cancelCount = 0;
    final dio = Dio();
    addTearDown(dio.close);
    dio.httpClientAdapter = StubAdapter((request) {
      expect(request.method, 'POST');
      expect(request.path, ApiEndpoints.cancelEnroll);
      expect(request.data, {'activityId': 41032, 'cancelReason': '时间冲突'});
      cancelCount++;
      return jsonResponse({'code': 0, 'message': '取消成功', 'data': '取消成功'});
    });
    final pending = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(cancellationTimeLimitHours: 2),
      enrollment: const EnrollmentInfo(status: 1, statusName: '报名审核中'),
    );
    final canceled = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(cancellationTimeLimitHours: 2),
      enrollment: const EnrollmentInfo(isEnroll: true, statusName: '未报名'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'test-open',
              littleOpenId: 'test-little',
              jwtToken: 'test-token',
            ),
          ),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith((ref, id) async {
            loadCount++;
            return loadCount == 1 ? pending : canceled;
          }),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已报名 · 取消报名需审核'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('取消报名'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.tap(find.text('取消报名'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('取消原因（选填）'), findsOneWidget);
    // The cancel sheet slides in from the bottom: its action buttons sit
    // below the viewport mid-entrance, so a tap would miss. Let the
    // entrance finish before tapping the bottom button.
    await tester.pump(const Duration(milliseconds: 500));

    await tester.enterText(find.byType(TextField), '时间冲突');
    await tester.pump();
    await tester.tap(find.text('确认取消'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull, reason: 'closing the cancellation sheet');
    await tester.pumpAndSettle();

    expect(cancelCount, 1);
    expect(loadCount, 2);
    expect(find.text('取消报名'), findsNothing);
  });

  testWidgets('dismissing a focused cancellation sheet keeps the request unsent', (
    tester,
  ) async {
    var cancelCount = 0;
    final dio = Dio();
    addTearDown(dio.close);
    dio.httpClientAdapter = StubAdapter((request) {
      cancelCount++;
      return jsonResponse({'code': 0, 'data': '取消成功'});
    });
    final pending = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(cancellationTimeLimitHours: 2),
      enrollment: const EnrollmentInfo(status: 1, statusName: '报名审核中'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'test-open',
              littleOpenId: 'test-little',
              jwtToken: 'test-token',
            ),
          ),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith((ref, id) async => pending),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('取消报名'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    for (final dismissal in ['返回', 'system back', 'barrier']) {
      await tester.tap(find.text('取消报名'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextField), '时间冲突');
      await tester.pump();
      switch (dismissal) {
        case '返回':
          await tester.tap(find.text('返回'));
        case 'system back':
          await tester.binding.handlePopRoute();
        case 'barrier':
          await tester.tapAt(const Offset(10, 10));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull, reason: dismissal);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('确认取消'), findsNothing, reason: dismissal);
      expect(cancelCount, 0, reason: dismissal);
    }
  });

  testWidgets(
    'browsing never verifies enrollment and preserves availability by stage',
    (tester) async {
      final now = DateTime.now();
      final cases =
          <
            ({
              String name,
              Activity activity,
              EnrollmentInfo enrollment,
              int expectedAvailability,
            })
          >[
            (
              name: '报名未开始',
              activity: snapshot.activity.copyWith(
                startsAt: now.add(const Duration(hours: 3)),
                endsAt: now.add(const Duration(hours: 4)),
                enrollBeginAt: now.add(const Duration(hours: 1)),
                enrollEndAt: now.add(const Duration(hours: 2)),
                cancellationEnabled: 0,
              ),
              enrollment: const EnrollmentInfo(
                isEnroll: false,
                statusName: '未报名',
              ),
              expectedAvailability: 0,
            ),
            (
              name: '报名中且未报名',
              activity: snapshot.activity.copyWith(
                startsAt: now.add(const Duration(hours: 2)),
                endsAt: now.add(const Duration(hours: 3)),
                enrollBeginAt: now.subtract(const Duration(hours: 1)),
                enrollEndAt: now.add(const Duration(hours: 1)),
                cancellationEnabled: 0,
              ),
              enrollment: const EnrollmentInfo(
                isEnroll: true,
                statusName: '未报名',
              ),
              expectedAvailability: 1,
            ),
            (
              name: '报名中但活动人数已满',
              activity: snapshot.activity.copyWith(
                startsAt: now.add(const Duration(hours: 2)),
                endsAt: now.add(const Duration(hours: 3)),
                enrollBeginAt: now.subtract(const Duration(hours: 1)),
                enrollEndAt: now.add(const Duration(hours: 1)),
                cancellationEnabled: 0,
              ),
              enrollment: const EnrollmentInfo(
                isEnroll: false,
                statusName: '未报名',
                isEnrollNotes: '活动人数已满',
              ),
              expectedAvailability: 0,
            ),
            (
              name: '报名中但已报名',
              activity: snapshot.activity.copyWith(
                startsAt: now.add(const Duration(hours: 2)),
                endsAt: now.add(const Duration(hours: 3)),
                enrollBeginAt: now.subtract(const Duration(hours: 1)),
                enrollEndAt: now.add(const Duration(hours: 1)),
                cancellationEnabled: 0,
              ),
              enrollment: const EnrollmentInfo(
                status: 2,
                statusName: '报名通过',
                isEnroll: true,
              ),
              expectedAvailability: 1,
            ),
            (
              name: '活动进行中',
              activity: snapshot.activity.copyWith(
                status: 5,
                startsAt: now.subtract(const Duration(hours: 1)),
                endsAt: now.add(const Duration(hours: 1)),
                enrollBeginAt: now.subtract(const Duration(hours: 2)),
                enrollEndAt: now.add(const Duration(hours: 2)),
                cancellationEnabled: 0,
              ),
              enrollment: const EnrollmentInfo(
                isEnroll: true,
                statusName: '未报名',
              ),
              // U7: status-5 in-progress with an open window counts as
              // window-open, so the remaining-capacity section loads
              // getEnrollType exactly like an open signup.
              expectedAvailability: 1,
            ),
            (
              name: '活动已结束',
              activity: snapshot.activity.copyWith(
                status: 8,
                startsAt: now.subtract(const Duration(hours: 2)),
                endsAt: now.subtract(const Duration(hours: 1)),
                enrollBeginAt: now.subtract(const Duration(hours: 3)),
                enrollEndAt: now.subtract(const Duration(hours: 2)),
                cancellationEnabled: 0,
              ),
              enrollment: const EnrollmentInfo(
                isEnroll: false,
                statusName: '未报名',
              ),
              expectedAvailability: 0,
            ),
          ];

      for (final testCase in cases) {
        var verifyCalls = 0;
        var availabilityCalls = 0;
        final dio = Dio();
        addTearDown(dio.close);
        dio.httpClientAdapter = StubAdapter((request) {
          expect(request.path, ApiEndpoints.verifyEnroll);
          verifyCalls++;
          return jsonResponse({
            'code': 0,
            'data': {'expectedScore': 6, 'roleName': '参加者'},
          });
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activityDetailSnapshotProvider.overrideWith(
                (ref, id) async => ActivityDetailSnapshot(
                  activity: testCase.activity,
                  enrollment: testCase.enrollment,
                ),
              ),
              activityRepositoryProvider.overrideWithValue(
                ActivityRepository(dio),
              ),
              activityEnrollmentAvailabilityProvider.overrideWithBuild((
                ref,
                activityId,
              ) async {
                availabilityCalls++;
                return const EnrollmentTypeInfo();
              }),
              currentUserProvider.overrideWith(_TestCurrentUser.new),
            ],
            child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
          ),
        );
        await tester.pumpAndSettle();
        expect(verifyCalls, 0, reason: testCase.name);
        for (final label in const [
          '报名积分',
          '报名角色',
          '完成活动预计积分',
          '预计违约扣分',
          '规则标准积分',
        ]) {
          expect(find.text(label), findsNothing, reason: testCase.name);
        }
        expect(
          availabilityCalls,
          testCase.expectedAvailability,
          reason: testCase.name,
        );
        if (testCase.name == '报名中但活动人数已满') {
          expect(find.text('活动人数已满'), findsWidgets);
          expect(find.textContaining('剩余'), findsNothing);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    },
  );

  testWidgets('open registration shows role-specific remaining capacity', (
    tester,
  ) async {
    final now = DateTime.now();
    final open = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(
        startsAt: now.add(const Duration(hours: 2)),
        endsAt: now.add(const Duration(hours: 3)),
        enrollBeginAt: now.subtract(const Duration(hours: 1)),
        enrollEndAt: now.add(const Duration(hours: 1)),
      ),
      enrollment: const EnrollmentInfo(isEnroll: true, statusName: '未报名'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith((ref, id) async => open),
          activityEnrollmentAvailabilityProvider.overrideWithBuild(
            (ref, activityId) async => const EnrollmentTypeInfo(
              countNumber: 9,
              attendNumber: 4,
              viewNumber: 2,
              teamNumber: 1,
              teamTotalNumber: 3,
              ruleVoList: [
                EnrollmentOption(role: 2, type: 3),
                EnrollmentOption(role: 3, type: 1),
              ],
            ),
          ),
          currentUserProvider.overrideWith(_EmptyCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();

    for (final text in const [
      // Section heading is 「剩余名额」; the total row is labelled 「总名额」.
      '剩余名额',
      '总名额',
      '9 人',
      '参加者（个人）',
      '4 人',
      '参加者（团队）',
      '3 人 / 1 队',
      '观摩者',
      '2 人',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('rapid signup taps issue one enrollment chain and omit scores', (
    tester,
  ) async {
    var liveVerifyCount = 0;
    var confirmCount = 0;
    var detailLoadCount = 0;
    final requestedPaths = <String>[];
    final dio = Dio();
    addTearDown(dio.close);
    dio.httpClientAdapter = StubAdapter((request) {
      requestedPaths.add(request.path);
      if (request.path == ApiEndpoints.enrollType) {
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'countNumber': 10,
            'attendNumber': 10,
            'maleNumber': 10,
            'femaleNumber': 10,
            'plate': 2,
            'ruleVoList': [
              {'role': 2, 'type': 1, 'teamSize': ''},
            ],
          },
        });
      }
      if (request.path == ApiEndpoints.verifyEnroll) {
        liveVerifyCount++;
        final data = request.data as Map<String, dynamic>;
        expect(data['enrollWay'], 1);
        expect(data['plate'], 2);
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'expectedScore': 6,
            'expectedReduceScore': -2,
            'standardScore': 6,
            'roleName': '参加者',
          },
        });
      }
      expect(request.path, ApiEndpoints.confirmEnroll);
      confirmCount++;
      final data = request.data as Map<String, dynamic>;
      expect(data['role'], 2);
      expect(data['enrollWay'], 1);
      expect(data['personalNumber'], 1);
      expect(data['teamNumber'], 0);
      expect(data['teamTotalNumber'], 0);
      expect(data['teamId'], isNull);
      return jsonResponse({'code': 0, 'message': '成功', 'data': '报名成功'});
    });
    final now = DateTime.now();
    final enrollable = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(
        startsAt: now.add(const Duration(days: 2)),
        endsAt: now.add(const Duration(days: 2, hours: 2)),
        enrollBeginAt: now.subtract(const Duration(hours: 1)),
        enrollEndAt: now.add(const Duration(days: 1)),
        plate: 2,
      ),
      enrollment: const EnrollmentInfo(isEnroll: true, statusName: '未报名'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'test-open',
              littleOpenId: 'test-little',
              jwtToken: 'test-token',
            ),
          ),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith((ref, id) async {
            detailLoadCount++;
            return enrollable;
          }),
          currentUserProvider.overrideWith(_TestCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();

    expect(liveVerifyCount, 0);
    expect(detailLoadCount, 1);
    expect(find.text('立即报名'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('活动规则'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('获分规则'), findsOneWidget);
    expect(find.text('参加者 3 分', findRichText: true), findsOneWidget);
    expect(find.text('完成活动预计积分'), findsNothing);
    expect(find.text('预计违约扣分'), findsNothing);
    expect(find.text('规则标准积分'), findsNothing);
    expect(find.text('报名角色'), findsNothing);
    expect(find.text('立即报名'), findsOneWidget);

    await tester.tap(find.text('立即报名'));
    await tester.tap(find.text('立即报名'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(liveVerifyCount, 1);
    expect(detailLoadCount, 2);
    expect(find.text('确认报名'), findsNothing);
    expect(find.textContaining('预计积分：'), findsNothing);
    expect(find.textContaining('预计违约扣分：'), findsNothing);
    expect(
      requestedPaths.where((path) => path == ApiEndpoints.enrollType),
      hasLength(1),
    );
    await tester.pumpAndSettle();

    expect(
      requestedPaths,
      containsAllInOrder([
        ApiEndpoints.enrollType,
        ApiEndpoints.verifyEnroll,
        ApiEndpoints.confirmEnroll,
      ]),
    );
    expect(detailLoadCount, 2);
    expect(liveVerifyCount, 1);
    expect(confirmCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'enrollment failures release loading and preserve server messages',
    (tester) async {
      final now = DateTime.now();
      final enrollable = ActivityDetailSnapshot(
        activity: snapshot.activity.copyWith(
          startsAt: now.add(const Duration(hours: 2)),
          endsAt: now.add(const Duration(hours: 3)),
          enrollBeginAt: now.subtract(const Duration(hours: 1)),
          enrollEndAt: now.add(const Duration(hours: 1)),
          plate: 2,
        ),
        enrollment: const EnrollmentInfo(isEnroll: true, statusName: '未报名'),
      );
      final cases = [
        (
          failingPath: ApiEndpoints.activityDetail,
          message: '活动状态更新失败，请稍后重试',
          malformedResult: false,
        ),
        (
          failingPath: ApiEndpoints.verifyEnroll,
          message: '报名尚未开放',
          malformedResult: false,
        ),
        (
          failingPath: ApiEndpoints.confirmEnroll,
          message: '报名名额已满',
          malformedResult: false,
        ),
        (
          failingPath: ApiEndpoints.enrollResult,
          message: '报名结果查询失败，请稍后重试',
          malformedResult: false,
        ),
        (
          failingPath: ApiEndpoints.enrollResult,
          message: '报名结果数据异常',
          malformedResult: true,
        ),
      ];

      for (final testCase in cases) {
        var detailCalls = 0;
        var verifyCalls = 0;
        var confirmCalls = 0;
        var resultCalls = 0;
        final dio = Dio();
        dio.httpClientAdapter = StubAdapter((request) {
          switch (request.path) {
            case ApiEndpoints.enrollType:
              return jsonResponse({
                'code': 0,
                'message': '成功',
                'data': {
                  'countNumber': 10,
                  'attendNumber': 10,
                  'maleNumber': 10,
                  'femaleNumber': 10,
                  'plate': 2,
                  'ruleVoList': [
                    {'role': 2, 'type': 1},
                  ],
                },
              });
            case ApiEndpoints.verifyEnroll:
              verifyCalls++;
              if (request.path == testCase.failingPath) {
                return jsonResponse({'code': 1, 'message': testCase.message});
              }
              return jsonResponse({
                'code': 0,
                'message': '成功',
                'data': {'roleName': '参加者'},
              });
            case ApiEndpoints.confirmEnroll:
              confirmCalls++;
              if (request.path == testCase.failingPath) {
                return jsonResponse({'code': 1, 'message': testCase.message});
              }
              return jsonResponse({
                'code': 0,
                'message': '成功',
                'data': '报名请求已接收，正在处理中',
              });
            case ApiEndpoints.enrollResult:
              resultCalls++;
              if (testCase.malformedResult) {
                return jsonResponse({
                  'code': 0,
                  'message': testCase.message,
                  'data': {'unexpected': true},
                });
              }
              return jsonResponse({'code': 1, 'message': testCase.message});
          }
          fail('Unexpected request: ${request.path}');
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWithBuild(
                (_, _) async => const AuthSession(
                  openId: 'test-open',
                  littleOpenId: 'test-little',
                  jwtToken: 'test-token',
                ),
              ),
              activityRepositoryProvider.overrideWithValue(
                ActivityRepository(dio),
              ),
              activityDetailSnapshotProvider.overrideWith((ref, id) async {
                if (testCase.failingPath ==
                        ApiEndpoints.activityDetail &&
                    detailCalls++ > 0) {
                  throw ApiException(testCase.message);
                }
                return enrollable;
              }),
              currentUserProvider.overrideWith(_TestCurrentUser.new),
            ],
            child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
          ),
        );
        await tester.pumpAndSettle();

        if (testCase.failingPath == ApiEndpoints.activityDetail) {
          await tester.pump(const Duration(seconds: 5));
        }
        await tester.tap(find.text('立即报名'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('确认报名'), findsNothing);
        await tester.pumpAndSettle();

        expect(find.text(testCase.message), findsOneWidget);
        expect(
          tester.widget<SignupButton>(find.byType(SignupButton)).loading,
          isFalse,
        );
        expect(
          verifyCalls,
          testCase.failingPath == ApiEndpoints.activityDetail ? 0 : 1,
        );
        expect(
          confirmCalls,
          testCase.failingPath == ApiEndpoints.verifyEnroll ||
                  testCase.failingPath == ApiEndpoints.activityDetail
              ? 0
              : 1,
        );
        expect(
          resultCalls,
          testCase.failingPath == ApiEndpoints.enrollResult
              ? 1
              : 0,
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        dio.close();
      }
    },
  );

  testWidgets('team scope failure stops enrollment and releases loading', (
    tester,
  ) async {
    var verifyCalls = 0;
    var confirmCalls = 0;
    final dio = Dio();
    addTearDown(dio.close);
    dio.httpClientAdapter = StubAdapter((request) {
      switch (request.path) {
        case ApiEndpoints.enrollType:
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'countNumber': 10,
              'teamTotalNumber': 10,
              'teamNumber': 2,
              'maleNumber': 10,
              'femaleNumber': 10,
              'plate': 1,
              'ruleVoList': [
                {'role': 2, 'type': 2, 'teamSize': 5},
              ],
            },
          });
        case ApiEndpoints.teamList:
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'records': [
                {
                  'teamId': 69840,
                  'name': '资格变化团队',
                  'memberNum': 3,
                  'boysNum': 2,
                  'girlsNum': 1,
                  'captainId': 1001,
                  'captainName': '队长',
                },
              ],
            },
          });
        case ApiEndpoints.teamVerifyScope:
          return jsonResponse({'code': 1, 'message': '团队成员不在报名范围'});
        case ApiEndpoints.verifyEnroll:
          verifyCalls++;
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {'roleName': '参加者'},
          });
        case ApiEndpoints.confirmEnroll:
          confirmCalls++;
          return jsonResponse({'code': 0, 'message': '成功', 'data': '报名成功'});
      }
      fail('Unexpected request: ${request.path}');
    });
    final now = DateTime.now();
    final enrollable = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(
        startsAt: now.add(const Duration(hours: 2)),
        endsAt: now.add(const Duration(hours: 3)),
        enrollBeginAt: now.subtract(const Duration(hours: 1)),
        enrollEndAt: now.add(const Duration(hours: 1)),
      ),
      enrollment: const EnrollmentInfo(isEnroll: true, statusName: '未报名'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'test-open',
              littleOpenId: 'test-little',
              jwtToken: 'test-token',
            ),
          ),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => enrollable,
          ),
          currentUserProvider.overrideWith(_TestCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('立即报名'));
    // The enroll flow loads the type and pushes the team sheet after an
    // async chain; the sheet then slides in (~300ms). Two 500ms pumps
    // cover the push (whichever pump it lands in) plus the entrance.
    // (No pumpAndSettle here: the submitting spinner would hang it.)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('资格变化团队'));
    await tester.pumpAndSettle();

    expect(find.text('团队成员不在报名范围'), findsOneWidget);
    expect(verifyCalls, 0);
    expect(confirmCalls, 0);
    expect(
      tester.widget<SignupButton>(find.byType(SignupButton)).loading,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a missing saved team clears its draft and requires selection', (
    tester,
  ) async {
    for (final scenario in [
      'missing',
      'empty',
      'captain-changed',
      'oversized',
      'rule-changed',
    ]) {
      final hasTeams = scenario != 'empty';
      final dio = Dio();
      addTearDown(dio.close);
      dio.httpClientAdapter = StubAdapter((request) {
        switch (request.path) {
          case ApiEndpoints.enrollType:
            return jsonResponse({
              'code': 0,
              'message': '成功',
              'data': {
                'countNumber': 10,
                'teamTotalNumber': 10,
                'teamNumber': 2,
                'maleNumber': 10,
                'femaleNumber': 10,
                'plate': 1,
                'ruleVoList': [
                  {'role': 2, 'type': 2, 'teamSize': 5},
                ],
              },
            });
          case ApiEndpoints.teamList:
            return jsonResponse({
              'code': 0,
              'message': '成功',
              'data': {
                'records': [
                  if (hasTeams)
                    {
                      'teamId': scenario == 'missing' ? 777 : 69840,
                      'name': '当前可用团队',
                      'memberNum': scenario == 'oversized' ? 6 : 3,
                      'boysNum': scenario == 'oversized' ? 5 : 2,
                      'girlsNum': 1,
                      'captainId': scenario == 'captain-changed' ? 1002 : 1001,
                      'captainName': '队长',
                    },
                ],
              },
            });
        }
        fail('Unexpected request: ${request.path}');
      });
      final now = DateTime.now();
      final enrollable = ActivityDetailSnapshot(
        activity: snapshot.activity.copyWith(
          startsAt: now.add(const Duration(hours: 2)),
          endsAt: now.add(const Duration(hours: 3)),
          enrollBeginAt: now.subtract(const Duration(hours: 1)),
          enrollEndAt: now.add(const Duration(hours: 1)),
          enrollmentRules: const [ActivityRoleRule(role: 2, type: 2)],
        ),
        enrollment: const EnrollmentInfo(isEnroll: true, statusName: '未报名'),
      );
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'draft-owner',
              littleOpenId: 'draft-little',
              jwtToken: 'draft-token',
            ),
          ),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => enrollable,
          ),
          currentUserProvider.overrideWith(_TestCurrentUser.new),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
        ),
      );
      await tester.pumpAndSettle();
      container
          .read(activityRegistrationDraftStoreProvider.notifier)
          .save(
            ActivityRegistrationDraft(
              activityId: '41032',
              currentUserId: 'draft-owner',
              role: 2,
              enrollWay: 2,
              teamId: 69840,
              updatedAt: now,
              ruleFingerprint: scenario == 'rule-changed' ? 'old-rule' : null,
            ),
          );

      await tester.tap(find.text('立即报名'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final expectedMessage = switch (scenario) {
        'captain-changed' => '当前用户已不是该团队队长，请重新选择。',
        'oversized' => '人员数量不能超过5人',
        'rule-changed' => '报名规则或配置已变化，请重新选择并确认。',
        'empty' => '请先创建团队~',
        _ => '已选团队已不可用，请重新选择。',
      };
      expect(find.text(expectedMessage), findsOneWidget);
      expect(container.read(activityRegistrationDraftStoreProvider), isEmpty);
      if (scenario == 'missing' || scenario == 'rule-changed') {
        expect(find.text('选择报名团队'), findsOneWidget);
        // The available team is listed by name in the re-selection sheet.
        expect(find.text('当前可用团队'), findsOneWidget);
        Navigator.of(tester.element(find.text('选择报名团队'))).pop();
      } else {
        expect(find.text('选择报名团队'), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(
        tester.widget<SignupButton>(find.byType(SignupButton)).loading,
        isFalse,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('team enrollment follows team selection and validation flow', (
    tester,
  ) async {
    final requestedPaths = <String>[];
    final dio = Dio();
    addTearDown(dio.close);
    dio.httpClientAdapter = StubAdapter((request) {
      requestedPaths.add(request.path);
      switch (request.path) {
        case ApiEndpoints.enrollType:
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'countNumber': 10,
              'teamTotalNumber': 10,
              'teamNumber': 2,
              'maleNumber': 10,
              'femaleNumber': 10,
              'plate': 1,
              'ruleVoList': [
                {'role': 2, 'type': 2, 'teamSize': 5, 'totalNumber': 20},
              ],
            },
          });
        case ApiEndpoints.teamList:
          expect(request.data, {'current': 1, 'size': 99, 'type': 1});
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'records': [
                {
                  'teamId': 69840,
                  'name': '测试团队',
                  'memberNum': 3,
                  'boysNum': 2,
                  'girlsNum': 1,
                  'captainId': 1001,
                  'captainName': '队长',
                },
              ],
            },
          });
        case ApiEndpoints.teamVerifyScope:
          expect(request.queryParameters['teamId'], 69840);
          expect(request.queryParameters['activityId'], '41032');
          return jsonResponse({'code': 0, 'message': '成功', 'data': []});
        case ApiEndpoints.verifyEnroll:
          final data = request.data as Map<String, dynamic>;
          expect(data['enrollWay'], 2);
          expect(data['teamId'], 69840);
          expect(data['userId'], 1001);
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {'roleName': '参加者'},
          });
        case ApiEndpoints.confirmEnroll:
          final data = request.data as Map<String, dynamic>;
          expect(data['teamId'], 69840);
          expect(data['countNumber'], 3);
          expect(data['maleNumber'], 2);
          expect(data['femaleNumber'], 1);
          expect(data['teamNumber'], 1);
          expect(data['attendNumber'], 3);
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': '报名请求已接收，正在处理中',
          });
        case ApiEndpoints.enrollResult:
          expect(request.queryParameters, {'activityId': '41032'});
          return jsonResponse({'code': 0, 'message': '成功', 'data': '报名成功'});
      }
      fail('Unexpected request: ${request.path}');
    });
    final now = DateTime.now();
    final enrollable = ActivityDetailSnapshot(
      activity: snapshot.activity.copyWith(
        startsAt: now.add(const Duration(hours: 2)),
        endsAt: now.add(const Duration(hours: 3)),
        enrollBeginAt: now.subtract(const Duration(hours: 1)),
        enrollEndAt: now.add(const Duration(hours: 1)),
      ),
      enrollment: const EnrollmentInfo(isEnroll: true, statusName: '未报名'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'test-open',
              littleOpenId: 'test-little',
              jwtToken: 'test-token',
            ),
          ),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => enrollable,
          ),
          currentUserProvider.overrideWith(_TestCurrentUser.new),
        ],
        child: const MaterialApp(home: ActivityDetailPage(id: '41032')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('立即报名'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('选择报名团队'), findsOneWidget);
    expect(find.text('测试团队'), findsOneWidget);
    expect(find.textContaining('队长：队长'), findsOneWidget);
    // The team sheet slides in from the bottom: its rows are below the
    // viewport mid-entrance (the tap would miss), so let it finish
    // entering before tapping the row.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('测试团队'));
    // The team sheet exits (~300ms), then the runner resumes, verifies
    // scope and pushes the confirm sheet, which slides in (~300ms). Two
    // 500ms pumps cover the whole chain; the confirm button is then
    // on-screen. (No pumpAndSettle here: the submitting spinner hangs it.)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('确认报名'), findsNWidgets(2));
    expect(find.text('确认使用团队“测试团队”报名该活动？'), findsOneWidget);
    // The confirm sheet slides in from the bottom; let its action buttons
    // finish entering before tapping.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(TextButton, '确认报名'));
    await tester.pumpAndSettle();

    expect(
      requestedPaths,
      containsAllInOrder([
        ApiEndpoints.enrollType,
        ApiEndpoints.teamList,
        ApiEndpoints.teamVerifyScope,
        ApiEndpoints.verifyEnroll,
        ApiEndpoints.confirmEnroll,
        ApiEndpoints.enrollResult,
      ]),
    );
    expect(find.text('选择报名团队'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _EmptyCurrentUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;

  @override
  Future<void> refresh({bool force = false}) async {}
}

class _TestCurrentUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => const UserModel(userId: 1001, sex: 1);

  @override
  Future<void> refresh({bool force = false}) async {}
}
