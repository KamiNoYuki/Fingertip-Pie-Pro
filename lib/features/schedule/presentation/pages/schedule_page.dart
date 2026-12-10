// 我的日程页（08 `lib/pages/schedule_page.dart` 1:1）。
//
// 学期/当前周/今天按正式学期与真实日期算；统计三项按所选周算（C13）；
// 周条是动态 lastWeek（C12）；写操作不确定（S28）与本地冲突（S29）由
// provider 守卫，文案原样显示在编辑器错误行；活动不进日程（U21）。
// 课表 token 过期时出现“重新登录”（S20）：错误页居中显示提示 +
// 「重新登录」按钮（用户 2026-11-21），数据态在标题下一行单独右对齐——
// 标题行已有切换器，320px/2.0x 下放不下 120px 的按钮（会溢出 82px、
// 标题被压成 0 宽）。
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../shared/widgets/app_navigation.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/schedule_calendar.dart';
import '../providers/schedule_provider.dart';
import '../widgets/schedule_agenda.dart';
import '../widgets/schedule_dialogs.dart';
import '../widgets/schedule_editor.dart';
import '../widgets/schedule_palette.dart';
import '../widgets/schedule_style.dart';
import '../widgets/schedule_week_table.dart';

class SchedulePage extends ConsumerWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(scheduleProvider);
    final session = ref.watch(authProvider).asData?.value;
    final desktop = AppBreakpoints.isDesktop(context);
    final error = schedule.error;
    final courseExpired =
        error is ApiException &&
        ((error.code != null && error.code! >= 401 && error.code! <= 406) ||
            error.statusCode == 401);
    // 课表连接失败（用户 2026-11-21）：课表表格直接隐藏，提示 +
    // 「重新登录」/「重试」居中显示在标题行下方的剩余空间里。
    // 连接失败 = token 过期（401）或未连接（无 courseToken）时给「重新登录」，
    // 其余失败（网络等）给「重试」；失败前如有旧数据也不保留表格。
    final needsRelogin = courseExpired || session?.courseToken == null;
    final body = schedule.when(
      skipLoadingOnRefresh: true,
      loading: () => const AppLoading(),
      error: (error, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 标题行只显示标题；「重新登录」移到下方居中块里，不再进标题行。
          const _ScheduleTitleRow(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: AppErrorState(
                    title: '课表暂时无法显示',
                    message: error is ApiException
                        ? error.message
                        : '请检查网络后刷新课表。',
                    onRetry: needsRelogin
                        ? () => _performRelogin(ref, context)
                        : () => ref.read(scheduleProvider.notifier).refresh(),
                    retryLabel: needsRelogin ? '重新登录' : '重试',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      data: (data) => _ScheduleBody(
        key: ObjectKey(session),
        data: data,
        session: session,
        courseExpired: courseExpired,
      ),
    );
    return Scaffold(
      bottomNavigationBar:
          desktop || AppNavigationScope.isProvidedByShell(context)
          ? null
          : const AppNavigation(selectedIndex: 1),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (desktop) ...[
              const DesktopNavigation(selectedIndex: 1),
              const VerticalDivider(width: 1),
            ],
            // Keep the timetable state mounted when the window crosses the breakpoint.
            Expanded(key: const ValueKey('schedule-layout-body'), child: body),
          ],
        ),
      ),
    );
  }
}

class _ScheduleBody extends ConsumerStatefulWidget {
  const _ScheduleBody({
    super.key,
    required this.data,
    required this.session,
    required this.courseExpired,
  });
  final ScheduleData data;
  final AuthSession? session;
  final bool courseExpired;

  @override
  ConsumerState<_ScheduleBody> createState() => _ScheduleBodyState();
}

class _ScheduleBodyState extends ConsumerState<_ScheduleBody> {
  final _scrollController = ScrollController();
  final _weekStripController = ScrollController();
  final _weekKeys = <int, GlobalKey>{};
  final _dayKeys = {for (var d = 1; d <= 7; d++) d: GlobalKey()};
  int? _positionedWeek;
  late int _week = ScheduleCalendar.weekAt(
    widget.data.term,
    DateTime.now(),
  ).clamp(1, widget.data.lastWeek);
  int _day = DateTime.now().weekday;
  bool _daily = false;
  late PageController _weekPager = _newWeekPager();
  late SchedulePalette _palette = SchedulePalette(widget.data);

  PageController _newWeekPager() =>
      PageController(initialPage: _week - 1, keepPage: false);

  @override
  void dispose() {
    _scrollController.dispose();
    _weekStripController.dispose();
    _weekPager.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _ScheduleBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _palette = SchedulePalette(widget.data);
    }
    final previousWeek = _week;
    if (oldWidget.data.term != widget.data.term) {
      _week = ScheduleCalendar.weekAt(
        widget.data.term,
        DateTime.now(),
      ).clamp(1, widget.data.lastWeek);
    } else {
      _week = _week.clamp(1, widget.data.lastWeek);
    }
    if (_week != previousWeek) _afterRender(_showSelectedPage);
  }

  void _centerWeekButton() {
    if (!_daily &&
        _weekPager.hasClients &&
        _weekPager.position.isScrollingNotifier.value) {
      return;
    }
    final key = _weekKeys[_week];
    if (key?.currentContext == null) return;
    _positionedWeek = _week;
    Scrollable.ensureVisible(
      key!.currentContext!,
      alignment: 0.5,
      duration: Duration.zero,
    );
  }

  void _positionToday() {
    if (!_daily) return;
    // 11 `schedule.js`：切到日程视图时所选周不是当前周，不跨周定位今天。
    if (_week != ScheduleCalendar.weekAt(widget.data.term, DateTime.now())) {
      return;
    }
    final key = _dayKeys[DateTime.now().weekday];
    if (key?.currentContext == null) return;
    Scrollable.ensureVisible(
      key!.currentContext!,
      alignment: 0.0,
      duration: Duration.zero,
    );
  }

  void _afterRender(void Function() action) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) action();
    });
  }

  void _selectWeek(int week, {bool fromSwipe = false}) {
    if (_week == week) return;
    setState(() => _week = week);
    if (_daily) {
      _jumpToTop();
    } else if (!fromSwipe) {
      _showSelectedPage();
    }
  }

  void _showSelectedPage() {
    if (!_daily && _weekPager.hasClients) _weekPager.jumpToPage(_week - 1);
  }

  void _setMode(bool daily) {
    if (_daily == daily) return;
    setState(() {
      _daily = daily;
      if (!daily) {
        _weekPager.dispose();
        _weekPager = _newWeekPager();
      }
    });
    _jumpToTop();
    if (daily) _afterRender(_positionToday);
  }

  void _goToCurrentWeek() {
    _selectWeek(ScheduleCalendar.weekAt(widget.data.term, DateTime.now()));
    setState(() => _day = DateTime.now().weekday);
    if (_daily) _afterRender(_positionToday);
  }

  // 回到列表顶部：切视图时会换掉里面的滚动件（ListView ↔
  // SingleChildScrollView），控制器在下一帧才挂到新滚动件上，
  // 同步 jumpTo 会因未挂载抛错，推迟到帧后并判 hasClients。
  void _jumpToTop() {
    _afterRender(() {
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    });
  }

  Future<void> _editor({int? day, int? slot, ScheduleEntry? entry}) async {
    await showScheduleEditor(
      context,
      week: _week,
      lastWeek: widget.data.lastWeek,
      day: day ?? _day,
      slot: slot ?? 1,
      initial: entry?.agenda,
    );
  }

  Future<void> _detail(ScheduleEntry entry, SchedulePalette palette) async {
    await showScheduleDetail(
      context,
      entry,
      palette,
      onEdit: () => _editor(entry: entry),
      onDelete: () async {
        try {
          await ref.read(scheduleProvider.notifier).delete(entry.agenda!);
          return null;
        } on ApiException catch (error) {
          return error.message;
        } catch (_) {
          return '删除失败，请稍后重试。';
        }
      },
    );
  }

  Future<void> _cell(
    int week,
    int day,
    int slot,
    SchedulePalette palette,
  ) async {
    final entries = widget.data
        .inWeek(week)
        .where((e) => e.x == day && e.y == slot)
        .toList();
    if (entries.isEmpty) return;
    await showScheduleCellDialog(
      context,
      entries,
      palette,
      onEntry: (entry) => _detail(entry, palette),
    );
  }

  Future<void> _relogin() => _performRelogin(ref, context);

  @override
  Widget build(BuildContext context) {
    if (_positionedWeek != _week) {
      _afterRender(_centerWeekButton);
    }
    final tokens = context.protoTokens;
    final data = widget.data;
    final palette = _palette;
    final entries = data.inWeek(_week);
    final courses = entries.where((entry) => entry.agenda == null).toList();
    final agendas = entries.length - courses.length;
    final courseDays = courses.map((entry) => entry.x).toSet().length;
    final current = ScheduleCalendar.weekAt(data.term, DateTime.now());
    final actualWeek = current >= 1 && current <= data.lastWeek;
    final showRelogin =
        widget.session != null &&
        (widget.courseExpired || widget.session!.courseToken == null);
    // 日程列表独立滚动（用户 2026-11-20）：标题/摘要/视图切换/周条
    // 固定在顶，只有下面的课表/日程列表自己滚；以前是整个
    // CustomScrollView 一起滚，向下滚会把头部全部带走。
    // 提示从内容上方展开。周表按原视口计算行高，下拉时整张表随之移动。
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTitle(tokens),
        // 重新登录（S20）不在标题行里：标题行已有切换器 242px，
        // 320px/2.0x 下再加 120px 的「重新登录」会溢出 82px、标题
        // 被压成 0 宽。改放标题下一行、右对齐，按钮样式不变。
        if (showRelogin) _buildReloginRow(tokens),
        _buildSummary(tokens, courses.length, agendas, courseDays),
        _buildWeeks(tokens, actualWeek, current),
        if (!actualWeek)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              '当前日期不在此课表的教学周范围内，可选择周次查看。',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                color: tokens.scheduleAgendaLabel,
              ),
            ),
          ),
        Expanded(
          child: _daily
              ? AppPullRefresh(
                  onRefresh: () =>
                      ref.read(scheduleProvider.notifier).refresh(),
                  child: ListView(
                    key: const ValueKey('schedule-content-scroll'),
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(13, 4, 13, 12),
                    children: [
                      ScheduleAgenda(
                        data: data,
                        week: _week,
                        palette: palette,
                        dayKeys: _dayKeys,
                        onEntry: (entry) => _detail(entry, palette),
                      ),
                    ],
                  ),
                )
              : NotificationListener<ScrollEndNotification>(
                  onNotification: (notification) {
                    if (notification.depth == 0 &&
                        notification.metrics.axis == Axis.horizontal &&
                        _positionedWeek != _week) {
                      _afterRender(_centerWeekButton);
                    }
                    return false;
                  },
                  child: PageView.builder(
                    controller: _weekPager,
                    itemCount: data.lastWeek,
                    scrollBehavior: ScrollConfiguration.of(context).copyWith(
                      dragDevices: {
                        ...ScrollConfiguration.of(context).dragDevices,
                        PointerDeviceKind.mouse,
                      },
                    ),
                    onPageChanged: (index) =>
                        _selectWeek(index + 1, fromSwipe: true),
                    itemBuilder: (context, index) => LayoutBuilder(
                      builder: (context, constraints) {
                        const padding = EdgeInsets.fromLTRB(13, 4, 13, 12);
                        return AppPullRefresh(
                          onRefresh: () =>
                              ref.read(scheduleProvider.notifier).refresh(),
                          child: SingleChildScrollView(
                            key: const ValueKey('schedule-content-scroll'),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: padding,
                            child: ScheduleWeekTable(
                              data: data,
                              week: index + 1,
                              minimumHeight:
                                  (constraints.maxHeight - padding.vertical)
                                      .clamp(0.0, double.infinity),
                              palette: palette,
                              onEntry: (entry) => _detail(entry, palette),
                              onEmpty: (day, slot) =>
                                  _editor(day: day, slot: slot),
                              onCell: (day, slot) =>
                                  _cell(index + 1, day, slot, palette),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildTitle(ProtoTokens tokens) {
    // 数据态标题行只放标题 + 切换器/添加按钮；「重新登录」在
    // _buildReloginRow 单独一行（见 build 里的注释）。
    return _ScheduleTitleRow(controls: _buildTitleControls(tokens));
  }

  /// S20「重新登录」入口：数据态下单独一行、右对齐，样式与原标题行
  /// 按钮一致（金色、13px、w700）。只在课表 token 过期或未连接时出现。
  Widget _buildReloginRow(ProtoTokens tokens) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: _relogin,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              '重新登录',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: tokens.gold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(
    ProtoTokens tokens,
    int courseCount,
    int agendaCount,
    int dayCount,
  ) {
    final data = widget.data;
    final current = ScheduleCalendar.weekAt(data.term, DateTime.now());
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 11),
      child: Row(
        children: [
          Expanded(
            flex: 145,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 4,
                  height: 18,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: tokens.gold,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${data.term.schoolYear} 学年',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '第${data.term.term}学期${data.teachingWeeks != null ? '·共 ${data.teachingWeeks} 周' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 10,
                          color: tokens.scheduleTermSmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            flex: 195,
            child: Row(
              children: [
                _Stat(
                  value: '$courseCount',
                  // C13：统计按所选周算；所选周不是本周时标签如实写“所选周课程”。
                  label: _week == current ? '本周课程' : '所选周课程',
                  first: true,
                ),
                _Stat(value: '$agendaCount', label: '个人日程'),
                _Stat(value: '$dayCount', label: '有课天数'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 标题行右侧控件（用户 2026-11-20 决定）：周课表/日程切换器 +
  /// 添加日程按钮移到标题行最右侧，从左往右依次是切换器、添加按钮，
  /// 两者挨在一起、中间留 8px 间距；原来独占一行的 controls 行删掉，
  /// 腾出的高度给课表列表。错误页不传 controls，只显示标题。
  Widget _buildTitleControls(ProtoTokens tokens) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: tokens.scheduleSegmentFill,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SegmentButton(
                key: const ValueKey('schedule-week-tab'),
                label: '周课表',
                active: !_daily,
                onTap: () => _setMode(false),
              ),
              _SegmentButton(
                key: const ValueKey('schedule-agenda-tab'),
                label: '日程',
                active: _daily,
                onTap: () => _setMode(true),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: ScheduleMetrics.addSize,
          height: ScheduleMetrics.addSize,
          child: OutlinedButton(
            key: const ValueKey('schedule-add'),
            onPressed: () => _editor(day: _day, slot: 1),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              side: BorderSide(color: tokens.scheduleAddBorder),
              shape: const CircleBorder(),
              foregroundColor: tokens.scheduleAddText,
            ),
            child: ProtoIcon('plus', size: 20, color: tokens.scheduleAddText),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeks(ProtoTokens tokens, bool actualWeek, int current) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 9, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: ScheduleMetrics.weekButtonHeight,
              // 周条只有 lastWeek 个小按钮：用 Row + SingleChildScrollView
              // 全量建出，不用 ListView 的懒加载——否则首帧未建出的
              // 目标按钮 key.currentContext 为 null，_centerWeekButton
              // 直接 return、首次打开永远不居中（08 同款做法）。
              child: SingleChildScrollView(
                controller: _weekStripController,
                scrollDirection: Axis.horizontal,
                child: ListenableBuilder(
                  listenable: _weekPager,
                  builder: (context, child) {
                    final page =
                        !_daily &&
                            _weekPager.hasClients &&
                            _weekPager.position.hasContentDimensions
                        ? _weekPager.page
                        : null;
                    final visibleWeek = page == null
                        ? _week.toDouble()
                        : page + 1;
                    return Row(
                      children: [
                        for (var w = 1; w <= widget.data.lastWeek; w++)
                          Padding(
                            padding: EdgeInsets.only(
                              right: w == widget.data.lastWeek ? 0 : 3,
                            ),
                            child: _WeekButton(
                              key: _weekKeys.putIfAbsent(w, GlobalKey.new),
                              week: w,
                              selection: (1.0 - (visibleWeek - w).abs()).clamp(
                                0.0,
                                1.0,
                              ),
                              onTap: () => _selectWeek(w),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          if (actualWeek) ...[
            const SizedBox(width: 8),
            SizedBox(
              height: ScheduleMetrics.weekButtonHeight,
              child: OutlinedButton(
                key: const ValueKey('schedule-return-current'),
                onPressed: _goToCurrentWeek,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  side: BorderSide(color: tokens.scheduleTodayBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  foregroundColor: tokens.scheduleTodayText,
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontFamily: ProtoTokens.fontFamily,
                  ),
                ),
                child: const Text('本周'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.first = false});
  final String value;
  final String label;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          border: first
              ? null
              : Border(left: BorderSide(color: tokens.scheduleStatBorder)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: first ? tokens.scheduleStatFirst : tokens.ink,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 10,
                color: tokens.scheduleStatLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Material(
      color: active ? tokens.scheduleSegmentActiveFill : Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w400,
              color: active
                  ? tokens.scheduleSegmentActiveText
                  : tokens.scheduleSegmentText,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekButton extends StatelessWidget {
  const _WeekButton({
    super.key,
    required this.week,
    required this.selection,
    required this.onTap,
  });
  final int week;
  final double selection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Material(
      color: tokens.scheduleWeekActiveFill.withValues(
        alpha: tokens.scheduleWeekActiveFill.a * selection,
      ),
      animationDuration: Duration.zero,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: ScheduleMetrics.weekButtonHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 9),
          alignment: Alignment.center,
          child: Text(
            '第$week周',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.lerp(
                FontWeight.w400,
                FontWeight.w700,
                selection,
              ),
              color: Color.lerp(
                tokens.scheduleWeekText,
                tokens.scheduleWeekActiveText,
                selection,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// S20：课表 token 过期时退出当前会话，失败时提示而不崩溃。
Future<void> _performRelogin(WidgetRef ref, BuildContext context) async {
  try {
    await ref.read(authProvider.notifier).logout();
  } on ApiException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

/// 08 日程页标题行（「我的日程」+ 数据态右侧控件）。
/// 数据态与错误态共用：旧 AppBar 在任何状态下都可见，新页无 AppBar，
/// 标题行须同时出现在 `_ScheduleBody` 与课表加载失败的错误页里。
/// 用户 2026-11-20 决定：数据态时标题行最右侧放周课表/日程切换器 +
/// 添加日程按钮（从左往右，中间 8px 间距），原来独占一行的 controls
/// 行删掉、腾高度给课表列表；错误页不传 `controls`，只显示标题。
/// 用户 2026-11-21 决定：错误页的「重新登录」改放下方居中块里，不再进
/// 标题行；数据态的「重新登录」仍在标题下一行单独右对齐（`_buildReloginRow`）。
class _ScheduleTitleRow extends StatelessWidget {
  const _ScheduleTitleRow({this.controls});

  /// 数据态标题行右侧控件（周课表/日程切换器 + 添加日程按钮）；
  /// 错误页为 null，只显示标题。
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: SizedBox(
        height: 39,
        child: Row(
          children: [
            // 批 7：320px + 2.0 倍字号且 S20「重新登录」出现时，
            // 标题与按钮合计超宽 8.8px。标题包 Flexible + scaleDown：
            // 1.0 倍字号下不缩放、外观不变；大字号下等比缩小让位。
            // 用户 2026-11-20 把切换器 + 添加按钮移进标题行后，
            // Flexible（loose）+ Spacer 两路 flex 在 320px/2.0x 下
            // 各分到 0 宽、标题被缩成 0×0 且 Row 溢出 82px；
            // 改成单个 Expanded（tight）包 FittedBox：标题独占全部
            // 剩余宽度（320px/2.0x 时约 38px），控件自然顶到最右，
            // Spacer 不再需要。
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '我的日程',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                    height: 39 / 17,
                    letterSpacing: 0.01 * 17,
                  ),
                ),
              ),
            ),
            // 标题行右侧控件（周课表/日程切换器 + 添加日程按钮）：
            // 数据态才有，错误页不传。
            if (controls case final Widget controls) controls,
          ],
        ),
      ),
    );
  }
}
