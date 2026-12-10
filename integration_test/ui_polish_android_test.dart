import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fingertip_pie/app/router/route_names.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/app/theme/proto_tokens.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/pages/profile_page.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _LocalUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => const UserModel(
    name: '测试同学',
    schoolName: '测试学校',
    majorName: '测试专业',
    studyNumber: '20260001',
  );

  @override
  Future<void> refresh({bool force = false}) async {}
}

class _SkipAutoUpdate extends UpdateAutoCheckDone {
  @override
  bool build() => true;
}

class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('This fixture only uses local data.');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('Android plaza gesture and detail and profile dividers', (
    tester,
  ) async {
    const runId = String.fromEnvironment(
      'UI_POLISH_RUN_ID',
      defaultValue: 'local',
    );
    expect(Platform.isAndroid, isTrue);
    final package = await PackageInfo.fromPlatform();
    expect(package.packageName, 'com.sho.fingertip.pie.pro.deliverytest');
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = _NoNetwork();
    addTearDown(() => HttpOverrides.global = previousOverrides);

    final now = DateTime.now();
    final activity = Activity(
      id: '1',
      title: '校园志愿服务测试活动',
      location: '校园活动中心',
      description: '本地活动详情示例',
      startsAt: now.add(const Duration(days: 2)),
      endsAt: now.add(const Duration(days: 3)),
      enrollBeginAt: now.add(const Duration(hours: 2)),
      enrollEndAt: now.add(const Duration(days: 1)),
      status: 4,
      statusName: '待开始',
      signInCount: 2,
      cancellationEnabled: 1,
      cancellationTimeLimitHours: 2,
      channel: '校内志愿服务中心',
    );
    final queries = <ActivityQuery>[];
    final theme = ValueNotifier(ThemeMode.light);
    final router = GoRouter(
      initialLocation: RouteNames.activity,
      routes: [
        GoRoute(
          path: RouteNames.activity,
          builder: (_, _) => const ActivityPage(),
        ),
        GoRoute(
          path: '${RouteNames.activity}/:id',
          builder: (_, state) =>
              ActivityDetailPage(id: state.pathParameters['id']!),
        ),
        GoRoute(
          path: RouteNames.profile,
          builder: (_, _) => const ProfilePage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(theme.dispose);
    final root = GlobalKey();
    final output = Directory('${Directory.systemTemp.path}/ui-polish-$runId')
      ..createSync(recursive: true);
    final captures = <String>[];

    Future<void> capture(String name) async {
      expect(tester.takeException(), isNull, reason: name);
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await File('${output.path}/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      captures.add(name);
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild((_, _) async => null),
          currentUserProvider.overrideWith(_LocalUser.new),
          updateAutoCheckDoneProvider.overrideWith(_SkipAutoUpdate.new),
          activityProvider.overrideWith((_) async => <Activity>[]),
          activityPageProvider.overrideWith((_, query) async {
            queries.add(query);
            return ActivityPageResult(
              records: [activity.copyWith(plate: query.plate)],
              current: 1,
              pages: 2,
              total: 2,
            );
          }),
          activityDetailSnapshotProvider.overrideWith(
            (_, _) async => ActivityDetailSnapshot(
              activity: activity,
              enrollment: const EnrollmentInfo(isEnroll: false),
            ),
          ),
        ],
        child: RepaintBoundary(
          key: root,
          child: ValueListenableBuilder(
            valueListenable: theme,
            builder: (_, mode, _) => MaterialApp.router(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              routerConfig: router,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final indicator = find.byKey(const Key('sideHit'));
    final picker = find.byKey(const Key('platePicker'));
    await tester.tap(indicator);
    await tester.pump();
    expect(find.byKey(const Key('plateHint')), findsOneWidget);
    expect(picker, findsNothing);

    final gesture = await tester.startGesture(tester.getCenter(indicator));
    await tester.pump(const Duration(milliseconds: 75));
    expect(picker, findsNothing);
    await tester.pump(const Duration(milliseconds: 150));
    expect(picker, findsOneWidget);
    await gesture.moveBy(const Offset(0, 30));
    await tester.pumpAndSettle();
    expect(queries.last.plate, 1);
    await capture('plaza-picker');
    await gesture.up();
    await tester.pumpAndSettle();
    expect(queries.last.plate, 2);

    await tester.tap(find.byKey(const Key('activityStatusMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('待报名').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('报名状态仅筛选已加载的活动'), findsNothing);
    expect(find.byKey(const Key('activityLoadMoreButton')), findsOneWidget);
    await capture('plaza-filter');

    await tester.tap(find.text(activity.title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('规则'));
    await tester.pumpAndSettle();
    final groupTitle = find.text('规则与说明');
    final group = find.ancestor(of: groupTitle, matching: _horizontalBorders);
    expect(groupTitle.hitTestable(), findsOneWidget);
    expect(group, findsOneWidget);
    expect(
      find.descendant(of: group, matching: _horizontalBorders),
      findsNothing,
    );
    await capture('detail-light');
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(group, findsOneWidget);
    expect(
      find.descendant(of: group, matching: _horizontalBorders),
      findsNothing,
    );
    await capture('detail-dark');

    router.go(RouteNames.profile);
    await tester.pumpAndSettle();
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      theme.value = mode;
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看资料'));
      await tester.pumpAndSettle();
      final title = find.text('个人资料');
      final tokens = tester.element(title).protoTokens;
      final heading = find.ancestor(of: title, matching: _horizontalBorders);
      final decoration =
          tester.widget<DecoratedBox>(heading).decoration as BoxDecoration;
      final bottom = (decoration.border! as Border).bottom;
      expect(bottom.color, tokens.profileDialogHeadBorder);
      expect(bottom.color.a, greaterThan(0));
      expect(
        tester.getBottomLeft(heading).dy,
        greaterThan(tester.getBottomLeft(title).dy),
      );
      await capture('profile-${mode.name}');
      await tester.tap(find.byTooltip('关闭个人资料'));
      await tester.pumpAndSettle();
      expect(title, findsNothing);
    }
    await File('${output.path}/result.json').writeAsString(
      jsonEncode({'run': runId, 'result': 'passed', 'captures': captures}),
    );
    debugPrint('UI_POLISH_ANDROID_PASS: $runId');
  });
}

final _horizontalBorders = find.byWidgetPredicate((widget) {
  if (widget case DecoratedBox(decoration: BoxDecoration(:final border))) {
    return border is Border &&
        border.left.style == BorderStyle.none &&
        border.right.style == BorderStyle.none &&
        (border.top.style == BorderStyle.solid ||
            border.bottom.style == BorderStyle.solid);
  }
  return false;
});
