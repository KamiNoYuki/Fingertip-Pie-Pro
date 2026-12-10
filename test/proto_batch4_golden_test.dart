// 批 4 金色图：队列（浅/深）、待签退（浅/深）、定位签到（浅）、
// 扫码（浅）、签到记录（浅）、评价预览（浅）。
//
// 首次生成：flutter test test/proto_batch4_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下；只在 Linux 上生成与比对。
// 文字用 FontLoader 加载原型字体 Noto Sans SC（08 同款做法）+ MaterialIcons。
// 画布 428×926、dpr 2.0（08 金色图写法）。本批 8 张均无永不停的动画，
// 用 pumpAndSettle；扫码只拍相机未打开的初始态（扫描线控制器未启动）。

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/data/repositories/sign_history_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/nearby_sign_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/pending_sign_out_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/registration_queue_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_history_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_scan_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_queue_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/pending_sign_out_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_history_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_out_evaluation_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/golden_fonts.dart';

class _FixedQueue extends ActivityRegistrationQueue {
  _FixedQueue(this.tasks);
  final List<RegistrationTask> tasks;
  @override
  List<RegistrationTask> build() => tasks;
}

class _TestLocation extends AndroidLocationService {
  _TestLocation(super.ref);
  @override
  bool get supported => true;
  @override
  Future<AndroidLocationStatus> status() async =>
      const AndroidLocationStatus(fine: true, coarse: true, enabled: true);
  @override
  Future<void> cancel() async {}
}

void main() {
  final now = DateTime(2026, 11, 19, 12);

  // 批 3 同款：mock connectivity 两个 channel，否则 runAsync 捕获时
  // NetworkInfoService 的 listen 异步错误会投递出来导致失败。
  setUpAll(() async {
    for (final name in [
      'dev.fluttercommunity.plus/connectivity',
      'dev.fluttercommunity.plus/connectivity_status',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (call) async {
            if (call.method == 'checkConnectivity') {
              return <String>['wifi'];
            }
            return null;
          });
    }
    await loadGoldenFonts();
  });

  tearDownAll(() {
    for (final name in [
      'dev.fluttercommunity.plus/connectivity',
      'dev.fluttercommunity.plus/connectivity_status',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), null);
    }
  });

  void setCanvas(WidgetTester tester) {
    tester.view.physicalSize = const Size(428 * 2, 926 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  RegistrationTask queueTask({
    required int id,
    required String name,
    RegistrationTaskStatus status = RegistrationTaskStatus.waiting,
    String? message,
  }) => RegistrationTask(
    id: id,
    draft: ActivityRegistrationDraft(
      activityId: '4103$id',
      currentUserId: 'x',
      role: 2,
      enrollWay: 1,
      updatedAt: now.subtract(const Duration(hours: 1)),
    ),
    name: name,
    opensAt: now.add(const Duration(hours: 2)),
    endsAt: now.add(const Duration(days: 1)),
    status: status,
    message: message,
  );

  List<RegistrationTask> queueTasks() => [
    queueTask(id: 1, name: '校园志愿服务活动'),
    queueTask(id: 2, name: '校园运动会开幕式'),
    queueTask(
      id: 3,
      name: '校园英语角活动',
      status: RegistrationTaskStatus.processing,
      message: '处理中，请稍后查询。',
    ),
  ];

  Future<void> pumpQueue(
    WidgetTester tester, {
    required ThemeData theme,
    required String golden,
  }) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityRegistrationQueueProvider.overrideWith(
            () => _FixedQueue(queueTasks()),
          ),
        ],
        child: MaterialApp(theme: theme, home: const RegistrationQueuePage()),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RegistrationQueuePage),
      matchesGoldenFile('goldens/$golden'),
    );
  }

  goldenTestWidgets('queue light', (tester) async {
    await pumpQueue(
      tester,
      theme: AppTheme.light,
      golden: 'proto_queue_light.png',
    );
  });

  goldenTestWidgets('queue dark', (tester) async {
    await pumpQueue(
      tester,
      theme: AppTheme.dark,
      golden: 'proto_queue_dark.png',
    );
  });

  Future<void> pumpPending(
    WidgetTester tester, {
    required ThemeData theme,
    required String golden,
  }) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pendingSignOutProvider((status: 2, page: 1)).overrideWith(
            (ref) async => PendingSignOutPage(
              records: [
                PendingSignOutActivity(
                  Activity(
                    id: '1',
                    title: '校园志愿服务活动',
                    location: '校园活动中心',
                    startsAt: now.add(const Duration(days: 1, hours: 2)),
                  ),
                  false,
                ),
                PendingSignOutActivity(
                  Activity(
                    id: '2',
                    title: '校园运动会开幕式',
                    location: '体育馆',
                    startsAt: now.add(const Duration(days: 2)),
                  ),
                  false,
                ),
              ],
              total: 2,
              rawCount: 2,
            ),
          ),
          pendingSignOutProvider((status: 3, page: 1)).overrideWith(
            (ref) async => PendingSignOutPage(
              records: [
                PendingSignOutActivity(
                  Activity(
                    id: '3',
                    title: '组织活动',
                    location: '',
                    startsAt: now.add(const Duration(days: 3)),
                  ),
                  true,
                ),
              ],
              total: 1,
              rawCount: 1,
            ),
          ),
        ],
        child: MaterialApp(theme: theme, home: const PendingSignOutPageView()),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PendingSignOutPageView),
      matchesGoldenFile('goldens/$golden'),
    );
  }

  goldenTestWidgets('pending light', (tester) async {
    await pumpPending(
      tester,
      theme: AppTheme.light,
      golden: 'proto_pending_light.png',
    );
  });

  goldenTestWidgets('pending dark', (tester) async {
    await pumpPending(
      tester,
      theme: AppTheme.dark,
      golden: 'proto_pending_dark.png',
    );
  });

  goldenTestWidgets('nearby light', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          androidLocationServiceProvider.overrideWith(
            (ref) => _TestLocation(ref),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const NearbySignPage()),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(NearbySignPage),
      matchesGoldenFile('goldens/proto_nearby_light.png'),
    );
  });

  goldenTestWidgets('scan light', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: SignScanPage(
            scannerBuilder: (onScan) => TextButton(
              onPressed: () => onScan('x'),
              child: const Text('模拟扫码'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(SignScanPage),
      matchesGoldenFile('goldens/proto_scan_light.png'),
    );
  });

  goldenTestWidgets('history light', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signHistoryPageProvider(1).overrideWith(
            (ref) async => const SignHistoryPageResult(
              records: [
                SignHistoryRecord(
                  activityId: 12,
                  name: '校园志愿服务活动',
                  beginTime: '2026-11-05',
                  siteName: '校园活动中心',
                  signedNumber: 1,
                  signNumber: 2,
                  signOutNumber: 0,
                ),
                SignHistoryRecord(
                  activityId: 13,
                  name: '校园运动会开幕式',
                  beginTime: '2026-11-06',
                  siteName: '体育馆',
                  signedNumber: 2,
                  signNumber: 2,
                  signOutNumber: 1,
                ),
              ],
              total: 2,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SignHistoryPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(SignHistoryPage),
      matchesGoldenFile('goldens/proto_history_light.png'),
    );
  });

  goldenTestWidgets('evaluation light', (tester) async {
    setCanvas(tester);
    final query = SignOutEvaluationRuleQuery(
      activityId: 1,
      signId: 2,
      latitude: '',
      longitude: '',
      isEnrolled: 0,
      fileUrl: '',
      fileName: '',
      type: 1,
      isSignOuted: 0,
      checkOutType: 1,
    );
    final rules = [
      SignOutEvaluationRule.fromJson({'id': 1, 'itemName': '活动组织', 'type': 1}),
      SignOutEvaluationRule.fromJson({'id': 2, 'itemName': '意见建议', 'type': 2}),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signOutEvaluationRulesProvider(query).overrideWith(
            (ref) async => SignOutEvaluationPreparation(
              activityFields: SignOutActivityFields.fromJson({}),
              rules: rules,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: SignOutEvaluationPage(query: query),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(SignOutEvaluationPage),
      matchesGoldenFile('goldens/proto_evaluation_light.png'),
    );
  });
}
