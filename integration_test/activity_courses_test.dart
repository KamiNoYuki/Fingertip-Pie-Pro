import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/app/router/app_router.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';

import '../test/support/stub_adapter.dart';

class _EmptyUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

void main() {
  const runId = String.fromEnvironment('COURSE_RUN_ID');
  const encoded = String.fromEnvironment('COURSE_RESPONSE_BASE64');
  if (!RegExp(r'^courses-[0-9]+$').hasMatch(runId) || encoded.isEmpty) {
    throw StateError('COURSE_RUN_ID and COURSE_RESPONSE_BASE64 are required');
  }
  final source = utf8.decode(base64Decode(encoded));
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final output = Directory(
    '${Directory.systemTemp.path}/activity-courses-native',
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

  Future<void> waitFor(
    WidgetTester tester,
    bool Function() ready,
    String name,
  ) async {
    final clock = Stopwatch()..start();
    while (!ready()) {
      if (clock.elapsed > const Duration(seconds: 55)) {
        throw TestFailure('Timed out: $name');
      }
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull, reason: name);
    }
    await tester.pump(const Duration(milliseconds: 300));
    check(tester, name);
  }

  Future<void> show(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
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

  testWidgets('Android real activity 40021 courses and read-only refresh', (
    tester,
  ) async {
    stage('real-http');
    final container = ProviderContainer();
    final root = GlobalKey();
    final rows = report['realRequests'] as List<Map<String, dynamic>>;
    var allowLogin = false;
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
                'GET ${ApiEndpoints.activityDetail}',
                'GET ${ApiEndpoints.myApplicantInfo}',
                'GET ${ApiEndpoints.enrollType}',
                'GET ${ApiEndpoints.checkCancelable}',
              };
              final endpoint = '${request.method} ${request.path}';
              if (!allowed.contains(endpoint) &&
                  !(allowLogin && endpoint == 'POST ${ApiEndpoints.login}')) {
                handler.reject(
                  DioException(
                    requestOptions: request,
                    error: 'Course regression forbids business writes',
                  ),
                );
                return;
              }
              rows.add({'path': request.path, 'method': request.method});
              request.extra['courseReportIndex'] = rows.length - 1;
              handler.next(request);
            },
            onResponse: (response, handler) {
              final row =
                  rows[response.requestOptions.extra['courseReportIndex']
                      as int];
              row['http'] = response.statusCode;
              row['code'] = response.data is Map ? response.data['code'] : null;
              row['signed'] =
                  response.requestOptions.headers['user-sign'] != null;
              row['androidAgent'] =
                  '${response.requestOptions.headers['user-agent']}'.contains(
                    'Android',
                  );
              save();
              handler.next(response);
            },
          ),
        );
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
        'session-read',
      );
      expect(container.read(authProvider).hasError, isFalse);
      report['usedExistingSession'] =
          container.read(authProvider).asData?.value != null;
      if (report['usedExistingSession'] == false) {
        const openId = String.fromEnvironment('COURSE_TEST_OPEN_ID');
        const littleOpenId = String.fromEnvironment(
          'COURSE_TEST_LITTLE_OPEN_ID',
        );
        expect(
          openId,
          isNotEmpty,
          reason: 'Use only the authorized test account',
        );
        allowLogin = true;
        final login = container
            .read(authProvider.notifier)
            .login(openId: openId, littleOpenId: littleOpenId);
        await waitFor(
          tester,
          () => !container.read(authProvider).isLoading,
          'authorized-test-login',
        );
        expect(await login, isTrue);
        allowLogin = false;
      }
      await waitFor(
        tester,
        () => find.byType(HomePage).evaluate().isNotEmpty,
        'production-home',
      );
      await capture(tester, root, 'real-home');
      final router = container.read(appRouterProvider);
      final provider = activityDetailSnapshotProvider('40021');
      router.push('/activity/40021');
      await waitFor(
        tester,
        () =>
            container.read(provider).hasValue &&
            !container.read(provider).isLoading,
        'real-course-detail',
      );
      expect(container.read(provider).hasError, isFalse);
      final courses = container.read(provider).requireValue.activity.courses;
      expect(courses, hasLength(4));
      report['realCourses'] = [
        for (final course in courses)
          {
            'name': course.name,
            'startsAt': course.startsAt?.toIso8601String(),
            'endsAt': course.endsAt?.toIso8601String(),
            'location': course.location,
          },
      ];
      await show(tester, '课程列表');
      for (final course in courses) {
        expect(find.text(course.name), findsOneWidget);
      }
      check(tester, 'real-four-course-names-rendered');
      await capture(tester, root, 'real-courses-first');
      await show(tester, courses.last.name);
      await capture(tester, root, 'real-courses-last');
      int detailReads() => rows
          .where((row) => row['path'] == ApiEndpoints.activityDetail)
          .length;
      final before = detailReads();
      await tester.pump(const Duration(milliseconds: 2400));
      final indicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      final refresh = indicator.onRefresh();
      final duplicate = indicator.onRefresh();
      await waitFor(
        tester,
        () => detailReads() > before && !container.read(provider).isLoading,
        'real-refresh-complete',
      );
      await refresh;
      await duplicate;
      expect(container.read(provider).hasError, isFalse);
      expect(detailReads(), before + 1);
      expect(
        container.read(provider).requireValue.activity.courses,
        hasLength(4),
      );
      check(tester, 'real-duplicate-refresh-single-read');
      await show(tester, '课程列表');
      await capture(tester, root, 'real-refreshed-courses');
      await tester.tap(find.byType(BackButton));
      await waitFor(
        tester,
        () => find.byType(ActivityDetailPage).evaluate().isEmpty,
        'real-back-home',
      );
      await tester.pump(const Duration(milliseconds: 2400));
      router.push('/activity/40021');
      await waitFor(
        tester,
        () =>
            detailReads() > before + 1 &&
            container.read(provider).hasValue &&
            !container.read(provider).isLoading,
        'real-reentry-new-read',
      );
      expect(container.read(provider).hasError, isFalse);
      await show(tester, '课程列表');
      stage('await-system-back');
      await waitFor(
        tester,
        () => find.byType(ActivityDetailPage).evaluate().isEmpty,
        'android-system-back',
      );
      expect(
        rows.every(
          (row) =>
              row['http'] == 200 &&
              row['code'] == 0 &&
              row['signed'] == true &&
              row['androidAgent'] == true,
        ),
        isTrue,
      );
      check(tester, 'real-http-success-signature-and-android-agent');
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

  testWidgets('Android isolated course edge cases and large text', (
    tester,
  ) async {
    stage('fixture');
    Map<String, dynamic> response = jsonDecode(source);
    var fail = true;
    var detailCalls = 0;
    final paths = report['fixtureRequests'] as List<String>;
    final dio = Dio()
      ..httpClientAdapter = StubAdapter((request) {
        paths.add(request.path);
        if (request.path == ApiEndpoints.myApplicantInfo) {
          return jsonResponse({
            'code': 0,
            'data': {'statusName': '未报名', 'isEnroll': false},
          });
        }
        expectSync(request.path, ApiEndpoints.activityDetail);
        detailCalls++;
        return jsonResponse(fail ? {'code': 1, 'message': '课表加载失败'} : response);
      });
    final container = ProviderContainer(
      overrides: [
        activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'native-course-fixture',
            littleOpenId: '',
            jwtToken: 'fixture',
          ),
        ),
        currentUserProvider.overrideWith(_EmptyUser.new),
      ],
    );
    final root = GlobalKey();
    var dark = false;
    var scale = 1.0;
    var narrow = false;
    late StateSetter rebuild;
    final provider = activityDetailSnapshotProvider('40021');
    Future<void> refresh(
      String name, {
      bool error = false,
      bool duplicate = false,
    }) async {
      final before = detailCalls;
      final indicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      final load = indicator.onRefresh();
      final second = duplicate ? indicator.onRefresh() : null;
      await waitFor(
        tester,
        () => detailCalls > before && !container.read(provider).isLoading,
        name,
      );
      await load;
      if (second != null) await second;
      expect(detailCalls, before + 1);
      expect(container.read(provider).hasError, error);
      check(tester, '$name-single-read');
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
                      home: const ActivityDetailPage(id: '40021'),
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
        () => find.text('课表加载失败').evaluate().isNotEmpty,
        'fixture-error-state',
      );
      await capture(tester, root, 'fixture-error');
      fail = false;
      await tester.tap(find.text('重试'));
      await waitFor(
        tester,
        () =>
            container.read(provider).hasValue &&
            !container.read(provider).isLoading,
        'fixture-retry-success',
      );
      expect(container.read(provider).hasError, isFalse);
      await show(tester, '课程列表');
      expect(find.text('第一堂课'), findsOneWidget);
      expect(find.text('第四堂课'), findsOneWidget);
      expect(find.text('时间待定\n地点：待定'), findsNWidgets(2));
      expect(
        find.text('2026-09-11 16:00 - 2026-09-11 18:00\n地点：綦艺大剧院'),
        findsOneWidget,
      );
      check(tester, 'fixture-four-courses-dates-and-pending');
      await capture(tester, root, 'fixture-light-first');
      await show(tester, '第四堂课');
      await capture(tester, root, 'fixture-light-pending');
      final noReload = detailCalls;
      rebuild(() {
        dark = true;
        scale = 2;
        narrow = true;
      });
      await tester.pump(const Duration(milliseconds: 400));
      await show(tester, '第三堂课');
      expect(detailCalls, noReload);
      check(tester, 'fixture-dark-2x-320dp-no-refetch');
      await capture(tester, root, 'fixture-dark-2x-pending');

      final longName = List.filled(6, '更新后的第三堂课').join();
      final longSite = List.filled(6, '更新后的长场地名称').join();
      response['data']['courseList'][2] = {
        'name': longName,
        'siteName': longSite,
        'beginTime': '2026-11-06 16:00:00',
        'endTime': '2026-11-06 18:00:00',
      };
      await refresh('fixture-updated-courses', duplicate: true);
      await show(tester, longName);
      expect(
        find.text('2026-11-06 16:00 - 2026-11-06 18:00\n地点：$longSite'),
        findsOneWidget,
      );
      check(tester, 'fixture-long-course-and-venue-wrap');
      await capture(tester, root, 'fixture-long-course');
      await show(tester, '第四堂课');
      await capture(tester, root, 'fixture-long-venue');

      response = jsonDecode(source);
      response['data']['siteType'] = 1;
      response['data']['siteList'] = [
        {'name': '重复场地'},
        {},
        {'name': '重复场地'},
      ];
      for (final course in response['data']['courseList']) {
        course.remove('siteName');
      }
      await refresh('fixture-indexed-sites');
      final courses = container.read(provider).requireValue.activity.courses;
      expect(courses.map((ActivityCourse c) => c.location), [
        '重复场地',
        '',
        '重复场地',
        '',
      ]);
      check(tester, 'fixture-site-indices-empty-and-duplicates');
      await show(tester, '第三堂课');
      await capture(tester, root, 'fixture-indexed-sites');
      fail = true;
      await refresh('fixture-refresh-failure', error: true);
      expect(find.text('第三堂课'), findsOneWidget);
      check(tester, 'fixture-refresh-failure-retains-courses');
      await capture(tester, root, 'fixture-refresh-failure');
      fail = false;
      response['data']['courseList'] = [];
      await refresh('fixture-empty-courses');
      expect(container.read(provider).requireValue.activity.courses, isEmpty);
      expect(find.text('课程列表'), findsNothing);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pump(const Duration(milliseconds: 300));
      await show(tester, '时间与场地');
      check(tester, 'fixture-empty-list-hidden-other-sections-preserved');
      await capture(tester, root, 'fixture-empty');
      expect(
        paths.every(
          (path) =>
              path == ApiEndpoints.myApplicantInfo ||
              path == ApiEndpoints.activityDetail,
        ),
        isTrue,
      );
      check(tester, 'fixture-no-business-endpoints');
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
  }, timeout: const Timeout(Duration(minutes: 5)));
}
