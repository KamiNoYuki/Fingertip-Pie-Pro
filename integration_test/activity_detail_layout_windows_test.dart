import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_metadata.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

class _EmptyUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('DETAIL_LAYOUT_PROJECT');
  testWidgets('Windows detail layout survives native resize', (tester) async {
    expect(project, isNotEmpty);
    final root = GlobalKey();
    final snapshot = ActivityDetailSnapshot(
      activity: Activity(
        id: '123',
        title: '校园活动详情布局检查',
        location: '示例大学东校区非常长的完整活动场地名称以及楼层和入口说明',
        startsAt: DateTime(2099, 9, 26, 10),
        endsAt: DateTime(2099, 9, 26, 12),
        status: 4,
        statusName: '待开始',
        participationType: 2,
        siteRegistrationEnabled: 1,
        signInCount: 2,
        signInHidden: 0,
        checkOutType: 1,
        signOuted: 0,
        cancellationEnabled: 1,
        cancellationReviewRequired: 0,
        cancellationTimeLimitHours: 2,
        channel: '联系电话：13800138000',
        scoreRules: const [
          ActivityRoleRule(roleName: '参加者', score: 3),
          ActivityRoleRule(roleName: '观摩者', score: 2),
          ActivityRoleRule(roleName: '组织者', score: 1),
        ],
      ),
      enrollment: const EnrollmentInfo(isEnroll: false),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityDetailSnapshotProvider.overrideWith(
            (ref, id) async => snapshot,
          ),
          currentUserProvider.overrideWith(_EmptyUser.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: RepaintBoundary(
            key: root,
            child: const ActivityDetailPage(id: '123'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<Map<String, dynamic>> resize({
      int? width,
      bool continuous = false,
    }) async {
      final result = await tester.runAsync(
        () => Process.run('powershell.exe', [
          '-NoProfile',
          '-File',
          '$project/tool/test_native_window.ps1',
          '-ProcessId',
          '$pid',
          if (continuous) '-Continuous',
          if (width != null) ...['-Width', '$width'],
        ]),
      );
      expect(result, isNotNull);
      expect(result!.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      return jsonDecode(result.stdout as String) as Map<String, dynamic>;
    }

    Future<void> capture(String name) async {
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await File('$project/build/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    }

    await resize(width: 390);
    expect(find.text('参加方式'), findsOneWidget);
    expect(find.text('报名参加'), findsOneWidget);
    final participant = find.text('参加者 3 分', findRichText: true);
    final observer = find.text('观摩者 2 分', findRichText: true);
    expect(
      tester.getTopLeft(participant).dy,
      greaterThan(tester.getBottomLeft(find.text('获分规则')).dy),
    );
    expect(tester.getTopLeft(participant).dy, tester.getTopLeft(observer).dy);
    for (final (label, destination) in [('组织', '组织与反馈'), ('规则', '规则与说明')]) {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text(destination).hitTestable(), findsOneWidget);
    }
    await tester.ensureVisible(find.text(snapshot.activity.title));
    await tester.pumpAndSettle();
    await capture('detail-layout-mobile');
    await resize(width: 1280);
    await capture('detail-layout-desktop');
    final result = await resize(continuous: true);
    expect(result['count'], 66);
    expect(find.text('参加方式'), findsOneWidget);
  });
}
