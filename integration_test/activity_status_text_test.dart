import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/app/router/app_router.dart';
import 'package:fingertip_pie/app/router/route_names.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_business_state.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_status_badge.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';

import '../test/support/memory_registration_preferences.dart';
import '../test/support/stub_adapter.dart';

String _label(dynamic name) =>
    name is String && name.trim().isNotEmpty ? name.trim() : '状态待确认';

void main() {
  const runId = String.fromEnvironment('STATUS_RUN_ID');
  if (!RegExp(r'^status-\d+$').hasMatch(runId)) {
    throw StateError('STATUS_RUN_ID is required');
  }
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final output = Directory(
    '${Directory.systemTemp.path}/activity-status-native',
  )..createSync(recursive: true);
  final report = <String, dynamic>{
    'runId': runId,
    'stage': 'bootstrap',
    'passed': false,
    'realPassed': false,
    'fixturePassed': false,
    'checks': <String>[],
    'screenshots': <String>[],
    'realRequests': <Map<String, dynamic>>[],
    'fixtureRequests': <String>[],
    'statusComparisons': <Map<String, dynamic>>[],
  };
  void save() =>
      File('${output.path}/result.json')
          .writeAsStringSync(jsonEncode(report), flush: true);
  void stage(String value) {
    report['stage'] = value;
    save();
  }

  void check(WidgetTester tester, String name) {
    expect(tester.takeException(), isNull, reason: name);
    (report['checks'] as List<String>).add(name);
    save();
  }

  List<ActivityCard> loadedCards(WidgetTester tester) => tester
      .widgetList<ActivityCard>(find.byType(ActivityCard))
      .where((card) => !card.activity.id.startsWith('placeholder-'))
      .toList();

  Future<void> waitFor(
    WidgetTester tester,
    bool Function() ready,
    String name,
  ) async {
    final elapsed = Stopwatch()..start();
    while (!ready()) {
      if (elapsed.elapsed > const Duration(seconds: 55)) {
        throw TestFailure('Timed out: $name');
      }
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull, reason: name);
    }
    await tester.pump(const Duration(milliseconds: 300));
    check(tester, name);
  }

  Future<void> capture(WidgetTester tester, GlobalKey root, String name) async {
    await tester.pump(const Duration(milliseconds: 300));
    final boundary =
        root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('${output.path}/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
    (report['screenshots'] as List<String>).add('${output.path}/$name.png');
    save();
  }

  save();
  tearDownAll(() {
    report['frameworkFailures'] = binding.failureMethodsDetails
        .map((failure) => '$failure')
        .toList();
    report['passed'] =
        report['realPassed'] == true &&
        report['fixturePassed'] == true &&
        binding.failureMethodsDetails.isEmpty;
    stage('complete');
    binding.reportData = report;
  });

  testWidgets('Android real server status text and read-only navigation', (
    tester,
  ) async {
    stage('real-http');
    final container = ProviderContainer();
    final root = GlobalKey();
    final requests = report['realRequests'] as List<Map<String, dynamic>>;
    final names = <String, dynamic>{};
    final comparisons =
        report['statusComparisons'] as List<Map<String, dynamic>>;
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
                'GET ${ApiEndpoints.activityDetail}',
                'GET ${ApiEndpoints.myApplicantInfo}',
                'GET ${ApiEndpoints.enrollType}',
                'GET ${ApiEndpoints.checkCancelable}',
              };
              if (!allowed.contains('${request.method} ${request.path}')) {
                handler.reject(
                  DioException(
                    requestOptions: request,
                    error: 'Status regression forbids business writes',
                  ),
                );
                return;
              }
              requests.add({
                'path': request.path,
                'method': request.method,
                if (request.path == ApiEndpoints.activityList)
                  'queryStatus': request.data['status'],
              });
              request.extra['statusReportIndex'] = requests.length - 1;
              handler.next(request);
            },
            onResponse: (response, handler) {
              final request = response.requestOptions;
              final row = requests[request.extra['statusReportIndex'] as int];
              row['http'] = response.statusCode;
              row['code'] = response.data is Map ? response.data['code'] : null;
              row['signed'] = request.headers['user-sign'] != null;
              row['androidAgent'] = '${request.headers['user-agent']}'.contains(
                'Android',
              );
              final data = response.data is Map ? response.data['data'] : null;
              if (request.path == ApiEndpoints.activityDetail && data is Map) {
                names['${request.path}:${data['id']}'] = data['statusName'];
              } else if (data is Map && data['records'] is List) {
                for (final item in data['records']) {
                  if (item is Map) {
                    names['${request.path}:${item['id']}'] = item['statusName'];
                  }
                }
              }
              save();
              handler.next(response);
            },
          ),
        );
    void cardsMatch(String endpoint) {
      final cards = loadedCards(tester);
      expect(cards, isNotEmpty);
      for (final card in cards) {
        final key = '$endpoint:${card.activity.id}';
        expect(names.containsKey(key), isTrue);
        final expected = _label(names[key]);
        final actual = card.businessState!.presentation!.label;
        expect(actual, expected);
        comparisons.add({
          'view': endpoint,
          'id': card.activity.id,
          'serverName': names[key],
          'display': actual,
        });
      }
    }

    void detailMatches(String id) {
      final key = '${ApiEndpoints.activityDetail}:$id';
      expect(names.containsKey(key), isTrue);
      final badge = tester.widget<ActivityStatusBadge>(
        find.byType(ActivityStatusBadge),
      );
      expect(badge.label, _label(names[key]));
      comparisons.add({
        'view': 'detail',
        'id': id,
        'serverName': names[key],
        'display': badge.label,
      });
    }

    int detailReads() => requests
        .where((row) => row['path'] == ApiEndpoints.activityDetail)
        .length;
    try {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(key: root, child: const FingertipPiePro()),
        ),
      );
      await waitFor(
        tester,
        () => !container.read(authProvider).isLoading,
        'real-session-loaded',
      );
      expect(container.read(authProvider).hasError, isFalse);
      report['usedExistingSession'] =
          container.read(authProvider).asData?.value != null;
      expect(
        report['usedExistingSession'],
        isTrue,
        reason: 'Keep the existing device session; do not log in a replacement account',
      );
      await waitFor(
        tester,
        () =>
            find.byType(HomePage).evaluate().isNotEmpty &&
            loadedCards(tester).isNotEmpty,
        'real-home-cards',
      );
      cardsMatch(ApiEndpoints.myActivities);
      check(tester, 'real-home-raw-status-match');
      await capture(tester, root, 'real-home');
      final router = container.read(appRouterProvider);
      router.go(RouteNames.activity);
      await waitFor(
        tester,
        () =>
            find.byType(ActivityPage).evaluate().isNotEmpty &&
            loadedCards(tester).isNotEmpty,
        'real-square-cards',
      );
      cardsMatch(ApiEndpoints.activityList);
      check(tester, 'real-square-raw-status-match');
      await capture(tester, root, 'real-square');
      await tester.tap(find.byKey(const Key('activityStatusMenu')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.descendant(
          of: find.byType(MenuItemButton),
          matching: find.text('已结束'),
        ),
        findsNothing,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(MenuItemButton),
          matching: find.text('已完结'),
        ),
      );
      await waitFor(
        tester,
        () =>
            requests.any(
              (row) => row['queryStatus'] == 8 && row['http'] == 200,
            ) &&
            loadedCards(tester).isNotEmpty,
        'real-completed-filter',
      );
      cardsMatch(ApiEndpoints.activityList);
      expect(find.text('已完结'), findsWidgets);
      check(tester, 'real-filter-status-eight');
      await capture(tester, root, 'real-completed');
      final card = loadedCards(tester).first;
      final id = card.activity.id;
      await tester.tap(find.byKey(ValueKey('activity-$id')));
      final provider = activityDetailSnapshotProvider(id);
      await waitFor(
        tester,
        () =>
            find.byType(ActivityDetailPage).evaluate().isNotEmpty &&
            container.read(provider).hasValue &&
            !container.read(provider).isLoading,
        'real-detail-loaded',
      );
      expect(container.read(provider).hasError, isFalse);
      detailMatches(id);
      check(tester, 'real-detail-raw-status-match');
      await capture(tester, root, 'real-detail');
      await tester.pump(const Duration(milliseconds: 2400));
      final before = detailReads();
      final indicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      final refresh = indicator.onRefresh();
      final duplicate = indicator.onRefresh();
      await waitFor(
        tester,
        () => detailReads() > before && !container.read(provider).isLoading,
        'real-refresh-loaded',
      );
      await refresh;
      await duplicate;
      expect(detailReads(), before + 1);
      detailMatches(id);
      check(tester, 'real-duplicate-refresh-single-read');
      await capture(tester, root, 'real-refreshed');
      stage('await-system-back');
      await waitFor(
        tester,
        () => find.byType(ActivityDetailPage).evaluate().isEmpty,
        'real-android-system-back',
      );
      expect(find.byType(ActivityPage), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2400));
      await tester.tap(find.byKey(ValueKey('activity-$id')));
      await waitFor(
        tester,
        () =>
            detailReads() > before + 1 &&
            container.read(provider).hasValue &&
            !container.read(provider).isLoading,
        'real-detail-reentry',
      );
      detailMatches(id);
      check(tester, 'real-reentry-raw-status-match');
      expect(
        requests.every(
          (row) =>
              row['http'] == 200 &&
              row['code'] == 0 &&
              row['signed'] == true &&
              row['androidAgent'] == true,
        ),
        isTrue,
      );
      check(tester, 'real-http-signatures-and-android-agent');
      report['realPassed'] = true;
    } catch (error, stack) {
      report['realError'] = '$error';
      report['realStack'] = '$stack';
      await capture(tester, root, 'real-failure');
      rethrow;
    } finally {
      save();
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets(
    'Android isolated status fields boundaries errors and accessibility',
    (tester) async {
      stage('fixture');
      final root = GlobalKey();
      var clock = DateTime.now();
      var dark = false;
      var scale = 1.0;
      var narrow = false;
      var listMode = true;
      var fail = true;
      var empty = false;
      var registered = false;
      var detailCalls = 0;
      var listCalls = 0;
      final data = <String, dynamic>{
        'id': 70001,
        'name': '原生状态验收活动',
        'status': 4,
        'statusName': '待开始',
        'beginTime': clock.add(const Duration(days: 1)).toIso8601String(),
        'endTime': clock
            .add(const Duration(days: 1, hours: 2))
            .toIso8601String(),
        'enrollBeginTime': clock
            .subtract(const Duration(days: 2))
            .toIso8601String(),
        'enrollEndTime': clock
            .subtract(const Duration(hours: 1))
            .toIso8601String(),
        'totalNumber': 100,
        'applicantsNumber': 100,
        'isEnroll': false,
        'isParticipate': false,
        'isCancel': 0,
      };
      final paths = report['fixtureRequests'] as List<String>;
      final dio = Dio()
        ..httpClientAdapter = StubAdapter((request) {
          paths.add(request.path);
          if (request.path == ApiEndpoints.activityList) {
            listCalls++;
            return jsonResponse(
              fail
                  ? {'code': 1, 'message': '隔离列表失败'}
                  : {
                      'code': 0,
                      'data': {
                        'records': empty ? [] : [data],
                        'current': 1,
                        'pages': 1,
                        'total': empty ? 0 : 1,
                      },
                    },
            );
          }
          if (request.path == ApiEndpoints.myApplicantInfo) {
            return jsonResponse({
              'code': 0,
              'data': {
                'status': registered ? 2 : '',
                'statusName': registered ? '报名通过' : '未报名',
                'isEnroll': false,
              },
            });
          }
          expectSync(request.path, ApiEndpoints.activityDetail);
          detailCalls++;
          return jsonResponse(
            fail ? {'code': 1, 'message': '隔离详情失败'} : {'code': 0, 'data': data},
          );
        });
      final container = ProviderContainer(
        overrides: [
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'native-status-fixture',
              littleOpenId: '',
              jwtToken: 'fixture',
            ),
          ),
          currentUserProvider.overrideWithBuild((_, _) async => null),
          activityRegistrationNowProvider.overrideWithValue(() => clock),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: MemoryRegistrationPreferences()),
          ),
        ],
      );
      late StateSetter rebuild;
      final provider = activityDetailSnapshotProvider('70001');
      Future<void> reloadList(String name) async {
        final before = listCalls;
        container.invalidate(activityPageProvider(const ActivityQuery()));
        await waitFor(
          tester,
          () => listCalls > before && loadedCards(tester).isNotEmpty,
          name,
        );
      }

      Future<void> refreshDetail(
        String name, {
        bool error = false,
        bool duplicate = false,
      }) async {
        final before = detailCalls;
        final indicator = tester.widget<RefreshIndicator>(
          find.byType(RefreshIndicator),
        );
        final request = indicator.onRefresh();
        final second = duplicate ? indicator.onRefresh() : null;
        await waitFor(
          tester,
          () => detailCalls > before && !container.read(provider).isLoading,
          name,
        );
        await request;
        if (second != null) await second;
        expect(detailCalls, before + 1);
        expect(container.read(provider).hasError, error);
      }

      void detailMatches() {
        final badge = tester.widget<ActivityStatusBadge>(
          find.byType(ActivityStatusBadge),
        );
        expect(badge.label, _label(data['statusName']));
        if (data['status'] == 4 ||
            data['status'] == 7 ||
            _label(data['statusName']) == '状态待确认') {
          expect(badge.type, ActivityStatusBadgeType.neutral);
        }
      }

      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(
              key: root,
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return Center(
                    child: SizedBox(
                      width: narrow ? 320 : null,
                      child: MaterialApp(
                        theme: dark ? AppTheme.dark : AppTheme.light,
                        builder: (context, child) => MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            textScaler: TextScaler.linear(scale),
                            size: Size(
                              narrow ? 320 : MediaQuery.sizeOf(context).width,
                              MediaQuery.sizeOf(context).height,
                            ),
                          ),
                          child: child!,
                        ),
                        home: listMode
                            ? const ActivityPage()
                            : const ActivityDetailPage(id: '70001'),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await waitFor(
          tester,
          () => find.text('无法加载活动，请检查网络后重试。').evaluate().isNotEmpty,
          'fixture-list-error',
        );
        fail = false;
        await tester.tap(find.text('重试'));
        await waitFor(
          tester,
          () => loadedCards(tester).isNotEmpty,
          'fixture-list-retry',
        );
        final cases = [
          (4, '待开始'),
          (5, '进行中'),
          (6, '完结审核中'),
          (8, '已完结'),
          (4, '服务器扩展状态'),
          (7, '未知代码但有名称'),
          (8, null),
          (4, ''),
        ];
        for (final (status, name) in cases) {
          data['status'] = status;
          data['statusName'] = name;
          await reloadList('fixture-list-$status-${name ?? 'null'}');
          final card = loadedCards(tester).single;
          expect(card.businessState!.presentation!.label, _label(name));
          check(tester, 'fixture-card-raw-$status-${name ?? 'null'}');
        }
        data['status'] = 4;
        data['statusName'] = '待开始';
        final boundary = DateTime.now();
        data['beginTime'] = boundary
            .add(const Duration(seconds: 4))
            .toIso8601String();
        data['endTime'] = boundary
            .add(const Duration(seconds: 9))
            .toIso8601String();
        await reloadList('fixture-native-boundary-start');
        for (final expected in [
          ActivityTimeState.inProgress,
          ActivityTimeState.ended,
        ]) {
          await waitFor(
            tester,
            () =>
                loadedCards(tester).single.businessState!.activityTimeState ==
                expected,
            'fixture-native-boundary-${expected.name}',
          );
          expect(
            loadedCards(tester).single.businessState!.presentation!.label,
            '待开始',
          );
        }
        check(tester, 'fixture-real-clock-keeps-server-name');
        await capture(tester, root, 'fixture-past-schedule');
        empty = true;
        container.invalidate(activityPageProvider(const ActivityQuery()));
        await waitFor(
          tester,
          () => find.text('暂时没有符合条件的活动').evaluate().isNotEmpty,
          'fixture-empty-list',
        );
        await capture(tester, root, 'fixture-empty');
        empty = false;
        registered = true;
        data['beginTime'] = clock
            .add(const Duration(days: 1))
            .toIso8601String();
        data['endTime'] = clock
            .add(const Duration(days: 1, hours: 2))
            .toIso8601String();
        rebuild(() => listMode = false);
        await waitFor(
          tester,
          () =>
              find.byType(ActivityDetailPage).evaluate().isNotEmpty &&
              container.read(provider).hasValue &&
              !container.read(provider).isLoading,
          'fixture-detail-ready',
        );
        detailMatches();
        check(tester, 'fixture-registered-closed-but-not-ended');
        await capture(tester, root, 'fixture-registered-pending');
        for (final (status, name) in cases) {
          data['status'] = status;
          data['statusName'] = name;
          await refreshDetail('fixture-detail-$status-${name ?? 'null'}');
          detailMatches();
          check(tester, 'fixture-detail-raw-$status-${name ?? 'null'}');
          if (status == 8 && name == '已完结') {
            await capture(tester, root, 'fixture-completed');
          }
        }
        fail = true;
        await refreshDetail('fixture-refresh-failure', error: true);
        expect(
          tester
              .widget<ActivityStatusBadge>(find.byType(ActivityStatusBadge))
              .label,
          '状态待确认',
        );
        check(tester, 'fixture-refresh-error-retains-server-state');
        fail = false;
        data['status'] = 4;
        data['statusName'] = List.filled(4, '服务器返回的长状态名称').join();
        await refreshDetail('fixture-refresh-new-name', duplicate: true);
        detailMatches();
        rebuild(() {
          dark = true;
          scale = 2;
          narrow = true;
        });
        await tester.pump(const Duration(milliseconds: 500));
        detailMatches();
        expect(find.text(data['statusName'] as String), findsOneWidget);
        check(tester, 'fixture-dark-2x-320dp-long-name');
        await capture(tester, root, 'fixture-long-dark');
        expect(
          paths.every(
            (path) =>
                path == ApiEndpoints.activityList ||
                path == ApiEndpoints.activityDetail ||
                path == ApiEndpoints.myApplicantInfo,
          ),
          isTrue,
        );
        check(tester, 'fixture-read-endpoints-only');
        report['fixturePassed'] = true;
      } catch (error, stack) {
        report['fixtureError'] = '$error';
        report['fixtureStack'] = '$stack';
        await capture(tester, root, 'fixture-failure');
        rethrow;
      } finally {
        save();
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        dio.close(force: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
