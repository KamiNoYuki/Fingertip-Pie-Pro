import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/app/router/app_router.dart';
import 'package:fingertip_pie/app/router/route_names.dart';
import 'package:fingertip_pie/app/theme/app_spacing.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/domain/activity_business_state.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_status_badge.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_tag_list.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/ranked_activity_grid.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

class _LabelsAndroidBinding extends IntegrationTestWidgetsFlutterBinding {
  final exceptions = <String>[];

  @override
  void reportExceptionNoticed(FlutterErrorDetails exception) {
    exceptions.add(exception.toString());
    super.reportExceptionNoticed(exception);
  }
}

void main() {
  const runId = String.fromEnvironment('LABELS_NATIVE_RUN_ID');
  if (!Platform.isAndroid || !RegExp(r'^labels-\d+$').hasMatch(runId)) {
    throw StateError('Android and LABELS_NATIVE_RUN_ID are required');
  }
  final binding = _LabelsAndroidBinding();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final output = Directory(
    '${Directory.systemTemp.path}/activity-labels-native',
  )..createSync(recursive: true);
  final report = <String, dynamic>{
    'runId': runId,
    'stage': 'bootstrap',
    'passed': false,
    'checks': <String>[],
    'screenshots': <String>[],
    'exceptions': binding.exceptions,
  };
  void save() =>
      File('${output.path}/result.json')
          .writeAsStringSync(jsonEncode(report), flush: true);
  void check(WidgetTester tester, String name) {
    expect(tester.takeException(), isNull, reason: name);
    (report['checks'] as List<String>).add(name);
    save();
  }

  save();
  tearDownAll(() {
    report['frameworkFailures'] = binding.failureMethodsDetails
        .map((failure) => '$failure')
        .toList();
    report['passed'] =
        binding.failureMethodsDetails.isEmpty && binding.exceptions.isEmpty;
    report['stage'] = 'complete';
    save();
    binding.reportData = report;
  });

  final root = GlobalKey();
  final now = DateTime(2026, 10, 25, 10);
  final activity = Activity(
    id: 'android-labels-fixture',
    title: '校园周末运动与文化体验',
    location: '校园活动中心',
    status: 4,
    statusName: '待开始',
    startsAt: now.add(const Duration(days: 1)),
    endsAt: now.add(const Duration(days: 1, hours: 2)),
    participates: true,
    labels: const ['体育运动', '养成教育', '校园文化', '志愿服务', '讲座', '竞赛'],
  );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool dark = false,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      RepaintBoundary(
        key: root,
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.space4),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> capture(String name) async {
    final boundary =
        root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      final path = '${output.path}/$name.png';
      await File(path).writeAsBytes(data.buffer.asUint8List());
      (report['screenshots'] as List<String>).add(path);
      save();
    } finally {
      image.dispose();
    }
  }

  int expectTags(WidgetTester tester, List<String> labels) {
    final row = find.byType(ActivityTagList);
    final badges = find.descendant(of: row, matching: find.byType(AppBadge));
    final rendered = tester.widgetList<AppBadge>(badges).toList();
    final overflow = rendered.last.label.startsWith('+');
    final visible = rendered.length - (overflow ? 1 : 0);
    expect(
      rendered.take(visible).map((badge) => badge.label),
      labels.take(visible),
    );
    if (overflow) expect(rendered.last.label, '+${labels.length - visible}');
    if (!overflow) expect(visible, labels.length);
    final bounds = tester.getRect(row);
    for (var i = 0; i < rendered.length; i++) {
      final rect = tester.getRect(badges.at(i));
      expect(rect.left, greaterThanOrEqualTo(bounds.left - .01));
      expect(rect.right, lessThanOrEqualTo(bounds.right + .01));
      expect(rect.center.dy, closeTo(tester.getCenter(badges.first).dy, .01));
      final text = find.descendant(
        of: badges.at(i),
        matching: find.byType(RichText),
      );
      expect(
        tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
        isFalse,
      );
    }
    return visible;
  }

  testWidgets('Android activity state order and full line labels', (
    tester,
  ) async {
    report['stage'] = 'portrait-cards';
    save();
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        for (final short in [false, true]) {
          final name =
              '${dark ? 'dark' : 'light'}-${scale.toInt()}-${short ? 'short' : 'overflow'}';
          final labels = short
              ? ['公益', '讲座', '竞赛', '体育', '文化', '实践']
              : activity.labels;
          var taps = 0;
          await pump(
            tester,
            ActivityCard(
              activity: activity.copyWith(labels: labels),
              now: () => now,
              onTap: () => taps++,
            ),
            dark: dark,
            scale: scale,
          );
          expect(
            tester
                .widgetList<ActivityStatusBadge>(
                  find.byType(ActivityStatusBadge),
                )
                .map((badge) => badge.label),
            ['已报名'],
          );
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.label?.startsWith(
                        '${activity.title}，已报名，活动时间：',
                      ) ==
                      true,
            ),
            findsOneWidget,
          );
          check(
            tester,
            '$name: personal state remains while unconfirmed registration end hides activity state',
          );
          final visible = expectTags(tester, labels);
          if (scale == 1 && short) expect(visible, labels.length);
          if (scale == 1 && !short) expect(visible, greaterThan(2));
          check(
            tester,
            '$name: whole labels on one line with accurate hidden count',
          );
          await capture(name);
          await tester.tap(find.text(activity.title));
          await tester.pumpAndSettle();
          expect(taps, 1);
          check(tester, '$name: one card activation');
        }
      }
    }
  });

  testWidgets('Android label boundaries and continuous available width', (
    tester,
  ) async {
    report['stage'] = 'label-boundaries';
    save();
    await pump(
      tester,
      ActivityCard(
        activity: activity.copyWith(participates: false),
        now: () => now,
      ),
    );
    expect(
      tester
          .widgetList<ActivityStatusBadge>(find.byType(ActivityStatusBadge))
          .map((badge) => badge.label),
      <String>[],
    );
    check(
      tester,
      'absent personal state and unconfirmed registration end hide status badges',
    );
    await pump(
      tester,
      ActivityCard(
        activity: activity.copyWith(labels: []),
        now: () => now,
      ),
    );
    expect(find.byType(ActivityTagList), findsNothing);
    check(tester, 'empty labels hide the tag row');

    const tags = [
      ActivityTag('公益', ActivityTagType.education),
      ActivityTag('公益', ActivityTagType.education),
      ActivityTag(' ', ActivityTagType.education),
      ActivityTag('讲座', ActivityTagType.education),
      ActivityTag('竞赛', ActivityTagType.education),
      ActivityTag('体育', ActivityTagType.education),
      ActivityTag('文化', ActivityTagType.education),
      ActivityTag('实践', ActivityTagType.education),
    ];
    var steps = 0;
    for (final width in [
      for (var w = 64; w <= 304; w += 8) w,
      for (var w = 304; w >= 64; w -= 8) w,
    ]) {
      await pump(
        tester,
        SizedBox(
          width: width.toDouble(),
          child: ActivityTagList(
            tags: tags,
            maxVisible: tags.length,
            singleLine: true,
          ),
        ),
      );
      expectTags(tester, ['公益', '讲座', '竞赛', '体育', '文化', '实践']);
      expect(tester.takeException(), isNull, reason: 'width=$width');
      steps++;
    }
    report['resizeSteps'] = steps;
    check(
      tester,
      'trimmed deduplicated labels survive $steps continuous width steps',
    );
    await pump(
      tester,
      const ActivityTagList(tags: tags, maxVisible: 2, singleLine: true),
    );
    expect(find.text('+4'), findsOneWidget);
    check(tester, 'explicit two-tag callers retain their limit');
    await pump(
      tester,
      ActivityTagList(
        tags: [
          ActivityTag('校园文化' * 20, ActivityTagType.category),
          for (var i = 0; i < 11; i++)
            ActivityTag('标签$i', ActivityTagType.education),
        ],
        maxVisible: 12,
        singleLine: true,
      ),
    );
    expect(find.byType(AppBadge), findsOneWidget);
    expect(find.text('+12'), findsOneWidget);
    check(tester, 'long first tag folds all twelve tags');

    const exactTags = [
      ActivityTag('校园文化', ActivityTagType.category),
      ActivityTag('i', ActivityTagType.education),
    ];
    await pump(
      tester,
      const ActivityTagList(tags: exactTags, singleLine: true),
    );
    final badges = find.byType(AppBadge);
    final exactWidth =
        tester.getSize(badges.at(0)).width +
        tester.getSize(badges.at(1)).width +
        AppSpacing.space1;
    await pump(
      tester,
      SizedBox(
        width: exactWidth,
        child: const ActivityTagList(tags: exactTags, singleLine: true),
      ),
    );
    expect(find.text('i'), findsOneWidget);
    expect(find.text('+2'), findsNothing);
    check(tester, 'exactly fitting short suffix is never folded early');
  });

  testWidgets('Android real landscape retains a full tag line', (tester) async {
    report['stage'] = 'landscape-cards';
    save();
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
      ]);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
      await tester.pumpAndSettle();
      expect(
        tester.view.physicalSize.width,
        greaterThan(tester.view.physicalSize.height),
      );
      for (final dark in [false, true]) {
        await pump(
          tester,
          ActivityCard(activity: activity, now: () => now),
          dark: dark,
        );
        expect(expectTags(tester, activity.labels), activity.labels.length);
        await capture('${dark ? 'dark' : 'light'}-landscape');
        check(
          tester,
          '${dark ? 'dark' : 'light'}: real landscape displays all six tags',
        );
      }
    } finally {
      await SystemChrome.setPreferredOrientations([]);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Android independent registration reminder and live clock boundary', (
    tester,
  ) async {
    report['stage'] = 'registration-reminder';
    save();
    final pending = activity.copyWith(
      participates: false,
      enrollBeginAt: now.add(const Duration(minutes: 5)),
      enrollEndAt: now.add(const Duration(hours: 1)),
      canEnroll: false,
    );
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        for (final variant in ActivityCardVariant.values) {
          var taps = 0;
          await pump(
            tester,
            ActivityCard(
              activity: pending,
              variant: variant,
              now: () => now,
              onTap: () => taps++,
            ),
            dark: dark,
            scale: scale,
          );
          final badges = find.byType(ActivityStatusBadge);
          expect(
            tester
                .widgetList<ActivityStatusBadge>(badges)
                .map((badge) => badge.label),
            ['即将开始报名'],
          );
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.label?.contains('即将开始报名，活动时间：') == true,
            ),
            findsOneWidget,
          );
          final cardBounds = tester.getRect(find.byType(ActivityCard));
          for (final element in badges.evaluate()) {
            final badge = find.byWidget(element.widget);
            final bounds = tester.getRect(badge);
            expect(bounds.left, greaterThanOrEqualTo(cardBounds.left));
            expect(bounds.right, lessThanOrEqualTo(cardBounds.right));
            final text = find.descendant(
              of: badge,
              matching: find.byType(RichText),
            );
            expect(
              tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
              isFalse,
            );
          }
          await tester.tapAt(tester.getCenter(find.text('即将开始报名')));
          expect(taps, 1);
          await tester.pumpAndSettle();
          check(
            tester,
            'reminder $dark/$scale/$variant: order, complete text, semantics, one tap',
          );
          if (variant == ActivityCardVariant.normal) {
            await capture(
              'reminder-${dark ? 'dark' : 'light'}-${scale.toInt()}x',
            );
          }
        }
      }
    }
    for (final candidate in [
      pending.copyWith(participates: true),
      pending.copyWith(status: 5, statusName: '进行中'),
      pending.copyWith(status: 6, statusName: '完结审核中'),
      pending.copyWith(status: 8, statusName: '已完结'),
      pending.copyWith(status: 99, statusName: '扩展状态'),
      pending.copyWith(enrollBeginAt: null),
      pending.copyWith(enrollEndAt: now),
      pending.copyWith(
        enrollBeginAt: now.add(const Duration(hours: 24, milliseconds: 1)),
        enrollEndAt: now.add(const Duration(hours: 26)),
      ),
    ]) {
      await pump(tester, ActivityCard(activity: candidate, now: () => now));
      expect(find.text('即将开始报名'), findsNothing);
    }
    check(
      tester,
      'registered, ongoing, terminal, unknown, invalid and distant data suppress reminder',
    );

    var reminderResizeSteps = 0;
    for (final width in [
      for (var w = 240; w <= 328; w += 8) w,
      for (var w = 328; w >= 240; w -= 8) w,
    ]) {
      await pump(
        tester,
        SizedBox(
          width: width.toDouble(),
          child: ActivityCard(activity: pending, now: () => now),
        ),
        scale: 2,
      );
      expect(find.text('待开始'), findsNothing);
      final reminder = find.text('即将开始报名');
      expect(reminder, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(reminder).didExceedMaxLines,
        isFalse,
      );
      expect(tester.takeException(), isNull, reason: 'reminder width=$width');
      reminderResizeSteps++;
    }
    report['reminderResizeSteps'] = reminderResizeSteps;
    check(
      tester,
      'reminder stays readable during $reminderResizeSteps two-times-font width steps',
    );
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
      ]);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
      for (final dark in [false, true]) {
        await pump(
          tester,
          ActivityCard(activity: pending, now: () => now),
          dark: dark,
        );
        expect(
          tester.view.physicalSize.width,
          greaterThan(tester.view.physicalSize.height),
        );
        expect(find.text('待开始'), findsNothing);
        expect(find.text('即将开始报名'), findsOneWidget);
        await capture('reminder-${dark ? 'dark' : 'light'}-landscape');
        check(
          tester,
          'reminder displays before registration without server status in real landscape $dark',
        );
      }
    } finally {
      await SystemChrome.setPreferredOrientations([]);
    }

    final wallClock = DateTime.now();
    final opens = wallClock.add(const Duration(seconds: 4));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                RankedActivityGrid(
                  activities: [
                    pending.copyWith(
                      startsAt: wallClock.add(const Duration(days: 1)),
                      endsAt: wallClock.add(const Duration(days: 1, hours: 2)),
                      enrollBeginAt: opens,
                      enrollEndAt: opens.add(const Duration(hours: 1)),
                    ),
                  ],
                  onTap: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('即将开始报名'), findsOneWidget);
    final deadline = opens.add(const Duration(seconds: 3));
    while (DateTime.now().isBefore(
          opens.add(const Duration(milliseconds: 200)),
        ) &&
        DateTime.now().isBefore(deadline)) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await tester.pump();
    expect(find.text('待开始'), findsNothing);
    expect(find.text('报名进行中'), findsOneWidget);
    expect(find.text('即将开始报名'), findsNothing);
    report['wallClockBoundary'] = {
      'opens': opens.toIso8601String(),
      'observed': DateTime.now().toIso8601String(),
    };
    check(
      tester,
      'real Android clock removes reminder at opening without a user action',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Android existing session live home and plaza keep server labels',
    (tester) async {
      report['stage'] = 'real-http-reminder';
      save();
      final container = ProviderContainer();
      final requests = <Map<String, dynamic>>[];
      final names = <String, String>{};
      report['liveRequests'] = requests;
      container
          .read(dioClientProvider)
          .dio
          .interceptors
          .insert(
            0,
            InterceptorsWrapper(
              onRequest: (request, handler) {
                final allowed = {
                  'GET ${ApiEndpoints.userInfo}',
                  'POST ${ApiEndpoints.myActivities}',
                  'POST ${ApiEndpoints.activityList}',
                };
                if (!allowed.contains('${request.method} ${request.path}')) {
                  handler.reject(
                    DioException(
                      requestOptions: request,
                      error: 'Card validation allows only read-only user and list requests',
                    ),
                  );
                  return;
                }
                request.extra['reminderReportIndex'] = requests.length;
                requests.add({'method': request.method, 'path': request.path});
                handler.next(request);
              },
              onResponse: (response, handler) {
                final row =
                    requests[response
                            .requestOptions
                            .extra['reminderReportIndex']
                        as int];
                row['http'] = response.statusCode;
                row['code'] = response.data is Map
                    ? response.data['code']
                    : null;
                final data = response.data is Map
                    ? response.data['data']
                    : null;
                if (data is Map && data['records'] is List) {
                  for (final item in data['records']) {
                    if (item is Map) {
                      names['${response.requestOptions.path}:${item['id']}'] =
                          '${item['statusName'] ?? ''}'.trim();
                    }
                  }
                }
                save();
                handler.next(response);
              },
            ),
          );
      Future<void> waitUntil(bool Function() condition) async {
        final deadline = DateTime.now().add(const Duration(seconds: 60));
        while (!condition() && DateTime.now().isBefore(deadline)) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump();
        }
        expect(condition(), isTrue);
      }

      final comparisons = <Map<String, dynamic>>[];
      report['liveComparisons'] = comparisons;
      void compareCards(String endpoint) {
        final cards = tester
            .widgetList<ActivityCard>(find.byType(ActivityCard))
            .where((card) => !card.activity.id.startsWith('placeholder-'))
            .toList();
        expect(cards, isNotEmpty);
        for (final card in cards) {
          final name = names['$endpoint:${card.activity.id}'];
          expect(name, isNotNull);
          final p = card.businessState!.presentation!;
          expect(p.label, name!.isEmpty ? '状态待确认' : name);
          final badges = tester
              .widgetList<ActivityStatusBadge>(
                find.descendant(
                  of: find.byWidget(card),
                  matching: find.byType(ActivityStatusBadge),
                ),
              )
              .map((badge) => badge.label)
              .toList();
          expect(badges, [
            if (p.registrationReminderLabel != null)
              p.registrationReminderLabel,
            if (p.personalLabel != null) p.personalLabel,
            if (card.businessState!.registrationTimeState ==
                RegistrationTimeState.ended)
              p.label,
          ]);
          comparisons.add({
            'view': endpoint,
            'id': card.activity.id,
            'serverStatus': name,
            'badges': badges,
          });
        }
      }

      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(key: root, child: const FingertipPiePro()),
          ),
        );
        await waitUntil(() => !container.read(authProvider).isLoading);
        expect(
          container.read(authProvider).asData?.value,
          isNotNull,
          reason: 'Reuse existing device session without replacing the account',
        );
        await waitUntil(
          () => tester
              .widgetList<ActivityCard>(find.byType(ActivityCard))
              .any((card) => !card.activity.id.startsWith('placeholder-')),
        );
        compareCards(ApiEndpoints.myActivities);
        await capture('reminder-live-home');
        check(tester, 'real existing session home preserves raw server labels');
        container.read(appRouterProvider).go(RouteNames.activity);
        await tester.pump();
        await waitUntil(
          () =>
              requests.any(
                (row) =>
                    row['path'] == ApiEndpoints.activityList &&
                    row['code'] == 0,
              ) &&
              tester
                  .widgetList<ActivityCard>(find.byType(ActivityCard))
                  .any((card) => !card.activity.id.startsWith('placeholder-')),
        );
        compareCards(ApiEndpoints.activityList);
        await capture('reminder-live-plaza');
        check(
          tester,
          'real plaza renders independent reminders beside server labels',
        );
        final completedReads = requests
            .where(
              (row) =>
                  row['path'] == ApiEndpoints.activityList &&
                  row['code'] == 0,
            )
            .length;
        await tester.drag(
          find.byType(CustomScrollView).last,
          const Offset(0, 650),
        );
        await tester.pump();
        await waitUntil(
          () =>
              requests
                  .where(
                    (row) =>
                        row['path'] == ApiEndpoints.activityList &&
                        row['code'] == 0,
                  )
                  .length >
              completedReads,
        );
        await waitUntil(
          () => tester
              .widgetList<ActivityCard>(find.byType(ActivityCard))
              .any((card) => !card.activity.id.startsWith('placeholder-')),
        );
        compareCards(ApiEndpoints.activityList);
        await capture('reminder-live-refreshed');
        check(
          tester,
          'real pull-to-refresh preserves independent reminders and raw server status',
        );
        expect(requests, isNotEmpty);
        expect(
          requests.every((row) => row['http'] == 200 && row['code'] == 0),
          isTrue,
        );
        report['livePassed'] = true;
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      }
    },
  );
}
