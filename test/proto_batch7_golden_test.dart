// 批 7 金色图：桌面端（1280×800，dpr 1.0）。
//
// S33 单独验收：NavigationRail + 内容限宽 + 多列网格在桌面宽度下的
// 视觉。广场复用批 3 夹具（固定 now，不随日期漂移）；日程复用
// 批 6 夹具（固定第 9 周；日程视图不截图，避开 _positionToday
// 按当天星期定位的漂移，见批 6 报告 §3.6）。
//
// 首次生成：flutter test test/proto_batch7_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下；只在 Linux 上生成与比对。
// 文字用 FontLoader 加载原型字体 Noto Sans SC + MaterialIcons。

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/schedule/data/models/schedule_models.dart';
import 'package:fingertip_pie/features/schedule/domain/schedule_calendar.dart';
import 'package:fingertip_pie/features/schedule/presentation/pages/schedule_page.dart';
import 'package:fingertip_pie/features/schedule/presentation/providers/schedule_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_registration_preferences.dart';
import 'support/golden_fonts.dart';

void main() {
  final now = DateTime(2026, 10, 25, 12);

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

  void setDesktopCanvas(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  // ---- 广场夹具（批 3 同款） ----

  Activity plazaActivity(String id, String title) => Activity(
    id: id,
    title: title,
    location: '校园活动中心',
    status: 4,
    statusName: '待开始',
    startsAt: now.add(const Duration(days: 2)),
    endsAt: now.add(const Duration(days: 3)),
    enrollBeginAt: now.subtract(const Duration(hours: 1)),
    enrollEndAt: now.add(const Duration(days: 1)),
    canEnroll: true,
    totalNumber: 100,
    applicantsNumber: 40,
  );

  Future<void> pumpPlaza(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activityPageProvider.overrideWith(
            (ref, query) async => ActivityPageResult(
              records: [
                plazaActivity('1', '校园志愿服务活动'),
                plazaActivity('2', '校园运动会开幕式'),
                plazaActivity('3', '校园英语角活动'),
                plazaActivity('4', '校园读书分享会'),
                plazaActivity('5', '校园篮球友谊赛'),
                plazaActivity('6', '校园音乐节'),
              ],
              current: 1,
              pages: 1,
              total: 6,
            ),
          ),
          activityRepositoryProvider.overrideWithValue(_StubRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: ActivityPage(now: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // ---- 日程夹具（批 6 同款，见文件底部 _CompactScheduleFixture） ----

  Future<void> pumpSchedule(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_AuthFixture.new),
          scheduleProvider.overrideWith(_CompactScheduleFixture.new),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: MemoryRegistrationPreferences()),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const SchedulePage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('第9周'));
    await tester.tap(find.text('第9周'));
    await tester.pumpAndSettle();
  }

  goldenTestWidgets('desktop plaza light', (tester) async {
    setDesktopCanvas(tester);
    await pumpPlaza(tester);
    await expectLater(
      find.byType(ActivityPage),
      matchesGoldenFile('goldens/proto_desktop_plaza_light.png'),
    );
  });

  goldenTestWidgets('desktop schedule light', (tester) async {
    setDesktopCanvas(tester);
    await pumpSchedule(tester);
    await expectLater(
      find.byType(SchedulePage),
      matchesGoldenFile('goldens/proto_desktop_schedule_light.png'),
    );
  });
}

class _StubRepo extends ActivityRepository {
  _StubRepo() : super(Dio());

  @override
  Future<ApiResult<ActivityPageResult>> fetchActivityPage({
    required ActivityQuery query,
    int current = 1,
  }) async =>
      ApiResult.success(
        const ActivityPageResult(records: [], current: 1, pages: 1, total: 0),
      );
}

class _CompactScheduleFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => ScheduleData(
    term: const TermInfo(schoolYear: '26/27', term: 1, startDate: '2026-8-31'),
    courses: [
      const SchoolCourse(
        name: '创意写作',
        location: '仁者楼204',
        teacher: '教师',
        classes: '一班,二班',
        x: 1,
        y: 2,
        z: [16, 2, 9],
      ),
      const SchoolCourse(
        name: '跨专业选修课程：校园影像创作与文化研究',
        location: '艺术中心三楼多功能教室',
        teacher: '另一位教师',
        classes: '三班',
        x: 1,
        y: 2,
        z: [9],
      ),
      for (var day = 1; day <= 7; day++)
        for (var slot = 1; slot <= 6; slot++)
          if (day != 1 || slot != 2)
            SchoolCourse(
              name: [
                '高等数学',
                '大学英语',
                '思想道德与法治',
                '计算机科学导论',
                '体育',
                '创新实践',
              ][slot - 1],
              location: '仁者楼${day}0$slot',
              teacher: '教师',
              classes: '一班',
              x: day,
              y: slot,
              z: const [9],
            ),
    ],
    agendas: const [
      UserSchedule(
        id: 42,
        title: '书院读书会',
        location: '丁山书院',
        details: '带上喜欢的一本书',
        x: 3,
        y: 4,
        z: [9, 11],
      ),
    ],
  );
}

class _AuthFixture extends Auth {
  @override
  Future<AuthSession?> build() async => const AuthSession(
    openId: 'open',
    littleOpenId: '',
    jwtToken: 'pro-token',
    password: 'pw',
    courseToken: 'course-token',
  );
}
