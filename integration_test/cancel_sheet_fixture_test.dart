import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../test/support/stub_adapter.dart';

class _EmptyUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('Network access is disabled for this fixture');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('focused cancellation closes safely and uses a floating notice', (
    tester,
  ) async {
    const runId = String.fromEnvironment('CANCEL_FIXTURE_RUN_ID');
    expect(runId, isNotEmpty);
    expect(Platform.isAndroid, isTrue);
    final package = await PackageInfo.fromPlatform();
    expect(package.packageName, 'com.sho.fingertip.pie.pro.deliverytest');
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = _NoNetwork();
    addTearDown(() => HttpOverrides.global = previousOverrides);
    final now = DateTime.now();
    final activity = Activity(
      id: '41032',
      title: '校园活动测试',
      location: '测试地点',
      startsAt: now.add(const Duration(days: 1)),
      endsAt: now.add(const Duration(days: 2)),
      enrollBeginAt: now.subtract(const Duration(days: 1)),
      enrollEndAt: now.add(const Duration(hours: 6)),
      status: 4,
      category: '',
      plate: 1,
      cancellationEnabled: 1,
      cancellationReviewRequired: 1,
      cancellationTimeLimitHours: 2,
    );
    final pending = ActivityDetailSnapshot(
      activity: activity,
      enrollment: const EnrollmentInfo(status: 1, statusName: '报名审核中'),
    );
    final updated = ActivityDetailSnapshot(
      activity: activity,
      enrollment: const EnrollmentInfo(
        status: 2,
        statusName: '取消报名审核中~',
      ),
    );
    var writes = 0;
    var reads = 0;
    final dio = Dio();
    addTearDown(dio.close);
    dio.httpClientAdapter = StubAdapter((request) {
      if (request.method != 'POST' ||
          request.path != ApiEndpoints.cancelEnroll) {
        throw StateError('Unexpected fixture request');
      }
      writes++;
      return jsonResponse({'code': 0, 'data': '申请已提交'});
    });

    final root = GlobalKey();
    final output = Directory('${Directory.systemTemp.path}/cancel-sheet-fixture')
      ..createSync(recursive: true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'fixture',
              littleOpenId: '',
              jwtToken: 'fixture',
            ),
          ),
          activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => reads++ == 0 ? pending : updated,
          ),
          currentUserProvider.overrideWith(_EmptyUser.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: RepaintBoundary(
            key: root,
            child: const ActivityDetailPage(id: '41032'),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('取消报名'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextField), '时间冲突');
    await tester.pump();
    await tester.tap(find.text('返回'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 500));
    expect(writes, 0);

    await tester.tap(find.text('取消报名'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextField), '时间冲突');
    await tester.pump();
    await tester.tap(find.text('确认取消'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
    expect(writes, 1);
    final note = find.text('取消申请已提交 · 等待审核');
    expect(
      find.ancestor(of: note, matching: find.byType(ProtoFloatingNotice)),
      findsOneWidget,
    );
    final boundary = root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    await File('${output.path}/pending-notice.png').writeAsBytes(
      bytes!.buffer.asUint8List(),
    );
    expect(tester.takeException(), isNull);
    await File('${output.path}/result-$runId.txt').writeAsString('passed');
  });
}
