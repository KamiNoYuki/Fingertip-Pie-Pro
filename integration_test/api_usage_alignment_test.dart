import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/app/router/app_router.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_business_state.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup_button.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/shared/widgets/auto_link_text.dart';

import '../test/support/memory_registration_preferences.dart';
import '../test/support/stub_adapter.dart';
import 'registration_ui_test.dart' as existing_registration;

class _FixtureUser extends CurrentUser {
  @override
  Future<UserModel?> build() async =>
      const UserModel(userId: 1001, name: '模拟用户');
  @override
  Future<void> refresh({bool force = false}) async {}
}

// This instance never calls the platform secure-storage channel.
class _MemorySecureStorage extends FlutterSecureStorage {
  final values = <String, String>{};
  @override
  Future<String?> read({
    required String key,
    dynamic iOptions,
    dynamic aOptions,
    dynamic lOptions,
    dynamic webOptions,
    dynamic mOptions,
    dynamic wOptions,
  }) async => values[key];
  @override
  Future<void> write({
    required String key,
    required String? value,
    dynamic iOptions,
    dynamic aOptions,
    dynamic lOptions,
    dynamic webOptions,
    dynamic mOptions,
    dynamic wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    dynamic iOptions,
    dynamic aOptions,
    dynamic lOptions,
    dynamic webOptions,
    dynamic mOptions,
    dynamic wOptions,
  }) async {
    values.remove(key);
  }
}

void main() {
  const runId = String.fromEnvironment('API_ALIGNMENT_RUN_ID');
  if (!RegExp(r'^api-[0-9]+$').hasMatch(runId)) {
    throw StateError('API_ALIGNMENT_RUN_ID is required');
  }
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final output = Directory('${Directory.systemTemp.path}/api-alignment-native')
    ..createSync(recursive: true);
  final report = <String, dynamic>{
    'runId': runId,
    'stage': 'bootstrap',
    'passed': false,
    'checks': <String>[],
    'screenshots': <String>[],
    'realRequests': <Map<String, dynamic>>[],
    'fixtureRequests': <String>[],
    'realPassed': false,
    'fixturePassed': false,
    'authPassed': false,
  };
  void save() =>
      File('${output.path}/result.json')
          .writeAsStringSync(jsonEncode(report), flush: true);
  void stage(String name) {
    report['stage'] = name;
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
    String label,
  ) async {
    final elapsed = Stopwatch()..start();
    while (!ready()) {
      if (elapsed.elapsed > const Duration(seconds: 60)) {
        throw TestFailure('Timed out: $label');
      }
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull, reason: label);
    }
    await tester.pump(const Duration(milliseconds: 300));
    check(tester, label);
  }

  Future<void> capture(WidgetTester tester, GlobalKey root, String name) async {
    await tester.pump(const Duration(milliseconds: 300));
    final boundary =
        root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final path = '${output.path}/$name.png';
    await File(path).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
    (report['screenshots'] as List<String>).add(path);
    save();
  }

  save();
  tearDownAll(() {
    final prior = File(
      '${Directory.systemTemp.path}/registration-queue-native/result.json',
    );
    if (prior.existsSync()) {
      report['registrationRegression'] = jsonDecode(prior.readAsStringSync());
    }
    report['frameworkFailures'] = binding.failureMethodsDetails
        .map((failure) => failure.toString())
        .toList();
    report['passed'] =
        report['realPassed'] == true &&
        report['fixturePassed'] == true &&
        report['authPassed'] == true &&
        report['registrationRegression']?['passed'] == true &&
        binding.failureMethodsDetails.isEmpty;
    stage('complete');
    binding.reportData = report;
  });

  testWidgets('Android production app and real read-only API alignment', (
    tester,
  ) async {
    stage('real-read-only');
    final container = ProviderContainer();
    final root = GlobalKey();
    final client = container.read(dioClientProvider);
    final rows = report['realRequests'] as List<Map<String, dynamic>>;
    client.dio.interceptors.insert(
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
                error: 'Native validation forbids this endpoint',
              ),
            );
            return;
          }
          final row = <String, dynamic>{
            'path': request.path,
            'method': request.method,
          };
          if (request.path == ApiEndpoints.activityList) {
            row['query'] = {
              for (final key in ['status', 'orderBy', 'current', 'size'])
                key: request.data[key],
            };
          }
          rows.add(row);
          request.extra['nativeReportIndex'] = rows.length - 1;
          handler.next(request);
        },
        onResponse: (response, handler) {
          final row =
              rows[response.requestOptions.extra['nativeReportIndex'] as int];
          row['http'] = response.statusCode;
          row['code'] = response.data is Map ? response.data['code'] : null;
          row['signed'] = response.requestOptions.headers['user-sign'] != null;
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
        'stored-session-restored',
      );
      expect(container.read(authProvider).asData?.value, isNotNull);
      await waitFor(
        tester,
        () => find.byType(HomePage).evaluate().isNotEmpty,
        'production-home',
      );
      await capture(tester, root, 'real-home');
      final router = container.read(appRouterProvider);
      router.go('/activity');
      await waitFor(
        tester,
        () =>
            find.byType(ActivityPage).evaluate().isNotEmpty &&
            find.byType(ActivityCard).evaluate().isNotEmpty,
        'real-all-status-cards',
      );
      final squareCalls = rows
          .where((row) => row['path'] == ApiEndpoints.activityList)
          .toList();
      expect(squareCalls, hasLength(1));
      expect(squareCalls.single['query']['status'], '');
      final cards = tester
          .widgetList<ActivityCard>(find.byType(ActivityCard))
          .toList();
      expect(
        cards.any((card) => card.activity.organizer?.isNotEmpty == true),
        isTrue,
      );
      check(tester, 'single-all-status-request-and-unit-cards');
      final detailId = cards.first.activity.id;
      await capture(tester, root, 'real-all-status');
      final repository = container.read(activityRepositoryProvider);
      final pages = <ActivityPageResult>[];
      for (final current in [1, 2]) {
        await tester.pump(const Duration(milliseconds: 2400));
        final result = await repository.fetchActivityPage(
          query: const ActivityQuery(orderBy: 5),
          current: current,
        );
        expect(result, isA<Success<ActivityPageResult>>());
        pages.add((result as Success<ActivityPageResult>).data);
      }
      final times = pages
          .expand((page) => page.records)
          .map((a) => a.startsAt)
          .whereType<DateTime>()
          .toList();
      for (var i = 1; i < times.length; i++) {
        expect(times[i].isBefore(times[i - 1]), isFalse);
      }
      report['realSortedPages'] = [
        for (final page in pages)
          {
            'current': page.current,
            'pages': page.pages,
            'total': page.total,
            'count': page.records.length,
          },
      ];
      check(tester, 'real-cross-page-start-time-order');
      router.push('/activity/$detailId');
      await waitFor(
        tester,
        () =>
            find.byType(SignupButton).evaluate().isNotEmpty &&
            container.read(activityDetailSnapshotProvider(detailId)).hasValue,
        'real-detail-loaded',
      );
      await capture(tester, root, 'real-detail');
      await tester.tap(find.byType(BackButton));
      await waitFor(
        tester,
        () => find.byType(ActivityDetailPage).evaluate().isEmpty,
        'real-detail-back',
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
      report['realPassed'] = true;
    } finally {
      save();
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets(
    'Android detail fields cancellation and registration boundary fixtures',
    (tester) async {
      stage('native-contract-fixtures');
      final now = DateTime(2026, 10, 23, 12);
      for (final mode in ['observer', 'team-zero', 'cancel']) {
        var registered = false, cancelled = false, dark = false;
        var scale = 1.0;
        late StateSetter update;
        final submissions = <Map<String, dynamic>>[];
        final cancellations = <Map<String, dynamic>>[];
        final root = GlobalKey();
        final dio = Dio();
        final repository = ActivityRepository(dio);
        dio.httpClientAdapter = StubAdapter((request) {
          (report['fixtureRequests'] as List<String>).add(
            '$mode ${request.method} ${request.path}',
          );
          Object data;
          switch (request.path) {
            case ApiEndpoints.activityDetail:
              data = {
                'id': 123,
                'name': '接口语义真机核验（模拟数据）',
                'status': 4,
                'statusName': '待开始',
                'plate': 1,
                'beginTime': now
                    .add(const Duration(hours: 4))
                    .toIso8601String(),
                'endTime': now.add(const Duration(hours: 6)).toIso8601String(),
                'enrollBeginTime': now
                    .subtract(const Duration(hours: 1))
                    .toIso8601String(),
                'enrollEndTime': now
                    .add(const Duration(hours: 2))
                    .toIso8601String(),
                'siteType': 1,
                'siteName': '',
                'siteList': [
                  {'name': '场地甲'},
                  {'name': '场地乙'},
                ],
                'scope': 2,
                'orgList': [
                  {'startYear': 2026, 'collegeName': '学院甲', 'majorName': '专业甲'},
                  {
                    'startYear': '2025',
                    'collegeName': '学院甲',
                    'majorName': '专业乙',
                  },
                ],
                'mainOrganizerList': [
                  {'name': '主办单位甲'},
                ],
                'organizerList': [
                  {'name': '隐藏联系人', 'phoneNumber': '13800000000', 'hided': 1},
                  {'name': '公开联系人', 'phoneNumber': '13900000000', 'hided': 0},
                ],
                'totalNumber': 20,
                'applicantsNumber': 1,
                'isCancel': 1,
                'isCancelReview': 0,
                'timeLimit': 2,
                'ruleList': [
                  {
                    'role': mode == 'observer' ? 3 : 2,
                    'type': mode == 'team-zero' ? 2 : 1,
                  },
                ],
              };
            case ApiEndpoints.myApplicantInfo:
              data = {
                'status': mode == 'cancel' && !cancelled
                    ? 2
                    : registered
                    ? 1
                    : 0,
                'statusName': mode == 'cancel' && !cancelled
                    ? '报名通过'
                    : registered
                    ? '报名审核中'
                    : '未报名',
                'isEnroll': mode != 'cancel' || cancelled,
              };
            case ApiEndpoints.enrollType:
              data = {
                'plate': 1,
                'countNumber': 10,
                'attendNumber': 10,
                'viewNumber': 10,
                'teamNumber': 3,
                'teamTotalNumber': 10,
                'maleNumber': 10,
                'femaleNumber': 10,
                'ruleVoList': [
                  {
                    'role': mode == 'observer' ? 3 : 2,
                    'type': mode == 'team-zero' ? 2 : 1,
                    if (mode == 'team-zero') 'teamSize': 0,
                    if (mode == 'team-zero') 'totalNumber': 2,
                  },
                ],
              };
            case ApiEndpoints.verifyEnroll:
              data = {'roleName': mode == 'observer' ? '观摩者' : '参加者'};
            case ApiEndpoints.teamList:
              data = {
                'records': [
                  {
                    'teamId': 10,
                    'name': '三人测试团队',
                    'memberNum': 3,
                    'captainId': 1001,
                    'boysNum': 2,
                    'girlsNum': 1,
                  },
                ],
              };
            case ApiEndpoints.teamVerifyScope:
              data = <Object>[];
            case ApiEndpoints.confirmEnroll:
              submissions.add(Map<String, dynamic>.from(request.data as Map));
              registered = true;
              data = '报名成功';
            case ApiEndpoints.checkCancelable:
              data = {
                'messageList': [
                  {'name': '队员甲', 'message': '取消后将限制报名七天（模拟说明）'},
                  {'name': '', 'message': '你将释放当前报名名额（模拟说明）'},
                ],
              };
            case ApiEndpoints.cancelEnroll:
              cancellations.add(Map<String, dynamic>.from(request.data as Map));
              cancelled = true;
              data = '取消报名成功';
            default:
              throw TestFailure('Unexpected fixture endpoint: ${request.path}');
          }
          return jsonResponse({'code': 0, 'message': '成功', 'data': data});
        });
        final settings = SettingsRepository(
          preferences: MemoryRegistrationPreferences(),
        );
        await settings.markRegistrationGuideRead('native-fixture');
        final container = ProviderContainer(
          overrides: [
            authProvider.overrideWithBuild(
              (_, _) async => const AuthSession(
                openId: 'native-fixture',
                littleOpenId: '',
                jwtToken: 'stub',
              ),
            ),
            currentUserProvider.overrideWith(_FixtureUser.new),
            activityRepositoryProvider.overrideWithValue(repository),
            settingsRepositoryProvider.overrideWithValue(settings),
            activityRegistrationNowProvider.overrideWithValue(() => now),
          ],
        );
        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: RepaintBoundary(
                key: root,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    update = setState;
                    return MaterialApp(
                      theme: dark ? AppTheme.dark : AppTheme.light,
                      builder: (context, child) => MediaQuery(
                        data: MediaQuery.of(context)
                            .copyWith(textScaler: TextScaler.linear(scale)),
                        child: child!,
                      ),
                      home: const ActivityDetailPage(id: '123'),
                    );
                  },
                ),
              ),
            ),
          );
          await waitFor(
            tester,
            () =>
                find.byType(SignupButton).evaluate().isNotEmpty &&
                container.read(activityDetailSnapshotProvider('123')).hasValue,
            '$mode-detail-ready',
          );
          if (mode == 'observer') {
            final detail = container
                .read(activityDetailSnapshotProvider('123'))
                .requireValue
                .activity;
            expect(detail.location, '场地甲、场地乙');
            expect(detail.enrollmentScopes, ['2026-学院甲-专业甲', '2025-学院甲-专业乙']);
            check(tester, 'grouped-scope-year-and-site-list-parsed');
            await capture(tester, root, 'fixture-scope-and-venue');
            final scopeText = find.textContaining('2026-学院甲-专业甲');
            await tester.scrollUntilVisible(
              scopeText.first,
              220,
              scrollable: find.byType(Scrollable).first,
              maxScrolls: 30,
            );
            expect(find.textContaining('2025-学院甲-专业乙'), findsWidgets);
            await capture(tester, root, 'fixture-grouped-scope');
            check(tester, 'native-scope-groups-display-their-own-years');
            await tester.scrollUntilVisible(
              find.text('活动组织者'),
              260,
              scrollable: find.byType(Scrollable).first,
              maxScrolls: 30,
            );
            await tester.pump(const Duration(milliseconds: 350));
            expect(
              find.byWidgetPredicate(
                (w) => w is AutoLinkText && w.text.contains('13800000000'),
              ),
              findsNothing,
            );
            expect(
              find.byWidgetPredicate(
                (w) => w is AutoLinkText && w.text.contains('13900000000'),
              ),
              findsOneWidget,
            );
            expect(find.text('隐藏联系人'), findsOneWidget);
            await capture(tester, root, 'fixture-hidden-public-contacts');
            check(tester, 'native-hidden-phone-omitted-public-phone-visible');
            await tester.tap(find.byType(FilledButton));
            await tester.tap(find.byType(FilledButton), warnIfMissed: false);
            await waitFor(
              tester,
              () =>
                  submissions.isNotEmpty &&
                  container
                          .read(activityDetailSnapshotProvider('123'))
                          .asData
                          ?.value
                          .enrollment
                          .status ==
                      1,
              'observer-submit-and-refresh',
            );
            expect(submissions, hasLength(1));
            expect(submissions.single['role'], 3);
            expect(submissions.single['maleNumber'], 0);
            expect(submissions.single['femaleNumber'], 0);
            expect(submissions.single['viewNumber'], 1);
            expect(submissions.single['countNumber'], 1);
            check(tester, 'observer-without-sex-submits-correct-counts-once');
            await capture(tester, root, 'fixture-observer-result');
          } else if (mode == 'team-zero') {
            await tester.tap(find.byType(FilledButton));
            await waitFor(
              tester,
              () => find.text('三人测试团队').evaluate().isNotEmpty,
              'team-picker-open',
            );
            await tester.tap(find.text('三人测试团队'));
            await tester.pump(const Duration(milliseconds: 400));
            expect(find.text('选择报名团队'), findsOneWidget);
            expect(submissions, isEmpty);
            expect(find.textContaining('人员数量不能超过2人'), findsWidgets);
            check(tester, 'zero-team-size-fallback-blocks-three-person-team');
            await capture(tester, root, 'fixture-team-limit');
            Navigator.of(tester.element(find.text('三人测试团队'))).pop();
            await tester.pump(const Duration(milliseconds: 400));
          } else {
            await waitFor(
              tester,
              () =>
                  tester
                      .widget<SignupButton>(find.byType(SignupButton))
                      .state
                      .action ==
                  ActivityAction.cancelEnrollment,
              'cancel-check-loaded',
            );
            await tester.tap(find.byType(FilledButton));
            await waitFor(
              tester,
              () => find.text('确认取消').evaluate().isNotEmpty,
              'cancel-confirm-open',
            );
            expect(find.text('队员甲：取消后将限制报名七天（模拟说明）'), findsOneWidget);
            expect(find.text('你：你将释放当前报名名额（模拟说明）'), findsOneWidget);
            await capture(tester, root, 'fixture-cancel-light');
            update(() {
              dark = true;
              scale = 2;
            });
            FocusManager.instance.primaryFocus?.unfocus();
            await tester.pump(const Duration(milliseconds: 500));
            await capture(tester, root, 'fixture-cancel-dark-large');
            final field = find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(EditableText),
            );
            tester
                .state<EditableTextState>(field)
                .updateEditingValue(
                  const TextEditingValue(
                    text: '仅为模拟验证',
                    selection: TextSelection.collapsed(offset: 6),
                  ),
                );
            await tester.pump(const Duration(milliseconds: 250));
            await tester.ensureVisible(find.text('确认取消'));
            await tester.tap(find.text('确认取消'));
            await waitFor(
              tester,
              () =>
                  cancellations.isNotEmpty &&
                  container
                          .read(activityDetailSnapshotProvider('123'))
                          .asData
                          ?.value
                          .enrollment
                          .status ==
                      0,
              'fixture-cancel-submitted-and-refreshed',
            );
            expect(cancellations, hasLength(1));
            expect(cancellations.single['cancelReason'], '仅为模拟验证');
            check(tester, 'cancel-notices-large-text-reason-and-single-submit');
            await capture(tester, root, 'fixture-cancel-result');
          }
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          container.dispose();
          dio.close(force: true);
        }
      }
      report['fixturePassed'] = true;
      save();
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  testWidgets(
    'Android auth business codes isolate the stored production session',
    (tester) async {
      stage('native-auth-fixtures');
      for (final code in [4001, 4005]) {
        final storage = TokenStorage(_MemorySecureStorage());
        await storage.saveToken(
          jwtToken: 'fixture-token',
          openId: 'fixture-account',
          littleOpenId: '',
        );
        final client = DioClient(storage);
        client.dio.httpClientAdapter = StubAdapter(
          (_) => jsonResponse({'code': code, 'message': '模拟登录失效'}),
        );
        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(storage),
            dioClientProvider.overrideWithValue(client),
            currentUserProvider.overrideWith(_FixtureUser.new),
            activityProvider.overrideWith((ref) async => []),
            settingsRepositoryProvider.overrideWithValue(
              SettingsRepository(preferences: MemoryRegistrationPreferences()),
            ),
          ],
        );
        final root = GlobalKey();
        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: RepaintBoundary(key: root, child: const FingertipPiePro()),
            ),
          );
          await waitFor(
            tester,
            () => find.byType(HomePage).evaluate().isNotEmpty,
            'fixture-$code-home',
          );
          final request = client.dio.get('/fixture-expiration');
          await waitFor(
            tester,
            () => find.byType(LoginPage).evaluate().isNotEmpty,
            'fixture-$code-login-route',
          );
          await request;
          expect(await storage.getToken(), isNull);
          expect(
            (await storage.getSavedLoginIdentity())?.openId,
            'fixture-account',
          );
          expect(client.unauthorized.value, 1);
          check(
            tester,
            'business-$code-clears-only-fixture-token-and-retains-identity',
          );
          await capture(tester, root, 'fixture-auth-$code');
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          container.dispose();
          client.close();
        }
      }
      report['authPassed'] = true;
      stage('existing-registration-regression');
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  existing_registration.main();
}
