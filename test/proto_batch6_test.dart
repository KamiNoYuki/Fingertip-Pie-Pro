// 批 6 测试：日程 1:1 重建（C12/C13/S20/S28/S29）。
//
// 夹具复用 schedule_feature_test.dart 的模式（_term/_session/_agenda、
// fixture/compactFixture），本文件自含，不跨文件 import 私有夹具。
import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/schedule/data/models/schedule_models.dart';
import 'package:fingertip_pie/features/schedule/data/repositories/schedule_repository.dart';
import 'package:fingertip_pie/features/schedule/domain/schedule_calendar.dart';
import 'package:fingertip_pie/features/schedule/presentation/pages/schedule_page.dart';
import 'package:fingertip_pie/features/schedule/presentation/providers/schedule_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_registration_preferences.dart';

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

ScheduleData fixture({bool empty = false}) => ScheduleData(
  term: _term,
  courses: empty
      ? []
      : const [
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
  agendas: empty ? [] : const [_agenda],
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

/// S20：记录退出调用，不走真实登出网络请求。
class _LogoutTrackingAuth extends _AuthFixture {
  static bool loggedOut = false;
  @override
  Future<void> logout() async {
    loggedOut = true;
    state = const AsyncData(null);
  }
}

/// S20：课表加载以 401 失败 → courseExpired。
class _ExpiredFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async =>
      throw const ApiException('登录已过期', code: 401);
}

/// S20：课表未连接——会话无 courseToken，加载报未连接。
class _NoTokenFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => throw const ApiException(
    '请退出后使用 OpenId 和智慧移通登录密码登录，以连接课表。',
  );
}

/// 课表加载因网络失败（无 401、无缺 token）→ 给「重试」不给「重新登录」。
class _NetworkErrorFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async =>
      throw const ApiException('连接超时');
}

/// S20：无 courseToken 的会话 + 记录退出调用。
class _NoCourseTokenLogoutAuth extends Auth {
  static bool loggedOut = false;
  @override
  Future<AuthSession?> build() async => const AuthSession(
    openId: 'open',
    littleOpenId: '',
    jwtToken: 'pro-token',
    password: 'pw',
  );
  @override
  Future<void> logout() async {
    loggedOut = true;
    state = const AsyncData(null);
  }
}

class _RepositoryFixture extends ScheduleRepository {
  _RepositoryFixture() : super(Dio());
  final agendas = [_agenda];
  int loads = 0, writes = 0;
  bool failWrite = false;
  @override
  Future<ScheduleData> load(String token) async {
    loads++;
    return ScheduleData(
      term: _term,
      courses: fixture().courses,
      agendas: List.of(agendas),
    );
  }

  @override
  Future<void> save(
    String token,
    UserSchedule item, {
    required bool creating,
  }) async {
    writes++;
    if (failWrite) throw const ApiException('连接超时');
    if (creating) {
      agendas.add(item.copyWith(id: 43));
    } else {
      agendas[agendas.indexWhere((agenda) => agenda.id == item.id)] = item;
    }
  }

  @override
  Future<void> delete(String token, int id) async {
    agendas.removeWhere((agenda) => agenda.id == id);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> mount(
    WidgetTester tester, {
    ThemeMode mode = ThemeMode.light,
    ScheduleNotifier Function()? factory,
    ScheduleRepository? repo,
    Auth Function()? authFactory,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(authFactory ?? _AuthFixture.new),
          if (factory != null) scheduleProvider.overrideWith(factory),
          if (repo != null) scheduleRepositoryProvider.overrideWithValue(repo),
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// 在编辑器弹窗内找文本（页面背后的周条有同名按钮，须限定在 Dialog 内）。
  Finder inDialog(String text) =>
      find.descendant(of: find.byType(Dialog), matching: find.text(text));

  Future<void> openEditor(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('schedule-add')));
    await tester.pumpAndSettle();
    expect(find.text('添加日程'), findsOneWidget);
  }

  testWidgets(
    '1-19: daily view does not jump to today outside the current week',
    (tester) async {
      // 11 `schedule.js`：切到日程视图时所选周不是当前周，不跨周定位今天。
      // 夹具今天是第 12 周；选一个非当前周后切日程，周一组头仍应在顶部
      //（无守卫时会滚到周五组，周一不在树上）。
      final current = ScheduleCalendar.weekAt(_term, DateTime.now());
      final other = current == 9 ? 8 : 9;
      final monday = ScheduleCalendar.dateAt(_term, other, 1);
      await mount(tester, factory: _CompactFixture.new);
      await tester.ensureVisible(find.text('第$other周'));
      await tester.tap(find.text('第$other周'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('schedule-agenda-tab')));
      await tester.pumpAndSettle();
      expect(find.text('周一 ${monday.month}月${monday.day}日'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('C12: week strip follows teachingWeeks, not the fixed 20', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, factory: _CompactFixture.new);
    await tester.pumpAndSettle();
    // 紧凑夹具 teachingWeeks=16：周条到第 16 周，没有 17/20 周。
    expect(find.text('第16周'), findsOneWidget);
    expect(find.text('第17周'), findsNothing);
    expect(find.text('第20周'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('C13: stats follow the selected week', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, factory: _CompactFixture.new);
    await tester.pumpAndSettle();
    // 今天是第 12 周，紧凑夹具第 12 周 0 课 0 日程 0 天。
    expect(find.text('0'), findsNWidgets(3));
    expect(find.text('本周课程'), findsOneWidget);
    await tester.ensureVisible(find.text('第9周'));
    await tester.tap(find.text('第9周'));
    await tester.pumpAndSettle();
    // 第 9 周：43 门课、1 个个人日程、7 个有课天；标签如实写“所选周课程”。
    expect(find.text('43'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('所选周课程'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('S20: expired course token keeps a re-login entry', (
    tester,
  ) async {
    _LogoutTrackingAuth.loggedOut = false;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(
      tester,
      factory: _ExpiredFixture.new,
      authFactory: _LogoutTrackingAuth.new,
    );
    await tester.pumpAndSettle();
    // 401 错误页（用户 2026-11-21）：课表表格隐藏，提示 +「重新登录」
    // 居中显示在标题行下方的剩余空间里；「重试」不再出现。
    expect(find.text('我的日程'), findsOneWidget);
    expect(find.text('课表暂时无法显示'), findsOneWidget);
    expect(find.text('登录已过期'), findsOneWidget);
    expect(find.text('重新登录'), findsOneWidget);
    expect(find.text('重试'), findsNothing);
    // 「重新登录」不在标题行里：按钮顶部须在标题底部 100px 以下，
    // 且落在屏幕中段（居中块内），不是顶在标题行下方。
    final titleBottom = tester.getBottomLeft(find.text('我的日程')).dy;
    final reloginCenter = tester.getCenter(find.text('重新登录'));
    expect(reloginCenter.dy, greaterThan(titleBottom + 100));
    expect(reloginCenter.dy, greaterThan(300));
    expect(reloginCenter.dy, lessThan(650));
    await tester.tap(find.text('重新登录'));
    await tester.pumpAndSettle();
    expect(_LogoutTrackingAuth.loggedOut, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('S20: unconnected timetable shows centered re-login, no retry', (
    tester,
  ) async {
    _NoCourseTokenLogoutAuth.loggedOut = false;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(
      tester,
      factory: _NoTokenFixture.new,
      authFactory: _NoCourseTokenLogoutAuth.new,
    );
    await tester.pumpAndSettle();
    // 未连接（无 courseToken）同样是连接失败：居中给「重新登录」，不给「重试」。
    expect(find.text('我的日程'), findsOneWidget);
    expect(find.text('课表暂时无法显示'), findsOneWidget);
    expect(
      find.text('请退出后使用 OpenId 和智慧移通登录密码登录，以连接课表。'),
      findsOneWidget,
    );
    expect(find.text('重新登录'), findsOneWidget);
    expect(find.text('重试'), findsNothing);
    await tester.tap(find.text('重新登录'));
    await tester.pumpAndSettle();
    expect(_NoCourseTokenLogoutAuth.loggedOut, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('schedule network error shows retry, no re-login', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, factory: _NetworkErrorFixture.new);
    await tester.pumpAndSettle();
    // 网络失败（token 在）：居中给「重试」，不给「重新登录」。
    expect(find.text('我的日程'), findsOneWidget);
    expect(find.text('课表暂时无法显示'), findsOneWidget);
    expect(find.text('连接超时'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('重新登录'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('C12 editor: week chips span 1..lastWeek with presets', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, factory: _ScheduleFixture.new);
    await tester.pumpAndSettle();
    await openEditor(tester);
    // 周 chip 只显示数字（08 同款）；范围 1..lastWeek=16，没有 20。
    expect(inDialog('16'), findsOneWidget);
    expect(inDialog('20'), findsNothing);
    // 新建默认预选当前周（08 同款：新建 _weeks={当前周}），不是空选。
    expect(find.text('已选 1 周'), findsOneWidget);
    await tester.tap(find.text('单周'));
    await tester.pump();
    expect(find.text('已选 8 周'), findsOneWidget);
    await tester.tap(find.text('全选'));
    await tester.pump();
    expect(find.text('已选 16 周'), findsOneWidget);
    await tester.tap(find.text('清空'));
    await tester.pump();
    expect(find.text('已选 0 周'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor validation messages follow the prototype wording', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, factory: _ScheduleFixture.new);
    await tester.pumpAndSettle();
    await openEditor(tester);
    await tester.tap(find.byKey(const Key('scheduleSaveButton')));
    await tester.pump();
    expect(find.text('请填写日程标题'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('scheduleTitleField')), '新日程');
    // 新建默认预选当前周；先「清空」才能走到“未选周”校验。
    await tester.tap(find.text('清空'));
    await tester.pump();
    expect(find.text('已选 0 周'), findsOneWidget);
    await tester.tap(find.byKey(const Key('scheduleSaveButton')));
    await tester.pump();
    expect(find.text('请至少选择一个教学周'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('S29: local conflict is rejected without a write', (
    tester,
  ) async {
    final repo = _RepositoryFixture();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    // 真实 provider + 可计数仓库：冲突须在调仓库前被拒。
    await mount(tester, repo: repo);
    await tester.pumpAndSettle();
    await openEditor(tester);
    await tester.enterText(find.byKey(const Key('scheduleTitleField')), '冲突测试');
    // + 按钮新建默认当天当节；当天标签随运行机器的本地时钟而变（UTC 与北京
    // 时区差一天），用同一时钟算出，不写死星期几。
    final todayLabel = ScheduleCalendar.weekdays[DateTime.now().weekday - 1];
    await tester.tap(inDialog(todayLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('周三').last);
    await tester.pumpAndSettle();
    await tester.tap(inDialog('第1–2节'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('第7–8节'));
    await tester.pumpAndSettle();
    await tester.tap(inDialog('9'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('scheduleSaveButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('该时段已有自定义日程'), findsOneWidget);
    expect(repo.writes, 0);
    expect(find.text('添加日程'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'S28: uncertain write keeps the editor open and blocks resubmit',
    (tester) async {
      final repo = _RepositoryFixture()..failWrite = true;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await mount(tester, repo: repo);
      await tester.pumpAndSettle();
      await openEditor(tester);
      await tester.enterText(
        find.byKey(const Key('scheduleTitleField')),
        '不确定测试',
      );
      await tester.tap(inDialog('9'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('scheduleSaveButton')));
      await tester.pumpAndSettle();
      expect(find.textContaining('操作可能已生效'), findsOneWidget);
      expect(find.text('添加日程'), findsOneWidget);
      expect(repo.writes, 1);
      await tester.tap(find.byKey(const Key('scheduleSaveButton')));
      await tester.pumpAndSettle();
      expect(find.textContaining('上次操作结果未明'), findsOneWidget);
      expect(repo.writes, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('detail dialogs: course ends with 知道了, personal offers edit', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, factory: _ScheduleFixture.new);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('第9周'));
    await tester.tap(find.text('第9周'));
    await tester.pumpAndSettle();
    // 多项格 → 详情：课程底部是“知道了”。
    await tester.ensureVisible(find.byKey(const ValueKey('schedule-cell-1-2')));
    await tester.tap(find.byKey(const ValueKey('schedule-cell-1-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('创意写作'));
    await tester.pumpAndSettle();
    expect(find.text('仁者楼204'), findsWidgets);
    expect(find.text('知道了'), findsOneWidget);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    expect(find.text('知道了'), findsNothing);
    // 单项格 → 详情直达：个人日程底部是删除 + 编辑。
    await tester.ensureVisible(find.byKey(const ValueKey('schedule-cell-3-4')));
    await tester.tap(find.byKey(const ValueKey('schedule-cell-3-4')));
    await tester.pumpAndSettle();
    expect(find.text('书院读书会'), findsWidgets);
    expect(find.text('丁山书院'), findsWidgets);
    expect(find.text('删除日程'), findsOneWidget);
    expect(find.text('编辑日程'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark mode renders the week table without exceptions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, mode: ThemeMode.dark, factory: _CompactFixture.new);
    await tester.pumpAndSettle();
    expect(find.text('我的日程'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing a long agenda title expands its row before deletion', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final repo = _RepositoryFixture();
    await mount(tester, repo: repo);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('第9周'));
    await tester.tap(find.text('第9周'));
    await tester.pumpAndSettle();

    final cell = find.byKey(const ValueKey('schedule-cell-2-1'));
    final title = find.byKey(const Key('scheduleTitleField'));
    final save = find.byKey(const Key('scheduleSaveButton'));
    await tester.tap(cell);
    await tester.pumpAndSettle();
    await tester.enterText(title, '新日程');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'adding');
    expect(repo.agendas.last.title, '新日程');
    final beforeEdit = tester.getSize(cell).height;

    await tester.tap(cell);
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑日程'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'opening the editor');
    const editedTitle = '编辑后的日程';
    await tester.enterText(title, editedTitle);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'editing');
    expect(repo.agendas.last.title, editedTitle);
    final resized = tester.getRect(cell);
    final location = find.descendant(
      of: cell,
      matching: find.text('未填写地点'),
    );
    expect(resized.height, greaterThan(beforeEdit));
    expect(tester.getBottomLeft(location).dy, lessThan(resized.bottom));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('schedule-cell-2-2'))).dy,
      greaterThan(resized.bottom),
    );

    await tester.tap(cell);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除日程'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'canceling deletion');
    expect(find.text('编辑日程'), findsOneWidget);
    expect(repo.agendas, hasLength(2));
    await tester.tap(find.text('删除日程'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(repo.agendas, [_agenda]);
    expect(find.text(editedTitle), findsNothing);
    expect(tester.getSize(cell).height, lessThan(resized.height));
    expect(tester.takeException(), isNull);
  });
}
