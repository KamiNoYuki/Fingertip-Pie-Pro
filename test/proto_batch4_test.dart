// 批 4 widget 测试：队列 / 待签退 / 签到记录 / 定位签到 / 扫码 / 评价。
//
// 挂载用精简 ProviderScope + AppTheme.light（ProtoTokens 须注册）。
// 不发真实请求：队列覆盖 activityRegistrationQueueProvider（固定任务），
// 待签退/历史/评价覆盖各自的 family provider，定位签到用本地
// TestLocation + StubNearby，扫码用 scannerBuilder 桩。
//
// P04/P07 的缺口断言：非 Android 定位入口禁用见「nearby」U12 测试；
// 同意门与超时分段/取消丢弃已有现成覆盖（privacy_permission_test、
// direct_sign_in_runner_test.dart:174、direct_sign_out_runner_test.dart:373、
// qr_sign_in_runner_test.dart:431），此处不重复。

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/image/app_network_image.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/nearby_sign_activity.dart';
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/data/repositories/sign_history_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_registration_draft.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/nearby_sign_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/pending_sign_out_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/registration_queue_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_history_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_scan_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_registration_queue_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/nearby_sign_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/proto_floating_notice.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/pending_sign_out_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_history_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_out_evaluation_provider.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/shared/widgets/foundation/proto_pf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedQueue extends ActivityRegistrationQueue {
  _FixedQueue(this.tasks);
  final List<RegistrationTask> tasks;
  @override
  List<RegistrationTask> build() => tasks;
}

class _UnsupportedLocation extends AndroidLocationService {
  _UnsupportedLocation(super.ref);
  @override
  bool get supported => false;
  @override
  Future<void> cancel() async {}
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

class _StubNearby extends NearbySignController {
  @override
  AsyncValue<List<NearbySignActivity>>? build() => null;
  @override
  Future<SignInResult?> search({
    required bool Function() isActive,
    NearbySignActivity? selected,
  }) async {
    state = const AsyncData([
      NearbySignActivity(
        activityId: 1,
        signId: 2,
        buttonType: 1,
        name: '附近活动',
        buttonName: '第一次签到',
        beginTime: '2026-11-06 09:00',
      ),
      NearbySignActivity(
        activityId: 2,
        signId: 3,
        buttonType: 2,
        name: '签退活动',
        buttonName: '签退',
        beginTime: '',
      ),
    ]);
    return null;
  }
}

void main() {
  final now = DateTime(2026, 11, 19, 12);

  RegistrationTask queueTask({
    required int id,
    required String name,
    RegistrationTaskStatus status = RegistrationTaskStatus.waiting,
    String? message,
    String? coverUrl,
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
    coverUrl: coverUrl,
    status: status,
    message: message,
  );

  Future<void> pumpQueue(
    WidgetTester tester,
    List<RegistrationTask> tasks,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityRegistrationQueueProvider.overrideWith(
            () => _FixedQueue(tasks),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const RegistrationQueuePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('queue shows two groups with local counts', (tester) async {
    await pumpQueue(tester, [
      queueTask(id: 1, name: '校园志愿服务活动'),
      queueTask(id: 2, name: '校园运动会开幕式'),
      queueTask(
        id: 3,
        name: '校园英语角活动',
        status: RegistrationTaskStatus.processing,
        message: '处理中，请稍后查询。',
      ),
    ]);
    // 待执行组 2 项（组头标题 + 裸数字计数分开渲染），处理记录组 1 项。
    expect(find.text('待执行'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('处理记录'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('校园志愿服务活动'), findsOneWidget);
    expect(find.text('校园英语角活动'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '取消'), findsNWidgets(2));
    expect(find.text('查询结果'), findsOneWidget);
    expect(find.text('仅本次运行有效，后台可能暂停；错过不补交，失败不自动重试。'), findsOneWidget);
  });

  testWidgets('queue selection mode and footer counts', (tester) async {
    await pumpQueue(tester, [
      queueTask(id: 1, name: '校园志愿服务活动'),
      queueTask(id: 2, name: '校园运动会开幕式'),
    ]);
    expect(find.textContaining('已选 0 项', findRichText: true), findsNothing);
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('校园志愿服务活动'));
    await tester.pumpAndSettle();
    expect(find.textContaining('已选 1 项', findRichText: true), findsOneWidget);
    await tester.tap(find.text('全选'));
    await tester.pumpAndSettle();
    expect(find.textContaining('已选 2 项', findRichText: true), findsOneWidget);
    // 退出选择模式会清空已选（08 行为）。
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(find.textContaining('已选 0 项', findRichText: true), findsNothing);
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    expect(find.textContaining('已选 0 项', findRichText: true), findsOneWidget);
  });

  // 用户 2026-11-20：长标题在手机宽下应显示两行（之前反馈仅一行）。
  testWidgets('queue long title wraps to two lines on phone width', (
    tester,
  ) async {
    const longName = '2026年秋季学期校园文化艺术节开幕式暨文艺汇演系列活动之第一场';
    await pumpQueue(tester, [queueTask(id: 1, name: longName)]);
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
    final size = tester.getSize(find.text(longName));
    // 14px × 1.35 × 2 行 ≈ 38。
    expect(size.height, moreOrLessEquals(38.0, epsilon: 1.0));
  });

  // 用户 2026-11-20：选择模式下选中 item 时卡片尺寸不得变化。
  testWidgets('queue selection keeps card size', (tester) async {
    const longName = '2026年秋季学期校园文化艺术节开幕式暨文艺汇演系列活动之第一场';
    await pumpQueue(tester, [queueTask(id: 1, name: longName)]);
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
    final titleFinder = find.text(longName);
    final cardFinder = find.ancestor(
      of: titleFinder,
      matching: find.byType(InkWell),
    );
    final heightBefore = tester.getSize(cardFinder.first).height;
    final widthBefore = tester.getSize(titleFinder).width;
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    await tester.tap(titleFinder);
    await tester.pumpAndSettle();
    expect(find.textContaining('已选 1 项', findRichText: true), findsOneWidget);
    expect(tester.getSize(cardFinder.first).height, heightBefore);
    expect(tester.getSize(titleFinder).width, widthBefore);
  });

  // 用户 2026-11-20：队列卡片应显示活动真实封面，不只是占位图。
  testWidgets('queue card shows the task cover', (tester) async {
    const coverUrl = 'https://example.invalid/cover.jpg';
    await pumpQueue(tester, [
      queueTask(id: 1, name: '校园志愿服务活动', coverUrl: coverUrl),
    ]);
    final image = tester.widget<AppNetworkImage>(
      find.byWidgetPredicate(
        (widget) => widget is AppNetworkImage && widget.imageUrl == coverUrl,
      ),
    );
    expect(image.imageUrl, coverUrl);
  });

  testWidgets('queue cancel sheet cancels one task', (tester) async {
    late ProviderContainer container;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityRegistrationQueueProvider.overrideWith(
            () => _FixedQueue([
              queueTask(id: 1, name: '校园志愿服务活动'),
              queueTask(id: 2, name: '校园运动会开幕式'),
            ]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const RegistrationQueuePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    container = ProviderScope.containerOf(
      tester.element(find.byType(RegistrationQueuePage)),
    );
    await tester.tap(find.widgetWithText(TextButton, '取消').first);
    await tester.pumpAndSettle();
    expect(find.text('取消 1 个自动报名任务？'), findsOneWidget);
    expect(find.text('取消后不再自动尝试，已保存的配置仍可使用，不会取消已经提交的正式报名。'), findsOneWidget);
    await tester.tap(find.text('确认取消'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      container
          .read(activityRegistrationQueueProvider)
          .firstWhere((task) => task.id == 1)
          .status,
      RegistrationTaskStatus.canceled,
    );
    expect(find.text('已取消 1 个自动报名任务'), findsOneWidget);
  });

  testWidgets(
    'queue notice follows Material 3 bottom spacing and keeps expanded position above footer',
    (tester) async {
      await pumpQueue(tester, [queueTask(id: 1, name: '校园志愿服务活动')]);
      final notice = find.byType(ProtoFloatingNotice);
      expect(
        find.text('仅本次运行有效，后台可能暂停；错过不补交，失败不自动重试。'),
        findsOneWidget,
      );
      final scaffoldBottom = tester.getBottomLeft(find.byType(Scaffold)).dy;
      expect(scaffoldBottom - tester.getBottomLeft(notice).dy, closeTo(24.0, 0.5));

      // 进入选择模式后，浮动提示位于底部操作栏上方 16dp。
      await tester.tap(find.text('选择'));
      await tester.pumpAndSettle();
      final footerTop = tester.getTopLeft(find.text('全选')).dy;
      expect(tester.getBottomLeft(notice).dy, lessThan(footerTop));

      await tester.tap(find.byTooltip('关闭提示'));
      // 先 pump 一帧让 AnimatedOpacity 开始淡出动画，再推进 300ms
      // （动画 200ms）走完 onEnd → _noticeDismissed，再 pump 一帧重建。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(
        find.text('仅本次运行有效，后台可能暂停；错过不补交，失败不自动重试。'),
        findsNothing,
      );
    },
  );

  testWidgets('pending shows two groups with server totals', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pendingSignOutProvider((status: 2, page: 1)).overrideWith(
            (ref) async => PendingSignOutPage(
              records: List.generate(
                10,
                (i) => PendingSignOutActivity(
                  Activity(
                    id: '$i',
                    title: '签退中活动$i',
                    location: '校园活动中心',
                    startsAt: now.add(const Duration(days: 1)),
                  ),
                  false,
                ),
              ),
              total: 11,
              rawCount: 10,
            ),
          ),
          pendingSignOutProvider((status: 2, page: 2)).overrideWith(
            (ref) async => const PendingSignOutPage(
              records: [
                PendingSignOutActivity(
                  Activity(id: '10', title: '第十一个活动', location: ''),
                  false,
                ),
              ],
              total: 11,
              rawCount: 1,
            ),
          ),
          pendingSignOutProvider((status: 3, page: 1)).overrideWith(
            (ref) async => const PendingSignOutPage(
              records: [
                PendingSignOutActivity(
                  Activity(id: '20', title: '未签退活动', location: ''),
                  true,
                ),
              ],
              total: 1,
              rawCount: 1,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const PendingSignOutPageView(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 每组 server total（第 1 页 total）：签退中 11 项，未签退 1 项。
    // 「签退中」共 11 处：组头 1 + 10 张卡片的组标签。
    expect(find.text('签退中'), findsNWidgets(11));
    expect(find.text('11 项'), findsOneWidget);
    expect(find.text('未签退'), findsNWidgets(2));
    expect(find.text('1 项'), findsOneWidget);
    expect(find.text('签退中活动0'), findsOneWidget);
    expect(find.text('未签退活动'), findsOneWidget);
    // 地点为空的卡片也恒渲染地点行，显示「地点待定」（1-7）。
    expect(find.text('地点待定'), findsOneWidget);
    // 只有签退中组满足加载更多条件（rawCount==10 且 1*10<11）。
    // 按钮在 10 张卡片下方，须先 ensureVisible 否则 tap 命中不到。
    expect(find.text('加载更多'), findsOneWidget);
    await tester.ensureVisible(find.text('加载更多'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('加载更多'));
    await tester.pumpAndSettle();
    expect(find.text('第十一个活动'), findsOneWidget);
    expect(find.text('地点待定'), findsNWidgets(2));
    expect(find.text('加载更多'), findsNothing);
    expect(find.text('签退情况以活动实时状态为准'), findsOneWidget);
  });

  testWidgets('pending organized activity toasts instead of details', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pendingSignOutProvider((status: 2, page: 1)).overrideWith(
            (ref) async =>
                const PendingSignOutPage(records: [], total: 0, rawCount: 0),
          ),
          pendingSignOutProvider((status: 3, page: 1)).overrideWith(
            (ref) async => const PendingSignOutPage(
              records: [
                PendingSignOutActivity(
                  Activity(id: '5', title: '组织活动', location: ''),
                  true,
                ),
              ],
              total: 1,
              rawCount: 1,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const PendingSignOutPageView(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 组织活动卡片上已有该行提示；点按后 Toast 再出现一次，共两处。
    expect(find.text('组织活动请在小程序中查看'), findsOneWidget);
    await tester.tap(find.text('组织活动'));
    await tester.pump();
    expect(find.text('组织活动请在小程序中查看'), findsNWidgets(2));
  });

  testWidgets('history batch button opens the batch sheet (G8)', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          signHistoryPageProvider(1).overrideWith(
            (ref) async => const SignHistoryPageResult(
              records: [
                SignHistoryRecord(
                  activityId: 12,
                  name: '测试活动',
                  beginTime: '2026-11-05',
                  siteName: '教室',
                  signedNumber: 1,
                  signNumber: 2,
                  signOutNumber: 0,
                ),
              ],
            ),
          ),
          signBatchesProvider((activityId: 12, type: 2)).overrideWith(
            (ref) async => [
              const SignBatch(
                name: '签退',
                beginTime: '',
                endTime: '',
                statusName: '未签退',
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SignHistoryPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('测试活动'), findsOneWidget);
    await tester.tap(
      find.byWidgetPredicate((w) => w is ProtoPfBatchButton && w.label == '签退'),
    );
    await tester.pumpAndSettle();
    // G8：批次弹窗已改 bottom sheet（标题 + 批次行 + 关闭按钮）。
    expect(find.text('签退批次'), findsOneWidget);
    expect(find.text('未签退'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(find.text('签退批次'), findsNothing);
  });

  testWidgets('nearby U12: unsupported device disables the search entry', (
    tester,
  ) async {
    // 注意：flutter test 宿主上报 defaultTargetPlatform == android，
    // 默认 AndroidLocationService.supported 为 true；非 Android 门
    // 须用 supported=false 的桩显式覆盖，不能靠宿主平台。
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          androidLocationServiceProvider.overrideWith(
            (ref) => _UnsupportedLocation(ref),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const NearbySignPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('准备查找附近活动'), findsOneWidget);
    expect(find.text('当前设备不支持定位签到，请使用扫码签到。'), findsOneWidget);
    final button = tester.widget<ProtoPfSmallPrimaryButton>(
      find.byType(ProtoPfSmallPrimaryButton),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('nearby results show count and actions', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // _search 要求会话非空，且定位权限门要求政策 + 位置双同意，
          // 否则搜索在同意弹窗前就返回。
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async => const PrivacyChoices(policy: true, location: true),
          ),
          androidLocationServiceProvider.overrideWith(
            (ref) => _TestLocation(ref),
          ),
          nearbySignProvider.overrideWith(_StubNearby.new),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const NearbySignPage()),
      ),
    );
    await tester.pumpAndSettle();
    // 初始态须先点「查找附近活动」触发搜索，桩才返回结果。
    await tester.tap(find.text('查找附近活动'));
    await tester.pumpAndSettle();
    expect(find.text('查询完成 · 2 个批次'), findsOneWidget);
    expect(find.text('重新查找'), findsOneWidget);
    expect(find.text('附近活动'), findsOneWidget);
    expect(find.text('签退活动'), findsOneWidget);
    expect(find.text('定位签到'), findsNWidgets(2));
    expect(find.text('评价并签退'), findsOneWidget);
  });

  testWidgets('nearby empty results show the pin empty state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          androidLocationServiceProvider.overrideWith(
            (ref) => _TestLocation(ref),
          ),
          nearbySignProvider.overrideWith(() => _EmptyNearby()),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const NearbySignPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('附近暂无可签到活动'), findsOneWidget);
    expect(find.text('重新查找'), findsOneWidget);
  });

  testWidgets('scan viewfinder opens and closes on demand', (tester) async {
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
    expect(find.text('扫描活动二维码'), findsOneWidget);
    expect(find.text('准备好后打开相机'), findsOneWidget);
    expect(find.text('打开相机扫码'), findsOneWidget);
    expect(find.text('相机仅用于识别活动二维码'), findsOneWidget);
    await tester.tap(find.text('打开相机扫码'));
    // 扫描线动画在相机打开后永不停，此处用有界 pump。
    await tester.pump();
    expect(find.text('关闭相机'), findsOneWidget);
    expect(find.text('正在识别活动二维码'), findsOneWidget);
    expect(find.text('模拟扫码'), findsOneWidget);
    await tester.tap(find.text('关闭相机'));
    await tester.pump();
    expect(find.text('打开相机扫码'), findsOneWidget);
    expect(find.text('模拟扫码'), findsNothing);
  });

  testWidgets('scan failure message renders in an info box above the action', (
    tester,
  ) async {
    // 1-15：扫码失败提示用 ProtoPfInfoBox（error 变体），位于取景框与
    // 操作按钮之间，不再是页尾无样式纯文本。
    FlutterSecureStorage.setMockInitialValues({});
    final client = DioClient(TokenStorage(FlutterSecureStorage()));
    addTearDown(client.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // 真实定位服务的 cancel() 走原生 channel，测试环境无响应会
          // 挂住 _scan 的 finally、按钮一直停在「正在处理…」；用桩。
          androidLocationServiceProvider.overrideWith(_TestLocation.new),
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
        ],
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
    await tester.tap(find.text('打开相机扫码'));
    await tester.pump();
    await tester.tap(find.text('模拟扫码'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ProtoPfInfoBox), findsOneWidget);
    expect(find.text('无法解析签到二维码。'), findsOneWidget);
    // 提示盒在操作按钮上方（取景框与按钮之间）。
    expect(
      tester.getTopLeft(find.byType(ProtoPfInfoBox)).dy,
      lessThan(tester.getTopLeft(find.text('打开相机扫码')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('evaluation preview shows banner, stars, no submit', (
    tester,
  ) async {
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
    expect(find.text('填写评价（必填）'), findsOneWidget);
    // S19：仅预览时顶部横幅（submissionQuery == null，无提交按钮）。
    expect(find.textContaining('仅供预览'), findsOneWidget);
    expect(find.text('提交评价并签退'), findsNothing);
    expect(find.text('活动组织'), findsOneWidget);
    expect(find.textContaining('请选择评分'), findsOneWidget);
    await tester.tap(find.byTooltip('活动组织 4 星'));
    await tester.pump();
    expect(find.textContaining('已选 4 星'), findsOneWidget);
  });
}

class _EmptyNearby extends NearbySignController {
  @override
  AsyncValue<List<NearbySignActivity>>? build() =>
      const AsyncData(<NearbySignActivity>[]);
}
