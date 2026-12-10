import 'dart:async';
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

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_metadata.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/signup_button.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/registration_queue_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_queue_provider.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_choices.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_draft_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';

import '../test/support/memory_registration_preferences.dart';
import '../test/support/stub_adapter.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'native registration controls resize, guide, opening and submission',
    (tester) async {
      const project = String.fromEnvironment('REGISTRATION_PROJECT_DIR');
      const profileOnly = bool.fromEnvironment('QUEUE_PROFILE_ONLY');
      final output = Directory(
        Platform.isWindows
            ? '$project/build/queue-native/${profileOnly ? 'windows-profile' : 'windows'}'
            : '${Directory.systemTemp.path}/registration-queue-native',
      )..createSync(recursive: true);
      final report = <String, Object?>{
        'platform': Platform.operatingSystem,
        'profileOnly': profileOnly,
        'scope': 'Native UI with Provider and Dio fixtures. No real enrollment, credentials or preference writes.',
        'checks': <String>[],
        'screenshots': <String>[],
        'buttonLabels': <String, Object?>{},
        'requests': <String>[],
        'passed': false,
      };
      binding.reportData = report;
      var now = DateTime(2026, 10, 20, 12);
      Stopwatch? automaticClock;
      DateTime registrationNow() =>
          automaticClock == null ? now : now.add(automaticClock.elapsed);
      final opens = now.add(const Duration(minutes: 4));
      var registered = false;
      var teamMode = false;
      var teamMembers = 3;
      var teamScopeErrors = <String>[];
      final teamVerification = Completer<void>();
      var dark = false;
      var queueView = false;
      var scale = 1.0;
      var reducedMotion = false;
      late StateSetter update;
      final root = GlobalKey();
      final dio = Dio();
      dio.httpClientAdapter = StubAdapter((request) async {
        (report['requests'] as List<String>).add(request.path);
        switch (request.path) {
          case ApiEndpoints.myApplicantInfo:
            return jsonResponse({
              'code': 0,
              'data': {
                'isEnroll': !registrationNow().isBefore(opens),
                'status': registered ? 1 : 0,
                'statusName': registered ? '报名审核中' : '未报名',
              },
            });
          case ApiEndpoints.activityDetail:
            return jsonResponse({
              'code': 0,
              'data': {
                'id': int.parse('${request.queryParameters['id']}'),
                'name': '校园志愿活动报名交互验收',
                'siteName': '校园活动中心',
                'status': 4,
                'statusName': '待开始',
                'plate': 1,
                'beginTime': opens
                    .add(const Duration(hours: 3))
                    .toIso8601String(),
                'endTime': opens
                    .add(const Duration(hours: 4))
                    .toIso8601String(),
                'enrollBeginTime': opens.toIso8601String(),
                'enrollEndTime': opens
                    .add(const Duration(hours: 2))
                    .toIso8601String(),
                'totalNumber': 10,
                'applicantsNumber': 0,
                'ruleList': [
                  {'role': 2, 'type': teamMode ? 2 : 1},
                ],
              },
            });
          case ApiEndpoints.enrollType:
            return jsonResponse({
              'code': 0,
              'data': {
                'countNumber': 10,
                'attendNumber': 10,
                'teamNumber': 10,
                'teamTotalNumber': 10,
                'maleNumber': 10,
                'femaleNumber': 10,
                'plate': 1,
                'ruleVoList': [
                  {'role': 2, 'type': teamMode ? 2 : 1, 'teamSize': 5},
                ],
              },
            });
          case ApiEndpoints.verifyEnroll:
            if (teamMode) await teamVerification.future;
            if (registrationNow().isBefore(opens)) {
              return jsonResponse({'code': 1, 'message': '活动不在可报名时间内'});
            }
            return jsonResponse({
              'code': 0,
              'data': {'roleName': '参加者'},
            });
          case ApiEndpoints.confirmEnroll:
            report['lastSubmission'] = request.data;
            registered = true;
            return jsonResponse({'code': 0, 'data': '报名成功'});
          case ApiEndpoints.teamList:
            expect((request.data as Map)['type'], 1);
            return jsonResponse({
              'code': 0,
              'data': {
                'records': [
                  {
                    'teamId': 10,
                    'name': '校园志愿队',
                    'captainId': 1001,
                    'memberNum': teamMembers,
                    'boysNum': teamMembers,
                    'girlsNum': 0,
                  },
                ],
              },
            });
          case ApiEndpoints.teamVerifyScope:
            return jsonResponse({'code': 0, 'data': teamScopeErrors});
        }
        throw StateError('Unexpected fixture endpoint: ${request.path}');
      });
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'native-fixture',
              littleOpenId: '',
              jwtToken: 'fixture-token',
            ),
          ),
          currentUserProvider.overrideWith(_FixtureUser.new),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: MemoryRegistrationPreferences()),
          ),
          activityRegistrationNowProvider.overrideWithValue(registrationNow),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => ActivityDetailSnapshot(
              activity: Activity(
                id: id,
                title: '校园志愿活动报名交互验收',
                location: '校园活动中心',
                startsAt: opens.add(const Duration(hours: 3)),
                endsAt: opens.add(const Duration(hours: 4)),
                enrollBeginAt: opens,
                enrollEndAt: opens.add(const Duration(hours: 2)),
                status: 4,
                statusName: '待开始',
                plate: 1,
                totalNumber: 10,
                applicantsNumber: 0,
                enrollmentRules: [
                  ActivityRoleRule(
                    role: 2,
                    type: teamMode ? 2 : 1,
                    roleName: '参加者',
                    typeName: teamMode ? '团队' : '个人',
                  ),
                ],
              ),
              enrollment: EnrollmentInfo(
                isEnroll: !now.isBefore(opens),
                status: registered ? 1 : null,
                statusName: registered ? '报名审核中' : '未报名',
              ),
            ),
          ),
        ],
      );
      void check(String label) {
        expect(tester.takeException(), isNull, reason: label);
        (report['checks'] as List<String>).add(label);
      }

      void expectSideBySide() {
        final actions = find.byType(SignupButton);
        final pre = tester.getRect(
          find.descendant(of: actions, matching: find.byType(OutlinedButton)),
        );
        final primary = tester.getRect(
          find.descendant(of: actions, matching: find.byType(FilledButton)),
        );
        expect(pre.center.dy, closeTo(primary.center.dy, 0.1));
        expect(pre.right, lessThan(primary.left));
        expect(pre.width, closeTo(primary.width, 0.1));
      }

      Map<String, Object?> inspectSignupLabels() {
        final labels = <Map<String, Object?>>[];
        for (final type in [OutlinedButton, FilledButton]) {
          final button = find.descendant(
            of: find.byType(SignupButton),
            matching: find.byType(type),
          );
          final text = find.descendant(of: button, matching: find.byType(Text));
          final paragraph = tester.renderObject<RenderParagraph>(text);
          final label = paragraph.text.toPlainText();
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: label.length),
          );
          expect(boxes, isNotEmpty);
          expect(
            boxes.map((box) => box.top).toSet(),
            hasLength(1),
            reason: label,
          );
          for (final box in boxes) {
            expect(box.left, greaterThanOrEqualTo(-1), reason: label);
            expect(
              box.right,
              lessThanOrEqualTo(paragraph.size.width + 1),
              reason: label,
            );
          }
          final fontSize = paragraph.text.style!.fontSize!;
          expect(fontSize, 13);
          labels.add({
            'label': label,
            'fontSize': fontSize,
            'effectiveFontSize': paragraph.textScaler.scale(fontSize),
            'lines': 1,
            'textWidth': paragraph.size.width,
          });
        }
        expect(labels[0]['effectiveFontSize'], labels[1]['effectiveFontSize']);
        expectSideBySide();
        return {'labels': labels};
      }

      Future<void> waitFor(bool Function() condition, String label) async {
        final elapsed = Stopwatch()..start();
        while (!condition()) {
          if (elapsed.elapsed > const Duration(seconds: 40)) {
            throw TestFailure('Timed out: $label');
          }
          await tester.pump(const Duration(milliseconds: 150));
          expect(tester.takeException(), isNull, reason: label);
        }
        await tester.pump(const Duration(milliseconds: 250));
      }

      Future<void> saveTeamAndOpen() async {
        await waitFor(
          () => find.text('保存并开启自动报名').evaluate().isNotEmpty,
          'save team before opening',
        );
        await tester.tap(find.text('保存并开启自动报名'));
        await waitFor(
          () => find.text('取消自动报名').evaluate().isNotEmpty,
          'team waiting',
        );
        await tester.tap(find.text('取消自动报名'));
        await tester.pump(const Duration(milliseconds: 250));
        now = opens.add(const Duration(seconds: 1));
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await waitFor(
          () =>
              tester
                  .widget<FilledButton>(find.byType(FilledButton))
                  .onPressed !=
              null,
          'team manual enrollment opens',
        );
      }

      Future<void> capture(String name) async {
        await tester.pump(const Duration(milliseconds: 250));
        final image =
            await (root.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('${output.path}/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
        (report['screenshots'] as List<String>).add('${output.path}/$name.png');
        final actions = find.byType(SignupButton);
        final pre = find.descendant(
          of: actions,
          matching: find.byType(OutlinedButton),
        );
        final primary = find.descendant(
          of: actions,
          matching: find.byType(FilledButton),
        );
        final loading = find.descendant(
          of: actions,
          matching: find.byType(CircularProgressIndicator),
        );
        if (pre.evaluate().length == 1 &&
            primary.evaluate().length == 1 &&
            loading.evaluate().isEmpty) {
          (report['buttonLabels'] as Map<String, Object?>)[name] =
              inspectSignupLabels();
        }
        check(name);
      }

      Future<void> measureIdle(Activity activity, String accountId) async {
        final queue = container.read(
          activityRegistrationQueueProvider.notifier,
        );
        final requests = report['requests'] as List<String>;
        await tester.pump(const Duration(seconds: 3));
        Future<double?> cpuMilliseconds() async {
          if (!Platform.isWindows) return null;
          final value = await Process.run('powershell.exe', [
            '-NoProfile',
            '-WindowStyle',
            'Hidden',
            '-Command',
            '(Get-Process -Id $pid).TotalProcessorTime.TotalMilliseconds',
          ]);
          if (value.exitCode != 0) throw StateError('CPU sampling failed');
          return double.parse('${value.stdout}'.trim());
        }

        Future<Map<String, Object?>> idleSample(int seconds) async {
          var frames = 0;
          void countFrames(List<ui.FrameTiming> timings) {
            frames += timings.length;
          }

          binding.addTimingsCallback(countFrames);
          final beforeCpu = await cpuMilliseconds();
          final beforeRss = ProcessInfo.currentRss;
          final elapsed = Stopwatch()..start();
          await tester.runAsync(
            () => Future<void>.delayed(Duration(seconds: seconds)),
          );
          final afterCpu = await cpuMilliseconds();
          binding.removeTimingsCallback(countFrames);
          return {
            'frames': frames,
            'cpuMsBefore': beforeCpu,
            'cpuMsAfter': afterCpu,
            'elapsedMs': elapsed.elapsedMilliseconds,
            'rssBefore': beforeRss,
            'rssAfter': ProcessInfo.currentRss,
            if (beforeCpu != null && afterCpu != null)
              'cpuPercentOfOneCore':
                  (afterCpu - beforeCpu) / elapsed.elapsedMilliseconds * 100,
          };
        }

        report['idleBaseline'] = await idleSample(10);
        final waitingActivity = activity.copyWith(
          enrollBeginAt: registrationNow().add(const Duration(minutes: 10)),
          enrollEndAt: registrationNow().add(const Duration(minutes: 20)),
        );
        for (var index = 0; index < 100; index++) {
          final id = '${43000 + index}';
          final draft = ActivityRegistrationDraft(
            activityId: id,
            currentUserId: accountId,
            role: 2,
            enrollWay: 1,
            updatedAt: registrationNow(),
            ruleFingerprint: registrationRuleFingerprint(waitingActivity),
          );
          container
              .read(activityRegistrationDraftStoreProvider.notifier)
              .save(draft);
          queue.arm(
            draft,
            waitingActivity.copyWith(id: id, title: '校园待报名活动$id'),
          );
        }
        await tester.pump(const Duration(milliseconds: 500));
        final requestsBeforeIdle = requests.length;
        report['idleWaiting100'] = await idleSample(35);
        if (requests.length != requestsBeforeIdle) {
          throw StateError('Waiting tasks unexpectedly sent API requests');
        }
        if (container
                .read(activityRegistrationQueueProvider)
                .where((task) => task.cancellable)
                .length !=
            100) {
          throw StateError('Waiting task count is incorrect');
        }
        check(
          '100 waiting tasks cross a scheduler wake without eligibility or detail requests',
        );
        await capture('queue-waiting-100');
        queue.cancel(container.read(activityRegistrationQueueProvider));
      }

      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return RepaintBoundary(
                  key: root,
                  child: MaterialApp(
                    theme: dark ? AppTheme.dark : AppTheme.light,
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(scale),
                        disableAnimations: reducedMotion,
                      ),
                      child: child!,
                    ),
                    home: queueView
                        ? const RegistrationQueuePage()
                        : const ActivityDetailPage(id: '41032'),
                  ),
                );
              },
            ),
          ),
        );
        await waitFor(
          () => find.text('预报名').evaluate().isNotEmpty,
          'initial actions',
        );
        if (profileOnly) {
          final activity = container
              .read(activityDetailSnapshotProvider('41032'))
              .requireValue
              .activity;
          update(() => queueView = true);
          await tester.pump(const Duration(milliseconds: 500));
          await measureIdle(
            activity,
            container.read(authProvider).requireValue!.openId,
          );
          report['passed'] = true;
          return;
        }
        if (Platform.isAndroid) {
          for (final useDark in [false, true]) {
            for (final textScale in [1.0, 2.0]) {
              for (final seconds in [60, 23, 1]) {
                update(() {
                  dark = useDark;
                  scale = textScale;
                  now = opens.subtract(Duration(seconds: seconds));
                });
                binding.handleAppLifecycleStateChanged(
                  AppLifecycleState.resumed,
                );
                await waitFor(
                  () => find.text('报名未开启(${seconds}s)').evaluate().isNotEmpty,
                  'countdown $seconds, dark=$useDark, scale=$textScale',
                );
                await capture(
                  'label-${useDark ? 'dark' : 'light'}-${textScale.toInt()}x-${seconds}s',
                );
              }
            }
          }
          update(() {
            dark = false;
            scale = 1;
            now = opens.subtract(const Duration(minutes: 4));
          });
          binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await waitFor(
            () => find.text('报名未开启').evaluate().isNotEmpty,
            'restore before-countdown state',
          );
          await capture('label-before-countdown');
          check(
            'native countdown labels stay single line and share font size in both themes at 1x and 2x',
          );
        }
        if (Platform.isWindows) {
          Future<Map<String, dynamic>> resize(List<String> args) async {
            final result = await Process.run('powershell.exe', [
              '-NoProfile',
              '-WindowStyle',
              'Hidden',
              '-ExecutionPolicy',
              'Bypass',
              '-File',
              '$project/tool/test_native_window.ps1',
              '-ProcessId',
              '$pid',
              ...args,
            ]);
            expect(result.exitCode, 0, reason: '${result.stderr}');
            await tester.pump(const Duration(milliseconds: 250));
            return jsonDecode('${result.stdout}') as Map<String, dynamic>;
          }

          for (final width in [320, 600, 840, 1280, 1920]) {
            await resize(['-Width', '$width', '-Height', '800']);
            expect(
              tester.view.physicalSize.width / tester.view.devicePixelRatio,
              closeTo(width, 2),
            );
            await tester.ensureVisible(find.text('预报名'));
            expectSideBySide();
            await capture('before-$width');
          }
          final resized = await resize(['-Continuous', '-VaryHeight']);
          expect(resized['count'], 66);
          report['continuousResize'] = resized;
          check('66 actual Windows resize steps without signup requests');
          await resize(['-Width', '600', '-Height', '800']);
        }
        await tester.ensureVisible(find.text('预报名'));
        await tester.tap(find.text('预报名'));
        await waitFor(
          () => find.text('预报名说明').evaluate().isNotEmpty,
          'first guide',
        );
        await capture('guide');
        await tester.tap(find.text('开始配置'));
        await waitFor(
          () => find.text('保存并开启自动报名').evaluate().isNotEmpty,
          'explicit automatic save',
        );
        await capture('automatic-save');
        await tester.tap(find.text('保存并开启自动报名'));
        await waitFor(
          () => find.textContaining('已配置：个人报名').evaluate().isNotEmpty,
          'saved choice',
        );
        expect(
          (report['requests'] as List<String>).where(
            (path) =>
                path == ApiEndpoints.verifyEnroll || path == ApiEndpoints.confirmEnroll,
          ),
          isEmpty,
        );
        await capture('configured');
        expectSideBySide();
        update(() {
          dark = true;
          scale = 2;
          reducedMotion = true;
        });
        await tester.pump(const Duration(milliseconds: 400));
        await capture('dark-large-text');
        expectSideBySide();
        update(() {
          dark = false;
          scale = 1;
        });
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        expect(now.isBefore(opens), isTrue);
        expect(
          (report['requests'] as List<String>).where(
            (path) => path == ApiEndpoints.verifyEnroll,
          ),
          isEmpty,
        );
        expect(
          (report['requests'] as List<String>).where(
            (path) => path == ApiEndpoints.confirmEnroll,
          ),
          isEmpty,
        );
        await capture('early-disabled');
        await tester.tap(find.text('取消自动报名'));
        await waitFor(
          () => find.text('取消自动报名').evaluate().isEmpty,
          'automatic waiting cancelled without clearing choices',
        );
        now = opens.add(const Duration(seconds: 1));
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await waitFor(
          () =>
              find.text('预报名').evaluate().isNotEmpty &&
              tester
                      .widget<FilledButton>(find.byType(FilledButton))
                      .onPressed !=
                  null,
          'opened actions',
        );
        await tester.ensureVisible(find.text('立即报名'));
        await capture('opened');
        final savedAt = container
            .read(activityRegistrationDraftStoreProvider)
            .values
            .single
            .updatedAt;
        expect(
          tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
          isNull,
        );
        await tester.tap(find.text('预报名'));
        await waitFor(
          () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
          'opened configuration remains disabled',
        );
        expect(
          container
              .read(activityRegistrationDraftStoreProvider)
              .values
              .single
              .updatedAt,
          savedAt,
        );
        expect(
          (report['requests'] as List<String>).where(
            (path) => path == ApiEndpoints.verifyEnroll,
          ),
          isEmpty,
        );
        expect(
          (report['requests'] as List<String>).where(
            (path) => path == ApiEndpoints.confirmEnroll,
          ),
          isEmpty,
        );
        await capture('configuration-disabled-after-opening');
        if (Platform.isWindows) {
          final button = tester.widget<FilledButton>(find.byType(FilledButton));
          button.focusNode!.requestFocus();
          await tester.pump();
          await tester.sendKeyEvent(
            LogicalKeyboardKey.enter,
            physicalKey: PhysicalKeyboardKey.enter,
          );
        } else {
          await tester.tap(find.text('立即报名'));
        }
        await waitFor(
          () =>
              find.text('报名审核中').evaluate().isNotEmpty &&
              find.byType(CircularProgressIndicator).evaluate().isEmpty,
          'registration state',
        );
        final requests = report['requests'] as List<String>;
        expect(
          requests.where((path) => path == ApiEndpoints.verifyEnroll),
          hasLength(1),
        );
        expect(
          requests.where((path) => path == ApiEndpoints.confirmEnroll),
          hasLength(1),
        );
        expect(find.text('确认报名'), findsNothing);
        await capture('submitted-reviewing');
        check(
          'one explicit activation runs one live fixture verification and submission',
        );
        registered = false;
        teamMode = true;
        now = opens.subtract(const Duration(minutes: 1));
        await tester
            .widget<RefreshIndicator>(find.byType(RefreshIndicator))
            .onRefresh();
        await waitFor(
          () => find.text('预报名').evaluate().isNotEmpty,
          'team configuration available',
        );
        await tester.ensureVisible(find.text('预报名'));
        await tester.tap(find.text('预报名'));
        await waitFor(
          () => find.text('选择报名团队').evaluate().isNotEmpty,
          'team picker',
        );
        await tester.tap(find.text('校园志愿队'));
        await saveTeamAndOpen();
        await waitFor(
          () => find.textContaining('已配置：团队报名').evaluate().isNotEmpty,
          'saved team',
        );
        await capture('team-configured');
        teamScopeErrors = ['成员甲不在报名范围', '成员乙不在报名范围'];
        await tester.tap(find.text('立即报名'));
        await waitFor(
          () =>
              find.text('团队成员不符合报名条件，请查看报名信息。').evaluate().isNotEmpty &&
              find.byType(CircularProgressIndicator).evaluate().isEmpty,
          'scope failure releases action without a dialog',
        );
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          requests.where((path) => path == ApiEndpoints.verifyEnroll),
          hasLength(1),
        );
        expect(
          requests.where((path) => path == ApiEndpoints.confirmEnroll),
          hasLength(1),
        );
        await tester.scrollUntilVisible(
          find.text('上次团队检查'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('成员甲不在报名范围\n成员乙不在报名范围'), findsOneWidget);
        await capture('team-scope-failed');
        check(
          'scope failure stops verification and submission while retaining details',
        );
        teamScopeErrors = [];
        now = opens.subtract(const Duration(minutes: 1));
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('预报名'));
        await waitFor(
          () => find.text('选择报名团队').evaluate().isNotEmpty,
          'reconfigure invalidated team',
        );
        await tester.tap(find.text('校园志愿队'));
        await saveTeamAndOpen();
        await waitFor(
          () => find.textContaining('已配置：团队报名').evaluate().isNotEmpty,
          'team choice saved again',
        );
        teamMembers = 2;
        final teamAction = tester.getCenter(find.text('立即报名'));
        await tester.tapAt(teamAction);
        await tester.tapAt(teamAction);
        await waitFor(
          () => find.text('正在按已配置的信息报名').evaluate().isNotEmpty,
          'team toast without confirmation',
        );
        expect(find.byType(SimpleDialog), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          requests.where((path) => path == ApiEndpoints.confirmEnroll),
          hasLength(1),
        );
        await capture('team-submitting-toast');
        teamVerification.complete();
        await waitFor(
          () =>
              registered &&
              find.byType(CircularProgressIndicator).evaluate().isEmpty,
          'team submitted',
        );
        expect(
          requests.where((path) => path == ApiEndpoints.confirmEnroll),
          hasLength(2),
        );
        expect(
          requests.where((path) => path == ApiEndpoints.teamVerifyScope),
          hasLength(2),
        );
        expect(
          requests.where((path) => path == ApiEndpoints.verifyEnroll),
          hasLength(2),
        );
        expect((report['lastSubmission'] as Map)['teamId'], 10);
        expect((report['lastSubmission'] as Map)['countNumber'], 2);
        expect((report['lastSubmission'] as Map)['enrollWay'], 2);
        expect(find.text('确认报名'), findsNothing);
        await capture('team-submitted');
        check(
          'two taps on saved team use fresh counts and submit once without confirmation',
        );
        registered = false;
        teamMode = false;
        update(() => queueView = true);
        await tester.pump(const Duration(milliseconds: 300));
        update(() => queueView = false);
        await waitFor(
          () => find.text('立即报名').evaluate().isNotEmpty,
          'new entry after opening',
        );
        expect(find.text('预报名'), findsNothing);
        await capture('new-entry-while-open');
        update(() => queueView = true);
        await tester.pump(const Duration(milliseconds: 300));
        now = opens.subtract(const Duration(seconds: 23));
        update(() => queueView = false);
        await waitFor(
          () => find.text('报名未开启(23s)').evaluate().isNotEmpty,
          'last minute countdown',
        );
        await tester.ensureVisible(find.text('预报名'));
        await tester.tap(find.text('预报名'));
        await waitFor(
          () => find.text('保存并开启自动报名').evaluate().isNotEmpty,
          'new explicit automatic save',
        );
        await tester.tap(find.text('保存并开启自动报名'));
        await waitFor(
          () => find.text('取消自动报名').evaluate().isNotEmpty,
          'automatic waiting armed',
        );
        await capture('automatic-23-seconds');
        expectSideBySide();
        check('signup actions stay side by side with countdown and large text');
        final queue = container.read(
          activityRegistrationQueueProvider.notifier,
        );
        final original = queue.taskFor('41032')!;
        final activity = container
            .read(activityDetailSnapshotProvider('41032'))
            .requireValue
            .activity;
        for (final id in ['41033', '41034', '41035']) {
          final draft = ActivityRegistrationDraft(
            activityId: id,
            currentUserId: original.draft.currentUserId,
            role: original.draft.role,
            enrollWay: original.draft.enrollWay,
            updatedAt: registrationNow(),
            ruleFingerprint: original.draft.ruleFingerprint,
          );
          container
              .read(activityRegistrationDraftStoreProvider.notifier)
              .save(draft);
          queue.arm(draft, activity.copyWith(id: id, title: '校园队列活动$id'));
        }
        update(() => queueView = true);
        await waitFor(
          () => find.text('4个待执行任务').evaluate().isNotEmpty,
          'application queue lists all configurations',
        );
        await capture('queue-all-configurations');
        if (Platform.isWindows) {
          final widths = [
            for (var w = 320; w <= 1600; w += 40) w,
            for (var w = 1600; w >= 320; w -= 40) w,
          ];
          for (final width in widths) {
            final resized = await Process.run('powershell.exe', [
              '-NoProfile',
              '-WindowStyle',
              'Hidden',
              '-ExecutionPolicy',
              'Bypass',
              '-File',
              '$project/tool/test_native_window.ps1',
              '-ProcessId',
              '$pid',
              '-Width',
              '$width',
              '-Height',
              '900',
            ]);
            expect(resized.exitCode, 0);
            await tester.pump(const Duration(milliseconds: 40));
            expect(tester.takeException(), isNull);
          }
          report['queueResizeSteps'] = widths.length;
          check('queue survives continuous 320 to 1600 resizing');
        }
        final single = find.byKey(
          ValueKey('cancel-${queue.taskFor('41033')!.id}'),
        );
        await tester.scrollUntilVisible(single, 300);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(single);
        await waitFor(
          () => find.text('确认取消').evaluate().isNotEmpty,
          'single cancel confirmation',
        );
        await tester.tap(find.text('确认取消'));
        await waitFor(
          () =>
              container
                  .read(activityRegistrationQueueProvider)
                  .where((task) => task.cancellable)
                  .length ==
              3,
          'single task cancellation',
        );
        await tester.scrollUntilVisible(find.text('全选'), -500);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('全选'));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('取消所选（3）'));
        await waitFor(
          () => find.text('确认取消').evaluate().isNotEmpty,
          'batch cancel confirmation',
        );
        await tester.tap(find.text('确认取消'));
        await waitFor(
          () => find.text('0个待执行任务').evaluate().isNotEmpty,
          'selected tasks cancellation',
        );
        await capture('queue-canceled');
        queue.arm(original.draft, activity);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('取消全部待执行任务'));
        await waitFor(
          () => find.text('确认取消').evaluate().isNotEmpty,
          'cancel all confirmation',
        );
        await tester.tap(find.text('确认取消'));
        await waitFor(
          () => find.text('0个待执行任务').evaluate().isNotEmpty,
          'all tasks cancellation',
        );
        update(() => queueView = false);
        await waitFor(
          () => find.text('预报名').evaluate().isNotEmpty,
          'return to configuration',
        );
        await tester.ensureVisible(find.text('预报名'));
        await tester.tap(find.text('预报名'));
        await waitFor(
          () => find.text('保存并开启自动报名').evaluate().isNotEmpty,
          'rearm through explicit save',
        );
        await tester.tap(find.text('保存并开启自动报名'));
        await waitFor(
          () => find.text('取消自动报名').evaluate().isNotEmpty,
          'rearmed task',
        );
        update(() => queueView = true);
        await waitFor(
          () => find.text('1个待执行任务').evaluate().isNotEmpty,
          'leave detail before automatic execution',
        );
        now = opens.subtract(const Duration(seconds: 1));
        automaticClock = Stopwatch()..start();
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await capture('automatic-last-second');
        await waitFor(
          () =>
              registered &&
              find.byType(CircularProgressIndicator).evaluate().isEmpty,
          'automatic enrollment without an opening click',
        );
        expect(
          requests.where((path) => path == ApiEndpoints.verifyEnroll),
          hasLength(3),
        );
        expect(
          requests.where((path) => path == ApiEndpoints.confirmEnroll),
          hasLength(3),
        );
        expect((report['lastSubmission'] as Map)['enrollWay'], 1);
        expect(find.text('确认报名'), findsNothing);
        await capture('automatic-submitted');
        check(
          'one application task uses the saved choice and submits once outside the detail page',
        );
        report['passed'] = true;
      } finally {
        await File('${output.path}/result.json')
            .writeAsString(const JsonEncoder.withIndent('  ').convert(report));
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        dio.close();
      }
    },
  );
}

class _FixtureUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => const UserModel(userId: 1001, sex: 1);
  @override
  Future<void> refresh({bool force = false}) async {}
}
