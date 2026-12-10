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
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/features/activity/domain/activity_business_state.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup_button.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';

void main() {
  const runId = String.fromEnvironment('CANCELLATION_REVIEW_RUN_ID');
  if (runId.isEmpty) throw StateError('CANCELLATION_REVIEW_RUN_ID is required');
  final output = Directory(
    '${Directory.systemTemp.path}/cancellation-review-native',
  )..createSync(recursive: true);
  final report = <String, dynamic>{
    'runId': runId,
    'stage': 'bootstrap',
    'passed': false,
    'scope': 'Android production app, stored session, real HTTP; no business writes.',
    'checks': <String>[],
    'screenshots': <String>[],
    'requests': <Map<String, dynamic>>[],
  };
  void save() =>
      File('${output.path}/result.json')
          .writeAsStringSync(jsonEncode(report), flush: true);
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

  testWidgets('real cancellation review remains disabled on Android', (
    tester,
  ) async {
    final container = ProviderContainer();
    final root = GlobalKey();
    final requests = report['requests'] as List<Map<String, dynamic>>;
    final client = container.read(dioClientProvider);
    client.dio.interceptors.insert(
      0,
      InterceptorsWrapper(
        onRequest: (request, handler) {
          if (request.method != 'GET' &&
              ![
                ApiEndpoints.myActivities,
                ApiEndpoints.activityList,
              ].contains(request.path)) {
            handler.reject(
              DioException(
                requestOptions: request,
                error: 'Native regression forbids business writes',
              ),
            );
            return;
          }
          requests.add({'method': request.method, 'path': request.path});
          handler.next(request);
        },
        onResponse: (response, handler) {
          if (response.requestOptions.path ==
              ApiEndpoints.myApplicantInfo) {
            final body = response.data;
            if (body is Map && body['data'] is Map) {
              final data = body['data'] as Map;
              report['serverEnrollment'] = {
                for (final key in [
                  'status',
                  'statusName',
                  'canceled',
                  'cancelStatus',
                  'isEnroll',
                ])
                  key: data[key],
              };
            }
          }
          handler.next(response);
        },
      ),
    );
    void check(String name) {
      expect(tester.takeException(), isNull, reason: name);
      (report['checks'] as List<String>).add(name);
      save();
    }

    Future<void> waitFor(bool Function() ready, String name) async {
      final elapsed = Stopwatch()..start();
      while (!ready()) {
        if (elapsed.elapsed > const Duration(seconds: 55)) {
          throw TestFailure('Timed out: $name');
        }
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: name);
      }
      await tester.pump(const Duration(milliseconds: 400));
      check(name);
    }

    void expectPending(String name) {
      final signup = tester.widget<SignupButton>(find.byType(SignupButton));
      expect(
        signup.state.action,
        ActivityAction.cancelPending,
        reason: '$name: ${report['serverEnrollment']}',
      );
      expect(signup.state.actionLabel, '取消报名审核中');
      expect(signup.state.actionEnabled, isFalse);
      expect(signup.onPressed, isNull);
      final button = find.descendant(
        of: find.byType(SignupButton),
        matching: find.byType(AppButton),
      );
      expect(tester.widget<AppButton>(button).onPressed, isNull);
      expect(find.text('取消报名'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      check(name);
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
      save();
    }

    int enrollmentReads() => requests
        .where(
          (request) =>
              request['path'] ==
              ApiEndpoints.myApplicantInfo,
        )
        .length;
    try {
      report['stage'] = 'running';
      save();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(key: root, child: const FingertipPiePro()),
        ),
      );
      await waitFor(
        () => !container.read(authProvider).isLoading,
        'stored-session-read',
      );
      expect(
        container.read(authProvider).asData?.value,
        isNotNull,
        reason: 'An existing logged-in session is required',
      );
      await waitFor(
        () => find.byType(HomePage).evaluate().isNotEmpty,
        'production-home-loaded',
      );
      final router = container.read(appRouterProvider);
      Future<void> openDetail(String name) async {
        router.push('/activity/43516');
        await waitFor(
          () => find.byType(SignupButton).evaluate().isNotEmpty,
          name,
        );
        expectPending('$name-pending');
      }

      await openDetail('initial-detail');
      await capture('initial-pending');
      await tester.pump(const Duration(seconds: 4));
      expectPending('pending-after-delayed-responses');
      final readsBeforeTaps = requests.length;
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('取消报名审核中'));
        await tester.pump(const Duration(milliseconds: 250));
      }
      expectPending('repeated-taps-stay-disabled');
      expect(requests.length, readsBeforeTaps);
      check('disabled-taps-send-no-requests');
      await capture('after-disabled-taps');

      final beforeRefresh = enrollmentReads();
      final refresh = tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await waitFor(
        () =>
            enrollmentReads() > beforeRefresh &&
            !container.read(activityDetailSnapshotProvider('43516')).isLoading,
        'real-refresh-finished',
      );
      await refresh;
      expect(
        container.read(activityDetailSnapshotProvider('43516')).hasError,
        isFalse,
        reason: 'Refresh must load a new successful response',
      );
      expectPending('pending-after-real-refresh');
      await capture('after-refresh');

      await tester.tap(find.byType(BackButton));
      await waitFor(
        () => find.byType(ActivityDetailPage).evaluate().isEmpty,
        'button-back-to-home',
      );
      final beforeReentry = enrollmentReads();
      await openDetail('reentered-detail');
      expect(enrollmentReads(), greaterThan(beforeReentry));
      check('reentry-reloads-real-enrollment');
      await capture('after-reentry');

      report['stage'] = 'await-system-back';
      save();
      await waitFor(
        () => find.byType(ActivityDetailPage).evaluate().isEmpty,
        'physical-android-back',
      );
      report['stage'] = 'running';
      save();
      await openDetail('after-system-back');
      expectPending('pending-after-system-back-and-reentry');
      await capture('after-system-back');

      expect(
        requests.where(
          (request) =>
              request['path'] == ApiEndpoints.checkCancelable,
        ),
        isEmpty,
      );
      check('pending-review-never-reads-cancellation-eligibility');
      expect(
        requests.every(
          (request) =>
              request['method'] == 'GET' ||
              [
                ApiEndpoints.myActivities,
                ApiEndpoints.activityList,
              ].contains(request['path']),
        ),
        isTrue,
      );
      check('no-business-writes');
      report['passed'] = true;
    } catch (error, stack) {
      report['error'] = '$error';
      report['stack'] = '$stack';
      await capture('failure');
      rethrow;
    } finally {
      save();
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
