// 批 5 widget + 服务测试：我的页 badge（G5）/ 资料弹窗（G4）/
// 我的活动分组与 U18 部分失败（G6）/ 检测更新（G13/U4）/
// 关于与许可（C17/C19）/ 隐私页（C18/U19）。
//
// 挂载用精简 ProviderScope + AppTheme.light（ProtoTokens 须注册）。
// 不发真实请求：我的活动覆盖 myActivitiesProvider（固定结果），
// 待签退 badge 覆盖 pendingSignOutProvider 两个实例，我的页总览
// 覆盖 activityProvider，隐私页覆盖 privacyChoicesProvider +
// 定位服务桩；检测更新用 StubAdapter 桩 Dio。

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/app/theme/proto_tokens.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/core/services/update_check_service.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/my_activities_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/pending_sign_out_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/features/privacy/presentation/privacy_pages.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/pages/profile_page.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/profile/presentation/widgets/profile_dialog.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:fingertip_pie/shared/widgets/foundation/proto_pf.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/stub_adapter.dart';

class _FixedUser extends CurrentUser {
  _FixedUser(this.user);
  final UserModel user;
  @override
  Future<UserModel?> build() async => user;
  // 我的页 initState 会在 post-frame 调 refresh()；真实实现会读
  // userRepositoryProvider → SharedPreferences，在测试里无 mock 会
  // 一直挂起、teardown 时抛 ProviderDisposedException。固定用户
  // 不需要刷新，直接空实现。
  @override
  Future<void> refresh({bool force = false}) async {}
}

const _user = UserModel(
  name: '测试用户',
  schoolName: '测试学校',
  collegeName: '测试学院',
  majorName: '测试专业',
  className: '测试班级',
  studyNumber: '20240001',
  userName: 'testuser',
  maskedPhoneNumber: '138****0000',
  email: 'test@example.com',
  labelList: [
    UserLabel(name: '标签一'),
    UserLabel(name: '标签二'),
    UserLabel(name: '标签三'),
    UserLabel(name: '标签四'),
  ],
);

Activity _activity({
  required String id,
  required String title,
  int status = 4,
  String? statusName,
  int? plate,
  DateTime? startsAt,
  DateTime? endsAt,
}) => Activity(
  id: id,
  title: title,
  location: '校园活动中心',
  status: status,
  statusName: statusName,
  plate: plate,
  startsAt: startsAt,
  endsAt: endsAt,
);

PendingSignOutPage _pendingPage(int total) =>
    PendingSignOutPage(records: const [], total: total, rawCount: 0);

class _FixedMyActivities extends MyActivitiesNotifier {
  _FixedMyActivities(this.result);
  final MyActivitiesResult result;
  @override
  Future<MyActivitiesResult> build() async => result;
}

class _FailingMyActivities extends MyActivitiesNotifier {
  @override
  Future<MyActivitiesResult> build() async {
    throw const ApiException('用户活动加载失败');
  }
}

/// U18 重试桩：初次为部分失败（3 条 + 失败页 2），重试后全量成功。
class _RetryableMyActivities extends MyActivitiesNotifier {
  _RetryableMyActivities(this.initial, this.afterRetry);
  final MyActivitiesResult initial;
  final MyActivitiesResult afterRetry;
  @override
  Future<MyActivitiesResult> build() async => initial;
  @override
  Future<void> retryFailedPage() async {
    state = AsyncData(afterRetry);
  }
}

class _UnsupportedLocation extends AndroidLocationService {
  _UnsupportedLocation(super.ref);
  @override
  bool get supported => false;
  @override
  Future<void> cancel() async {}
}

Future<void> _pumpProfile(
  WidgetTester tester, {
  required int total2,
  required int total3,
  List<Activity> activities = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith(() => _FixedUser(_user)),
        activityProvider.overrideWith((ref) async => activities),
        pendingSignOutProvider((status: 2, page: 1))
            .overrideWith((ref) async => _pendingPage(total2)),
        pendingSignOutProvider((status: 3, page: 1))
            .overrideWith((ref) async => _pendingPage(total3)),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const ProfilePage()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpMyActivities(
  WidgetTester tester,
  MyActivitiesNotifier Function() create,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [myActivitiesProvider.overrideWith(create)],
      child: MaterialApp(theme: AppTheme.light, home: const HomePage()),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  group('G5 待签退 badge', () {
    testWidgets('badge 显示两状态 server total 之和', (tester) async {
      await _pumpProfile(tester, total2: 3, total3: 2);
      expect(find.text('待签退'), findsOneWidget);
      final badge = find.byKey(
        const ValueKey('pending-sign-out-badge'),
      );
      expect(badge, findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      // 红底圆点贴在「待签退」文本右上角（用户 2026-11-20 决定）：
      // badge 顶部高过文本顶部、右缘超出文本右缘、左缘仍在文本内。
      final labelRect = tester.getRect(find.text('待签退'));
      final badgeRect = tester.getRect(badge);
      expect(badgeRect.top, lessThan(labelRect.top));
      expect(badgeRect.right, greaterThan(labelRect.right));
      expect(badgeRect.left, lessThan(labelRect.right));
      // 红底：token profileBadgeDot，白字。
      final dot = tester.widget<Container>(badge);
      final decoration = dot.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFFE5484D));
    });

    testWidgets('总数为 0 时不显示 badge', (tester) async {
      await _pumpProfile(tester, total2: 0, total3: 0);
      expect(find.text('待签退'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('pending-sign-out-badge')),
        findsNothing,
      );
    });

    testWidgets('我的活动总览卡依次展示待开始、进行中、已参与及对应数据', (tester) async {
      await _pumpProfile(
        tester,
        total2: 0,
        total3: 0,
        activities: [
          _activity(
            id: '1',
            title: '待开始一',
            status: 4,
            statusName: '待开始',
            startsAt: DateTime(2030, 6, 1),
            endsAt: DateTime(2030, 6, 2),
          ),
          _activity(
            id: '2',
            title: '待开始二',
            status: 4,
            statusName: '待开始',
            startsAt: DateTime(2030, 7, 1),
            endsAt: DateTime(2030, 7, 2),
          ),
          _activity(
            id: '3',
            title: '进行中一',
            status: 5,
            statusName: '进行中',
            startsAt: DateTime(2020, 1, 1),
            endsAt: DateTime(2030, 1, 1),
          ),
          _activity(
            id: '4',
            title: '已完结一',
            status: 8,
            statusName: '已完结',
          ),
        ],
      );
      final upcomingLabel = find.text('待开始');
      final inProgressLabel = find.text('进行中');
      final participatedLabel = find.text('已参与');
      expect(upcomingLabel, findsOneWidget);
      expect(inProgressLabel, findsOneWidget);
      expect(participatedLabel, findsOneWidget);
      expect(find.text('参与活动'), findsNothing);
      expect(find.text('已结束'), findsNothing);

      // 从左到右顺序：待开始 -> 进行中 -> 已参与。
      expect(
        tester.getCenter(upcomingLabel).dx,
        lessThan(tester.getCenter(inProgressLabel).dx),
      );
      expect(
        tester.getCenter(inProgressLabel).dx,
        lessThan(tester.getCenter(participatedLabel).dx),
      );

      // 数值对应：待开始 2、进行中 1、已参与 4。
      final upcomingCol = find.ancestor(
        of: upcomingLabel,
        matching: find.byType(Column),
      ).first;
      final inProgressCol = find.ancestor(
        of: inProgressLabel,
        matching: find.byType(Column),
      ).first;
      final participatedCol = find.ancestor(
        of: participatedLabel,
        matching: find.byType(Column),
      ).first;
      final upcomingValue = find.descendant(
        of: upcomingCol,
        matching: find.text('2'),
      );
      expect(upcomingValue, findsOneWidget);
      expect(
        find.descendant(of: inProgressCol, matching: find.text('1')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: participatedCol, matching: find.text('4')),
        findsOneWidget,
      );

      // 「待开始」沿用原首位「参与活动」的数字高亮颜色。
      final tokens = tester.element(upcomingValue).protoTokens;
      expect(
        tester.widget<Text>(upcomingValue).style?.color,
        tokens.profileMetricFirst,
      );
    });

    testWidgets('一状态加载失败时不显示 badge', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWith(() => _FixedUser(_user)),
            activityProvider.overrideWith((ref) async => <Activity>[]),
            pendingSignOutProvider((status: 2, page: 1))
                .overrideWith((ref) async => _pendingPage(3)),
            pendingSignOutProvider((status: 3, page: 1))
                .overrideWith((ref) async => throw const ApiException('失败')),
          ],
          child: MaterialApp(theme: AppTheme.light, home: const ProfilePage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('待签退'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('pending-sign-out-badge')),
        findsNothing,
      );
    });
  });

  group('G4 资料弹窗', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('资料内容与标题分割线（${theme.brightness.name}）', (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showProfileDialog(context, _user),
                    child: const Text('打开'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('打开'));
        await tester.pumpAndSettle();

        final title = find.text('个人资料');
        expect(title, findsOneWidget);
        expect(find.text('校园资料'), findsOneWidget);
        expect(find.text('账号资料'), findsOneWidget);
        expect(find.text('测试用户'), findsWidgets);
        expect(find.text('测试学校'), findsOneWidget);
        expect(find.text('测试专业'), findsOneWidget);
        expect(find.text('测试班级'), findsOneWidget);
        expect(find.text('20240001'), findsOneWidget);
        expect(find.text('test@example.com'), findsOneWidget);
        expect(find.text('标签一'), findsOneWidget);
        expect(find.text('标签二'), findsOneWidget);
        expect(find.text('标签三'), findsOneWidget);
        expect(find.text('标签四'), findsNothing);
        final tokens = tester.element(title).protoTokens;
        final divider = find.ancestor(
          of: title,
          matching: find.byWidgetPredicate((widget) {
            if (widget case DecoratedBox(
              decoration: BoxDecoration(:final border),
            )) {
              return border is Border &&
                  border.top.style == BorderStyle.none &&
                  border.bottom.style == BorderStyle.solid &&
                  border.bottom.color == tokens.profileDialogHeadBorder &&
                  border.bottom.color.a > 0;
            }
            return false;
          }),
        );
        for (final width in [320.0, 390.0, 600.0, 900.0, 1280.0]) {
          tester.view.physicalSize = Size(width, 720);
          await tester.pumpAndSettle();
          expect(divider, findsOneWidget);
          expect(
            tester.getBottomLeft(divider).dy,
            greaterThan(tester.getBottomLeft(title).dy),
          );
          expect(tester.takeException(), isNull);
        }
        await tester.tap(find.byTooltip('关闭个人资料'));
        await tester.pumpAndSettle();
        expect(title, findsNothing);
      });
    }
  });

  group('G6 我的活动分组', () {
    testWidgets('四组同屏，空组不显示', (tester) async {
      final activities = [
        _activity(
          id: '1',
          title: '待开始活动',
          status: 4,
          statusName: '待开始',
          plate: 1,
          startsAt: DateTime(2030, 6, 1),
          endsAt: DateTime(2030, 6, 2),
        ),
        _activity(
          id: '2',
          title: '进行中活动',
          status: 5,
          statusName: '进行中',
          plate: 2,
          startsAt: DateTime(2020, 1, 1),
          endsAt: DateTime(2030, 1, 1),
        ),
        _activity(id: '3', title: '已结束活动', status: 8, statusName: '已完结', plate: 3),
        _activity(id: '4', title: '待确认活动', status: 4, statusName: '待开始'),
      ];
      await _pumpMyActivities(
        tester,
        () => _FixedMyActivities(MyActivitiesResult(records: activities)),
      );
      for (final title in ['待开始', '进行中', '已结束', '状态待确认']) {
        // 组头与卡片状态标签可能同文（如「待开始」），用 ProtoPfSectionHead
        // 祖先限定，只断言组头。
        expect(
          find.ancestor(
            of: find.text(title),
            matching: find.byType(ProtoPfSectionHead),
          ),
          findsOneWidget,
        );
      }
      for (final name in ['待开始活动', '进行中活动', '已结束活动', '待确认活动']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text('已报名'), findsNothing);
      expect(find.text('地点待定'), findsNothing);
      expect(find.text('校园活动中心'), findsNothing);

      // 封面左上角复用活动广场斜角板块缎带（有 plate 显示，无 plate 不显示），
      // 且「我的活动」卡片按 0.8125 等比缩放。
      final ribbons = tester.widgetList<ProtoPlateRibbon>(
        find.byType(ProtoPlateRibbon),
      );
      expect(ribbons.length, 3);
      for (final ribbon in ribbons) {
        expect(ribbon.scale, 0.8125);
      }
      expect(find.text('完满活动'), findsOneWidget);
      expect(find.text('就创活动'), findsOneWidget);
      expect(find.text('名师课堂'), findsOneWidget);

      final titleWidget = tester.widget<Text>(find.text('待开始活动'));
      expect(titleWidget.maxLines, 1);
      expect(titleWidget.overflow, TextOverflow.ellipsis);

      // 封面与右侧信息区域高度持平（顶/底对齐）。
      final coverRect = tester.getRect(find.byType(ProtoPfCover).first);
      final titleRect = tester.getRect(find.text('待开始活动'));
      final infoColumn = find.ancestor(
        of: find.text('待开始活动'),
        matching: find.byType(Column),
      );
      final infoRect = tester.getRect(infoColumn.first);
      expect(coverRect.top, closeTo(titleRect.top, 0.5));
      expect(coverRect.height, closeTo(infoRect.height, 0.5));
    });

    testWidgets('每组先 3 条，展开更多每次 +9', (tester) async {
      final activities = List.generate(
        4,
        (i) => _activity(
          id: '$i',
          title: '待开始活动$i',
          status: 4,
          statusName: '待开始',
          startsAt: DateTime(2030, 6, 1),
          endsAt: DateTime(2030, 6, 2),
        ),
      );
      await _pumpMyActivities(
        tester,
        () => _FixedMyActivities(MyActivitiesResult(records: activities)),
      );
      expect(find.text('待开始活动0'), findsOneWidget);
      expect(find.text('待开始活动3'), findsNothing);
      expect(find.text('展开更多待开始活动'), findsOneWidget);
      // 08 规则：只有最后一组（状态待确认）仅有内容时显示；其余空组
      // 显示组头 +「暂无活动」。
      expect(
        find.ancestor(
          of: find.text('进行中'),
          matching: find.byType(ProtoPfSectionHead),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.text('已结束'),
          matching: find.byType(ProtoPfSectionHead),
        ),
        findsOneWidget,
      );
      expect(find.text('状态待确认'), findsNothing);
      expect(find.text('暂无活动'), findsNWidgets(2));
      await tester.tap(find.text('展开更多待开始活动'));
      await tester.pump();
      expect(find.text('待开始活动3'), findsOneWidget);
      expect(find.text('展开更多待开始活动'), findsNothing);
    });

    testWidgets('无活动时空态', (tester) async {
      await _pumpMyActivities(
        tester,
        () => _FixedMyActivities(const MyActivitiesResult(records: [])),
      );
      expect(find.text('暂无参与活动'), findsOneWidget);
      expect(find.text('浏览活动广场'), findsOneWidget);
    });

    testWidgets('整页加载失败时错误态', (tester) async {
      await _pumpMyActivities(tester, _FailingMyActivities.new);
      // 错误态的 AsyncError 传播比数据态多要一帧，pumpAndSettle 等稳。
      await tester.pumpAndSettle();
      expect(find.text('活动加载失败'), findsOneWidget);
    });
  });

  group('U18 部分失败', () {
    testWidgets('部分失败 Toast + 重试行，重试后恢复', (tester) async {
      final initial = MyActivitiesResult(
        records: [
          _activity(
            id: '1',
            title: '已加载活动1',
            status: 4,
            statusName: '待开始',
            startsAt: DateTime(2030, 6, 1),
            endsAt: DateTime(2030, 6, 2),
          ),
        ],
        failedPage: 2,
        failure: const ApiException('第二页加载失败'),
      );
      final afterRetry = MyActivitiesResult(
        records: [
          _activity(
            id: '1',
            title: '已加载活动1',
            status: 4,
            statusName: '待开始',
            startsAt: DateTime(2030, 6, 1),
            endsAt: DateTime(2030, 6, 2),
          ),
          _activity(
            id: '2',
            title: '续拉活动2',
            status: 4,
            statusName: '待开始',
            startsAt: DateTime(2030, 6, 1),
            endsAt: DateTime(2030, 6, 2),
          ),
        ],
      );
      await _pumpMyActivities(
        tester,
        () => _RetryableMyActivities(initial, afterRetry),
      );
      expect(find.text('已加载活动1'), findsOneWidget);
      expect(find.text('加载失败，请稍后再试'), findsOneWidget);
      expect(find.text('重新加载'), findsOneWidget);
      await tester.tap(find.text('重新加载'));
      await tester.pump();
      await tester.pump();
      expect(find.text('重新加载'), findsNothing);
      expect(find.text('续拉活动2'), findsOneWidget);
    });
  });

  group('G13/U4 检测更新', () {
    // SIGNING_SPEC 的公开测试向量密钥（仅供测试核对签名算法，
    // 绝不是真实密钥；真实密钥只从 --dart-define 读）。
    const testSignKey = 'test-client-sign-key-0123456789abcdef';

    testWidgets('端点为空时提示未配置，不发请求', (tester) async {
      final service = UpdateCheckService(endpoint: '');
      final result = await service.check(currentVersion: '0.1.0+1');
      expect(result.status, UpdateCheckStatus.unavailable);
      expect(result.message, '更新服务尚未配置');
    });

    // 注意：纯服务测试必须用 test()，不能用 testWidgets——
    // testWidgets 下 await 真实 Dio 调用会挂起（响应流的事件投递
    // 依赖测试绑定 pump，见 zz_probe 验证；且 Future.timeout 的
    // 计时器在 testWidgets 下是假时间，不会触发）。
    test('Worker 响应映射：有新版 / 已是最新 / 响应异常', () async {
      Dio stubDio(Map<String, dynamic>? body, {int status = 200}) {
        final dio = Dio();
        dio.httpClientAdapter = StubAdapter(
          (_) async => jsonResponse(body, status: status),
        );
        return dio;
      }

      UpdateCheckService service(Map<String, dynamic>? body, {int status = 200}) =>
          UpdateCheckService(
            dio: stubDio(body, status: status),
            endpoint: 'https://example.invalid',
            signKey: testSignKey,
          );

      final newer = await service({
        'versionName': '0.2.0',
        'versionCode': 2,
        'updateTitle': '新版来了',
        'updateLog': ['优化活动信息展示', '修复部分问题'],
        'force': false,
        'downloadUrl': 'https://example.invalid/app.apk',
      }).check(currentVersion: '0.1.0+1');
      expect(newer.status, UpdateCheckStatus.updateAvailable);
      expect(newer.latestVersion, '0.2.0');
      expect(newer.latestVersionCode, 2);
      expect(newer.updateTitle, '新版来了');
      expect(newer.changelogItems, ['优化活动信息展示', '修复部分问题']);
      expect(newer.force, isFalse);
      expect(newer.downloadUrl, 'https://example.invalid/app.apk');

      final same = await service({
        'versionName': '0.1.0',
        'versionCode': 1,
      }).check(currentVersion: '0.1.0+1');
      expect(same.status, UpdateCheckStatus.upToDate);

      // 无 versionCode 时退回 versionName 逐段比：build 号不同不算新版；
      // 支持 v 前缀与四段版本号（如 v1.26.11.1）。
      final buildOnly = await service({
        'versionName': '0.1.0+2',
      }).check(currentVersion: '0.1.0+1');
      expect(buildOnly.status, UpdateCheckStatus.upToDate);
      final vPrefixedNewer = await service({
        'versionName': 'v1.26.11.2',
      }).check(currentVersion: 'v1.26.11.1+126111');
      expect(vPrefixedNewer.status, UpdateCheckStatus.updateAvailable);
      final vPrefixedSame = await service({
        'versionName': 'v1.26.11.1',
      }).check(currentVersion: 'v1.26.11.1+126111');
      expect(vPrefixedSame.status, UpdateCheckStatus.upToDate);

      // versionCode 优先：名字更新但 code 相同不算新版；名字相同但
      // code 更大算新版。
      final codeSame = await service({
        'versionName': '0.2.0',
        'versionCode': 1,
      }).check(currentVersion: '0.1.0+1');
      expect(codeSame.status, UpdateCheckStatus.upToDate);
      final codeNewer = await service({
        'versionName': '0.1.0',
        'versionCode': 2,
      }).check(currentVersion: '0.1.0+1');
      expect(codeNewer.status, UpdateCheckStatus.updateAvailable);

      // updateLog 是单个字符串时容错为单条。
      final logString = await service({
        'versionName': '0.2.0',
        'versionCode': 2,
        'updateLog': '只改了一行',
      }).check(currentVersion: '0.1.0+1');
      expect(logString.changelogItems, ['只改了一行']);

      final bad = await service({
        'minimumVersion': '0.1.0+1',
      }).check(currentVersion: '0.1.0+1');
      expect(bad.status, UpdateCheckStatus.unavailable);
      expect(bad.message, '检查失败，请稍后再试。');

      // D1 行缺失：Worker 返回 404 {"error": "未查询到版本更新数据"}，
      // 服务端文案原样展示。
      final missing = await service(
        {'error': '未查询到版本更新数据'},
        status: 404,
      ).check(currentVersion: '0.1.0+1');
      expect(missing.status, UpdateCheckStatus.unavailable);
      expect(missing.message, '未查询到版本更新数据');

      // 密钥为空时不发请求（即使端点与桩响应都就绪）。
      final noKey = await UpdateCheckService(
        dio: stubDio({'versionName': '0.2.0', 'versionCode': 2}),
        endpoint: 'https://example.invalid',
        signKey: '',
      ).check(currentVersion: '0.1.0+1');
      expect(noKey.status, UpdateCheckStatus.unavailable);
      expect(noKey.message, '更新服务尚未配置');
    });

    testWidgets('关于页检测更新行：未配置时弹检查失败弹窗', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const AboutPage()),
      );
      await tester.pumpAndSettle();
      expect(find.text('指尖派 Pro'), findsOneWidget);
      expect(find.text('版本 v1.26.11.1+126111'), findsOneWidget);
      expect(find.text('检测更新'), findsOneWidget);
      await tester.tap(find.text('检测更新'));
      // 过渡态含转圈（永不停的动画），不用 pumpAndSettle；有界 pump
      // 足够让检查完成、过渡态换成结果态。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('检查更新失败'), findsOneWidget);
      expect(find.text('更新服务尚未配置'), findsOneWidget);
      expect(find.text('重新检查'), findsOneWidget);
      await tester.tap(find.text('取消'));
      // 弹窗退出有离场动画：先 pump 一帧让点按生效、动画起播，
      // 再 pump 300ms 让路由真正离树。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('检查更新失败'), findsNothing);
    });
  });

  group('C19 开源许可', () {
    testWidgets('真实清单 + 详情真实正文，无原型提示', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: OpenSourceLicensesPage(
            loader: () => Stream.fromIterable(const [
              LicenseEntryWithLineBreaks(['alpha_pkg'], 'Alpha license text.'),
              LicenseEntryWithLineBreaks(['beta_pkg'], 'Beta license text.'),
            ]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('开源许可'), findsWidgets);
      expect(find.text('许可列表'), findsOneWidget);
      expect(find.text('2 项'), findsOneWidget);
      expect(find.text('alpha_pkg'), findsOneWidget);
      expect(find.text('实际许可清单及正文以正式构建为准'), findsNothing);
      await tester.tap(find.text('alpha_pkg'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Alpha license text.'), findsOneWidget);
      expect(find.text('文本不是正式的开源许可证'), findsNothing);
    });
  });

  group('C18/U19 隐私页', () {
    Future<void> pumpSettings(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            privacyChoicesProvider.overrideWithBuild(
              (_, _) async =>
                  const PrivacyChoices(policy: true, location: true),
            ),
            androidLocationServiceProvider.overrideWith(
              (ref) => _UnsupportedLocation(ref),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const PrivacySettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('设置页用新名 + 真实状态', (tester) async {
      await pumpSettings(tester);
      // 「你的选择，由你管理」intro 卡已按用户 2026-11-20 要求删除。
      expect(find.text('你的选择，由你管理'), findsNothing);
      expect(find.text('撤回隐私政策授权'), findsOneWidget);
      expect(find.text('撤回隐私政策同意'), findsNothing);
      expect(find.text('位置使用同意'), findsOneWidget);
      expect(find.text('已同意'), findsWidgets);
      expect(find.text('系统权限'), findsOneWidget);
    });

    testWidgets('撤回弹窗用新标题，取消可关闭', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('撤回隐私政策授权'));
      await tester.pumpAndSettle();
      expect(find.text('撤回隐私政策授权'), findsWidgets);
      expect(find.text('确认撤回'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('确认撤回'), findsNothing);
    });

    testWidgets('政策页 7 节真实文本，无摘要提示', (tester) async {
      // 高视口让 7 节一次进树（ListView 懒构建，屏外节不进树）。
      tester.view.physicalSize = const Size(390, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const PrivacyPolicyPage()),
      );
      await tester.pumpAndSettle();
      expect(find.text('隐私政策与第三方 SDK'), findsOneWidget);
      expect(find.text('了解信息如何使用'), findsOneWidget);
      expect(find.text('版本：2026-11-07 · 请在使用前阅读'), findsOneWidget);
      for (final title in [
        '关于本工具',
        '相机与二维码',
        '登录与课表',
        '活动与用户资料',
        '位置与第三方 SDK',
        '您的选择',
        '诊断与保存',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('摘要 · 非正式政策'), findsNothing);
      expect(find.text('查看高德开放平台隐私权政策'), findsOneWidget);
    });
  });
}
