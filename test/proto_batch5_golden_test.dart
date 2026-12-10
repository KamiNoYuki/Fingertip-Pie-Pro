// 批 5 金色图：我的页（浅/深）、资料弹窗（浅/深）、我的活动（浅）、
// 关于（浅）、隐私设置（浅）。
//
// 首次生成：flutter test test/proto_batch5_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下；只在 Linux 上生成与比对。
// 文字用 FontLoader 加载原型字体 Noto Sans SC（08 同款做法）+ MaterialIcons。
// 画布 428×926、dpr 2.0（08 金色图写法）。本批 7 张均无永不停的动画，
// 用 pumpAndSettle。

import 'package:fingertip_pie/app/theme/app_theme.dart';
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
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/golden_fonts.dart';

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
    UserLabel(name: '摄影'),
    UserLabel(name: '志愿服务'),
    UserLabel(name: '运动'),
  ],
);

Activity _activity({
  required String id,
  required String title,
  int status = 4,
  String? statusName,
  DateTime? startsAt,
  DateTime? endsAt,
}) => Activity(
  id: id,
  title: title,
  location: '校园活动中心',
  status: status,
  statusName: statusName,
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

class _UnsupportedLocation extends AndroidLocationService {
  _UnsupportedLocation(super.ref);
  @override
  bool get supported => false;
  @override
  Future<void> cancel() async {}
}

void main() {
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

  /// asset 图片（AppLogo 吉祥物、资料弹窗窗影）在 testWidgets 下不经
  /// runAsync 无法完成解码：ImageStream 的 codec 回调依赖真实事件循环，
  /// 光 pumpAndSettle 等不到（probe：loaded=false failed=false，
  /// 而 runAsync 下 rootBundle.load 正常读出 990494 字节）。
  /// 含 asset 图的金色图用例先 runAsync 预缓存，再截图。
  Future<void> precacheAssets(WidgetTester tester) async {
    final context = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/images/app_logo.png'),
        context,
      );
      await precacheImage(
        const AssetImage('assets/images/profile_window_shadow.png'),
        context,
      );
    });
    await tester.pumpAndSettle();
  }

  List<Activity> profileActivities() => [
    _activity(
      id: '1',
      title: '待开始活动',
      status: 4,
      statusName: '待开始',
      startsAt: DateTime(2030, 6, 1),
      endsAt: DateTime(2030, 6, 2),
    ),
    _activity(id: '2', title: '已结束活动', status: 8, statusName: '已完结'),
  ];

  Future<void> pumpProfile(
    WidgetTester tester, {
    required ThemeData theme,
    required String golden,
  }) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith(() => _FixedUser(_user)),
          activityProvider.overrideWith((ref) async => profileActivities()),
          pendingSignOutProvider((status: 2, page: 1))
              .overrideWith((ref) async => _pendingPage(3)),
          pendingSignOutProvider((status: 3, page: 1))
              .overrideWith((ref) async => _pendingPage(2)),
        ],
        child: MaterialApp(theme: theme, home: const ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ProfilePage),
      matchesGoldenFile('goldens/$golden'),
    );
  }

  goldenTestWidgets('profile light', (tester) async {
    await pumpProfile(
      tester,
      theme: AppTheme.light,
      golden: 'proto_profile_light.png',
    );
  });

  goldenTestWidgets('profile dark', (tester) async {
    await pumpProfile(
      tester,
      theme: AppTheme.dark,
      golden: 'proto_profile_dark.png',
    );
  });

  goldenTestWidgets('profile dialog light', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith(() => _FixedUser(_user)),
          activityProvider.overrideWith((ref) async => profileActivities()),
          pendingSignOutProvider((status: 2, page: 1))
              .overrideWith((ref) async => _pendingPage(3)),
          pendingSignOutProvider((status: 3, page: 1))
              .overrideWith((ref) async => _pendingPage(2)),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();
    await precacheAssets(tester);
    await tester.tap(find.text('查看资料'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Dialog),
      matchesGoldenFile('goldens/proto_profile_dialog_light.png'),
    );
  });

  goldenTestWidgets('profile dialog dark', (tester) async {
    // 深色窗影回归：原型 opacity:.12 在深色卡片上看不见，2026-11-20
    // 用户真机反馈后改为 0.4；本图锁定深色窗影可见。
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith(() => _FixedUser(_user)),
          activityProvider.overrideWith((ref) async => profileActivities()),
          pendingSignOutProvider((status: 2, page: 1))
              .overrideWith((ref) async => _pendingPage(3)),
          pendingSignOutProvider((status: 3, page: 1))
              .overrideWith((ref) async => _pendingPage(2)),
        ],
        child: MaterialApp(theme: AppTheme.dark, home: const ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();
    await precacheAssets(tester);
    await tester.tap(find.text('查看资料'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Dialog),
      matchesGoldenFile('goldens/proto_profile_dialog_dark.png'),
    );
  });

  goldenTestWidgets('my activities light', (tester) async {
    setCanvas(tester);
    final activities = [
      _activity(
        id: '1',
        title: '待开始活动',
        status: 4,
        statusName: '待开始',
        startsAt: DateTime(2030, 6, 1),
        endsAt: DateTime(2030, 6, 2),
      ),
      _activity(
        id: '2',
        title: '进行中活动',
        status: 5,
        statusName: '进行中',
        startsAt: DateTime(2020, 1, 1),
        endsAt: DateTime(2030, 1, 1),
      ),
      _activity(id: '3', title: '已结束活动', status: 8, statusName: '已完结'),
      _activity(id: '4', title: '待确认活动', status: 4, statusName: '待开始'),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myActivitiesProvider.overrideWith(
            () => _FixedMyActivities(MyActivitiesResult(records: activities)),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(HomePage),
      matchesGoldenFile('goldens/proto_my_activities_light.png'),
    );
  });

  goldenTestWidgets('about light', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const AboutPage()),
    );
    await tester.pumpAndSettle();
    await precacheAssets(tester);
    await expectLater(
      find.byType(AboutPage),
      matchesGoldenFile('goldens/proto_about_light.png'),
    );
  });

  goldenTestWidgets('privacy light', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async => const PrivacyChoices(policy: true, location: true),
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
    await expectLater(
      find.byType(PrivacySettingsPage),
      matchesGoldenFile('goldens/proto_privacy_light.png'),
    );
  });
}
