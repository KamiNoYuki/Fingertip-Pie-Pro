import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/app/router/app_router.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_choices.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/registration_queue_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_queue_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';

import '../test/support/memory_registration_preferences.dart';
import '../test/support/stub_adapter.dart';

void main() {
  const runId = String.fromEnvironment('QUEUE_ROUTE_RUN_ID');
  if (runId.isEmpty) throw StateError('QUEUE_ROUTE_RUN_ID is required');
  final output = Directory('${Directory.systemTemp.path}/queue-route-native')
    ..createSync(recursive: true);
  final report = <String, dynamic>{
    'runId': runId,
    'stage': 'bootstrap',
    'passed': false,
    'scope': 'Native FingertipPiePro and production GoRouter; identity and HTTP fixtures remain in memory.',
    'checks': <String>[],
    'screenshots': <String>[],
    'requests': <String>[],
  };
  final result = File('${output.path}/result.json');
  void save() => result.writeAsStringSync(jsonEncode(report), flush: true);
  save();
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  binding.reportData = report;
  tearDownAll(() {
    report['frameworkFailures'] = binding.failureMethodsDetails
        .map((failure) => failure.toString())
        .toList();
    report['passed'] =
        report['passed'] == true && binding.failureMethodsDetails.isEmpty;
    report['stage'] = 'complete';
    save();
  });
  testWidgets('native queue details preserve the production router stack', (
    tester,
  ) async {
    report['stage'] = 'running';
    save();
    final now = DateTime.now();
    final client = DioClient(const TokenStorage(FlutterSecureStorage()));
    // Remove credential interceptors before any fixture request reaches them.
    client.dio.interceptors.clear();
    final requests = report['requests'] as List<String>;
    Map<String, dynamic> activity(String id) => {
      'id': int.parse(id),
      'name': '真机导航活动$id',
      'siteName': '校园活动中心',
      'beginTime': now.add(const Duration(days: 2)).toIso8601String(),
      'endTime': now.add(const Duration(days: 3)).toIso8601String(),
      'enrollBeginTime': now.add(const Duration(hours: 1)).toIso8601String(),
      'enrollEndTime': now.add(const Duration(days: 1)).toIso8601String(),
      'status': 4,
      'statusName': '待开始',
      'plate': 1,
      'totalNumber': 10,
      'applicantsNumber': 0,
      'ruleList': [
        {'role': 2, 'type': 1, 'roleName': '参加者', 'typeName': '个人'},
      ],
    };
    client.dio.httpClientAdapter = StubAdapter((request) {
      requests.add('${request.method} ${request.path}');
      switch (request.path) {
        case ApiEndpoints.myActivities:
        case ApiEndpoints.activityList:
          return jsonResponse({
            'code': 0,
            'data': {
              'records': [activity('41032'), activity('41033')],
              'current': 1,
              'pages': 1,
              'total': 2,
            },
          });
        case ApiEndpoints.myApplicantInfo:
          return jsonResponse({
            'code': 0,
            'data': {'isEnroll': false},
          });
        case ApiEndpoints.activityDetail:
          return jsonResponse({
            'code': 0,
            'data': activity('${request.queryParameters['id']}'),
          });
        default:
          throw StateError('Unexpected fixture request: ${request.path}');
      }
    });
    final container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'route-native-fixture',
            littleOpenId: '',
            jwtToken: 'fixture-token',
          ),
        ),
        currentUserProvider.overrideWith(_NativeUser.new),
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(preferences: MemoryRegistrationPreferences()),
        ),
        activityRegistrationNowProvider.overrideWithValue(() => now),
      ],
    );
    final root = GlobalKey();
    void check(String label) {
      expect(tester.takeException(), isNull, reason: label);
      (report['checks'] as List<String>).add(label);
      save();
    }

    Future<void> waitFor(bool Function() ready, String label) async {
      final elapsed = Stopwatch()..start();
      while (!ready()) {
        if (elapsed.elapsed > const Duration(seconds: 45)) {
          throw TestFailure('Timed out: $label');
        }
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.takeException(), isNull, reason: label);
      }
      await tester.pump(const Duration(milliseconds: 400));
      check(label);
    }

    Future<void> capture(String name) async {
      await tester.pump(const Duration(milliseconds: 300));
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final path = '${output.path}/$name.png';
      await File(path).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
      (report['screenshots'] as List<String>).add(path);
      check(name);
    }

    try {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(key: root, child: const FingertipPiePro()),
        ),
      );
      await waitFor(
        () =>
            find.byType(HomePage).evaluate().isNotEmpty &&
            container.read(activityProvider).hasValue,
        'home-loaded',
      );
      final queue = container.read(activityRegistrationQueueProvider.notifier);
      for (final item in container.read(activityProvider).requireValue) {
        final draft = ActivityRegistrationDraft(
          activityId: item.id,
          currentUserId: 'route-native-fixture',
          role: 2,
          enrollWay: 1,
          updatedAt: now,
          ruleFingerprint: registrationRuleFingerprint(item),
        );
        container
            .read(activityRegistrationDraftStoreProvider.notifier)
            .save(draft);
        queue.arm(draft, item);
      }
      await tester.pump(const Duration(milliseconds: 300));
      final router = container.read(appRouterProvider);
      Future<void> openCardAndReturn(String source) async {
        await tester.tap(find.byType(ActivityCard).hitTestable().first);
        await waitFor(
          () =>
              find.byType(ActivityDetailPage).evaluate().isNotEmpty &&
              find.text('真机导航活动41032').evaluate().isNotEmpty,
          '$source-detail',
        );
        await capture('${source.substring(1)}-detail');
        await tester.tap(find.byType(BackButton));
        await waitFor(() => router.state.uri.path == source, '$source-return');
      }

      await openCardAndReturn('/home');
      await tester.tap(find.text('活动').last);
      await waitFor(
        () =>
            find.byType(ActivityPage).evaluate().isNotEmpty &&
            find.byType(ActivityCard).hitTestable().evaluate().isNotEmpty,
        'activity-list-loaded',
      );
      await openCardAndReturn('/activity');
      await tester.tap(find.text('首页').last);
      await waitFor(
        () => find.byType(HomePage).evaluate().isNotEmpty,
        'home-restored',
      );
      await tester.tap(find.byTooltip('预报名队列，2个待处理任务'));
      await waitFor(
        () => find.byType(RegistrationQueuePage).evaluate().isNotEmpty,
        'home-to-queue',
      );
      final first = container.read(activityRegistrationQueueProvider).first;
      final checkbox = find.byKey(ValueKey('select-${first.id}'));
      await tester.tap(checkbox);
      await capture('queue-selected');
      for (final id in ['41032', '41032', '41033']) {
        final card = find.ancestor(
          of: find.text('真机导航活动$id'),
          matching: find.byType(AppCard),
        );
        final button = find.descendant(
          of: card,
          matching: find.widgetWithText(TextButton, '活动详情'),
        );
        await tester.ensureVisible(button);
        await tester.tap(button);
        await waitFor(
          () =>
              find.byType(ActivityDetailPage).evaluate().isNotEmpty &&
              find.text('真机导航活动$id').evaluate().isNotEmpty,
          'queue-detail-$id',
        );
        expect(
          tester.widget<ActivityDetailPage>(find.byType(ActivityDetailPage)).id,
          id,
        );
        await capture('queue-detail-$id-${(report['checks'] as List).length}');
        if (id == '41033') {
          report['stage'] = 'await-system-back';
          save();
          await waitFor(
            () => find.byType(RegistrationQueuePage).evaluate().isNotEmpty,
            'physical-android-back-to-queue',
          );
          report['stage'] = 'running';
          save();
        } else {
          await tester.tap(find.byType(BackButton));
          await waitFor(
            () => find.byType(RegistrationQueuePage).evaluate().isNotEmpty,
            'button-back-to-queue',
          );
        }
        expect(router.state.uri.path, '/registration-queue');
        expect(queue.taskFor(id)?.status, RegistrationTaskStatus.waiting);
        check('waiting-task-retained-$id');
      }
      await tester.ensureVisible(checkbox);
      expect(tester.widget<Checkbox>(checkbox).value, isTrue);
      await capture('queue-after-system-back');
      await tester.tap(find.byType(BackButton));
      await waitFor(
        () => find.byType(HomePage).evaluate().isNotEmpty,
        'queue-back-to-home',
      );
      router.go('/registration-queue');
      await waitFor(
        () => find.byType(RegistrationQueuePage).evaluate().isNotEmpty,
        'direct-queue',
      );
      await tester.tap(find.widgetWithText(TextButton, '活动详情').first);
      await waitFor(
        () => find.byType(ActivityDetailPage).evaluate().isNotEmpty,
        'direct-queue-detail',
      );
      await tester.tap(find.byType(BackButton));
      await waitFor(
        () => find.byType(RegistrationQueuePage).evaluate().isNotEmpty,
        'direct-detail-back',
      );
      expect(
        container
            .read(activityRegistrationQueueProvider)
            .every((task) => task.cancellable),
        isTrue,
      );
      expect(
        requests.every(
          (request) =>
              request.startsWith('GET ') ||
              request == 'POST ${ApiEndpoints.activityList}' ||
              request == 'POST ${ApiEndpoints.myActivities}',
        ),
        isTrue,
      );
      check('no-write-and-no-task-cancellation');
      await capture('queue-complete');
      report['passed'] = true;
    } catch (error, stack) {
      report['error'] = '$error';
      report['stack'] = '$stack';
      rethrow;
    } finally {
      save();
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      client.close();
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}

class _NativeUser extends CurrentUser {
  @override
  Future<UserModel?> build() async =>
      const UserModel(userId: 1001, sex: 1, name: '实机导航测试');
}
