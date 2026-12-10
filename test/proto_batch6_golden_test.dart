// 批 6 金色图：周表（浅/深）、日程（浅）、编辑器（浅）、课程详情（浅）。
//
// 首次生成：flutter test test/proto_batch6_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下；只在 Linux 上生成与比对。
// 文字用 FontLoader 加载原型字体 Noto Sans SC（08 同款做法）+ MaterialIcons。
// 画布 428×926、dpr 2.0（08 金色图写法）。
// 夹具周次固定为第 9 周（今天是第 12 周，不在第 9 周内，
// 故无“今天”高亮/标记）；编辑器从固定空格 (2,3)
// 打开（星期二第 3 节），不依赖当天是周几。
// 注意：日程图须在截图前把周一组头滚到顶部固定落点——
// 切日程后 _positionToday 会按当天星期定位，落点随星期/时区漂移。

import 'package:fingertip_pie/app/theme/app_theme.dart';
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

const _term = TermInfo(schoolYear: '26/27', term: 1, startDate: '2026-8-31');
const _session = AuthSession(
  openId: 'open',
  littleOpenId: '',
  jwtToken: 'pro-token',
  password: 'pw',
  courseToken: 'course-token',
);
const _agenda = UserSchedule(
  id: 42,
  title: '书院读书会',
  location: '丁山书院',
  details: '带上喜欢的一本书',
  x: 3,
  y: 4,
  z: [9, 11],
);

ScheduleData fixture() => ScheduleData(
  term: _term,
  courses: const [
    SchoolCourse(
      name: '创意写作',
      location: '仁者楼204',
      teacher: '教师',
      classes: '一班,二班',
      x: 1,
      y: 2,
      z: [16, 2, 9],
    ),
    SchoolCourse(
      name: '跨专业选修课程：校园影像创作与文化研究',
      location: '艺术中心三楼多功能教室',
      teacher: '另一位教师',
      classes: '三班',
      x: 1,
      y: 2,
      z: [9],
    ),
  ],
  agendas: const [_agenda],
);

ScheduleData compactFixture() => ScheduleData(
  term: _term,
  courses: [
    ...fixture().courses,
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
  agendas: const [_agenda],
);

class _ScheduleFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => fixture();
}

class _CompactFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => compactFixture();
}

class _AuthFixture extends Auth {
  @override
  Future<AuthSession?> build() async => _session;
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

  Future<void> mount(
    WidgetTester tester, {
    ThemeMode mode = ThemeMode.light,
    required ScheduleNotifier Function() factory,
  }) async {
    setCanvas(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_AuthFixture.new),
          scheduleProvider.overrideWith(factory),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: MemoryRegistrationPreferences()),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const SchedulePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> selectWeek9(WidgetTester tester) async {
    await tester.ensureVisible(find.text('第9周'));
    await tester.tap(find.text('第9周'));
    await tester.pumpAndSettle();
  }

  goldenTestWidgets('schedule week light', (tester) async {
    await mount(tester, factory: _CompactFixture.new);
    await selectWeek9(tester);
    await expectLater(
      find.byType(SchedulePage),
      matchesGoldenFile('goldens/proto_schedule_week_light.png'),
    );
  });

  goldenTestWidgets('schedule week dark', (tester) async {
    await mount(tester, mode: ThemeMode.dark, factory: _CompactFixture.new);
    await selectWeek9(tester);
    await expectLater(
      find.byType(SchedulePage),
      matchesGoldenFile('goldens/proto_schedule_week_dark.png'),
    );
  });

  goldenTestWidgets('schedule daily light', (tester) async {
    await mount(tester, factory: _CompactFixture.new);
    await selectWeek9(tester);
    await tester.tap(find.byKey(const ValueKey('schedule-agenda-tab')));
    await tester.pumpAndSettle();
    // 固定滚动锚点：切到日程后页面会按当天星期定位（_positionToday，
    // DateTime.now().weekday），金色图会随星期/时区漂移（UTC 周四与
    // Asia/Shanghai 周五落点差一天，0.24% 像素差）。截图前把周一
    // 组头滚到顶部，落点与星期/时区无关；定位行为本身不由金色图覆盖。
    await tester.ensureVisible(find.text('周一 10月26日'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(SchedulePage),
      matchesGoldenFile('goldens/proto_schedule_daily_light.png'),
    );
  });

  goldenTestWidgets('schedule editor light', (tester) async {
    await mount(tester, factory: _ScheduleFixture.new);
    // 固定空格 (2,3)：星期二第 3 节，不依赖当天是周几。
    await tester.ensureVisible(find.byKey(const ValueKey('schedule-cell-2-3')));
    await tester.tap(find.byKey(const ValueKey('schedule-cell-2-3')));
    // 编辑器标题栏 autofocus 光标会一直闪烁，pumpAndSettle 永远等不到；
    // 用有界 pump，等弹窗进场动画走完即可。
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(Dialog),
      matchesGoldenFile('goldens/proto_schedule_editor_light.png'),
    );
  });

  goldenTestWidgets('schedule detail light', (tester) async {
    await mount(tester, factory: _ScheduleFixture.new);
    await selectWeek9(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('schedule-cell-1-2')));
    await tester.tap(find.byKey(const ValueKey('schedule-cell-1-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('创意写作'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Dialog),
      matchesGoldenFile('goldens/proto_schedule_detail_light.png'),
    );
  });
}
