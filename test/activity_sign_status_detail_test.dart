import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_snapshot.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/data/models/enrollment_info.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';

class EmptyUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

void main() {
  for (final status in [1, 2]) {
    testWidgets(
      'detail queries sign button only for enrollment status $status',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({});
        tester.view.physicalSize = const Size(390, 2000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var calls = 0;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activityDetailSnapshotProvider.overrideWith(
                (ref, id) async => ActivityDetailSnapshot(
                  activity: const Activity(id: '1', title: '活动', location: ''),
                  enrollment: EnrollmentInfo(status: status),
                ),
              ),
              currentUserProvider.overrideWith(EmptyUser.new),
              activitySignButtonProvider('1').overrideWith((ref) async {
                calls++;
                return const ActivitySignButton(
                  name: '签到',
                  buttonType: 1,
                  buttonStatus: 1,
                );
              }),
            ],
            child: const MaterialApp(home: ActivityDetailPage(id: '1')),
          ),
        );
        await tester.pumpAndSettle();
        expect(calls, status == 2 ? 1 : 0);
        // 08 面板标题是「签到与签退」（原「我的签到」）。
        expect(
          find.text('签到与签退'),
          status == 2 ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
