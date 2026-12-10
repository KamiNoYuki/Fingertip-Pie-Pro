// 活动广场（08 `pages/plaza_page.dart` 1:1 移植）。
//
// 结构：顶栏（「活动广场」+ 预报名队列 pill）/ 搜索框 /
// 工具栏（筛选/排序菜单）/ 列表；三点指示器（G1）以
// SideIndicatorOverlay 盖在整页上；下拉刷新走 AppPullRefresh。
// 业务层（两级分页、智能排序、报名筛选、队列计数）沿用正式项目原实现，
// 只换视觉与交互容器；AppBar/工具栏/结果计数/板块 chips 已按原型去掉。
// 预报名队列 pill 保留正式项目的待处理任务数 Badge（业务态，08 没有）。
// 失败提示走 AppToast（S2–S5 的瞬时消息机制，文案不变）。
// 加载更多失败时更多按钮显示「加载失败，点击重试」（08 行为）。

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/services/update_check_service.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/app_navigation.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../data/models/activity.dart';
import '../../data/models/activity_page.dart';
import '../../domain/activity_ranking_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/activity_provider.dart';
import '../providers/activity_registration_queue_provider.dart';
import '../widgets/activity_card.dart';
import '../widgets/activity_placeholder.dart';
import '../widgets/ranked_activity_grid.dart';

/// 广场筛选（原 `activity_toolbar.dart` 的 `ActivityFilter`，
// 工具栏删除后移至本页；工具栏文件已删，见批 3 报告）。
enum ActivityFilter {
  all('全部', null),
  registrationUpcoming('待报名', null),
  registrationOpen('报名中', null),
  pending('待开始', 4),
  active('进行中', 5),
  completed('已完结', 8);

  const ActivityFilter(this.label, this.status);
  final String label;
  final int? status;
  bool get isRegistration =>
      this == registrationUpcoming || this == registrationOpen;
}

const _filterOptions = ['全部', '待报名', '报名中', '待开始', '进行中', '已完结'];
const _sortOptions = ['默认排序', '最新发布', '最早发布', '最晚开始', '最早开始'];

ActivityFilter _filterOfLabel(String label) {
  return ActivityFilter.values.firstWhere(
    (filter) => filter.label == label,
    orElse: () => ActivityFilter.all,
  );
}

int _orderOfLabel(String label) {
  final index = _sortOptions.indexOf(label);
  return index < 0 ? 1 : index + 1;
}

String _orderLabel(int orderBy) {
  return _sortOptions[(orderBy - 1).clamp(0, _sortOptions.length - 1)];
}

/// 进首页自动检测的进程级开关（U4）：第一次进广场时置 true，之后
/// 本进程内不再自动检测（切 tab、回前台、重建 State 都不重复弹）。
/// 手动检测（关于页）不受此开关影响。
class UpdateAutoCheckDone extends Notifier<bool> {
  @override
  bool build() => false;

  void markDone() => state = true;
}

final updateAutoCheckDoneProvider = NotifierProvider<UpdateAutoCheckDone, bool>(
  UpdateAutoCheckDone.new,
);

class ActivityPage extends ConsumerStatefulWidget {
  const ActivityPage({
    super.key,
    this.now = DateTime.now,
    this.updateCheckService,
  });
  final DateTime Function() now;

  /// 仅供测试注入桩服务；默认用真实 `UpdateCheckService`。
  final UpdateCheckService? updateCheckService;
  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage>
    with WidgetsBindingObserver {
  static const _displayPageSize = 15;
  // 回前台刷新只在数据已旧时才触发：5 分钟内直接用缓存。
  static const _resumeStaleAfter = Duration(minutes: 5);
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  ActivityQuery _query = const ActivityQuery(status: 4);
  ActivityFilter _filter = ActivityFilter.pending;
  final _pendingIds = <String>{};
  Timer? _filterTimer;
  ActivityPageResult? _firstPage;
  final _buffer = <Activity>[];
  final _seen = <String>{};
  var _visibleCount = 0;
  var _current = 1;
  var _pages = 0;
  var _loadingMore = false;
  var _moreError = false;
  var _generation = 0;
  var _wasBackgrounded = false;
  DateTime? _lastLoadedAt;
  String? _openMenu;
  bool _menuVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // U4：进首页自动检测一次（每进程一次，有新版才弹框）。
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoCheckForUpdates());
  }

  /// 进首页自动检测（U4）：本进程只做一次；已是最新或检查失败时静默，
  /// 只有发现新版才弹更新弹窗；用户关掉后本进程不再自动弹。
  Future<void> _autoCheckForUpdates() async {
    if (!mounted) return;
    if (ref.read(updateAutoCheckDoneProvider)) return;
    ref.read(updateAutoCheckDoneProvider.notifier).markDone();
    final service = widget.updateCheckService ?? UpdateCheckService();
    final version = await UpdateCheckService.installedVersion();
    if (!mounted || version == null) return;
    Future<UpdateCheckResult> check() => service.check(currentVersion: version);
    final result = await check();
    if (!mounted) return;
    if (result.status != UpdateCheckStatus.updateAvailable) return;
    await showUpdateResultDialog(
      context,
      result: result,
      currentVersion: version,
      onRecheck: check,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      // 回前台只在数据已旧时才刷新（用户 2026-11-20）：以前每次回前台
      // 都 invalidate，列表闪一下重新拉；现在 5 分钟内直接用缓存
      // （provider 本来就是 keepAlive 的，数据一直留着），超过 5 分钟
      // 才重新拉一次。下拉刷新与报名/取消后的刷新不受影响。
      final last = _lastLoadedAt;
      final stale =
          last == null || widget.now().difference(last) > _resumeStaleAfter;
      if (stale) {
        setState(_resetBuffer);
        ref.invalidate(activityPageProvider(_query));
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _filterTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _search() {
    FocusScope.of(context).unfocus();
    _replaceQuery(_query.copyWith(keyword: _searchController.text.trim()));
  }

  void _replaceQuery(ActivityQuery query) {
    final sameQuery = query == _query;
    setState(() {
      _resetBuffer();
      _query = query;
    });
    if (sameQuery) ref.invalidate(activityPageProvider(query));
  }

  void _resetBuffer() {
    _generation++;
    _firstPage = null;
    _buffer.clear();
    _pendingIds.clear();
    _filterTimer?.cancel();
    _seen.clear();
    _visibleCount = 0;
    _current = 1;
    _pages = 0;
    _loadingMore = false;
    _moreError = false;
  }

  Future<void> _refresh() async {
    setState(() {
      _resetBuffer();
    });
    ref.invalidate(activityPageProvider(_query));
    await ref.read(activityPageProvider(_query).future);
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    final matching = _matching();
    if (_visibleCount < matching.length) {
      setState(() => _visibleCount += _displayPageSize);
      return;
    }
    if (_current >= _pages) return;
    setState(() {
      _loadingMore = true;
      _moreError = false;
    });
    final generation = _generation;
    final query = _query;
    final result = await ref
        .read(activityRepositoryProvider)
        .fetchActivityPage(query: query, current: _current + 1);
    if (!mounted || generation != _generation) return;
    switch (result) {
      case Success(:final data):
        if (data.current != _current + 1) {
          setState(() {
            _loadingMore = false;
            _moreError = true;
          });
          showAppToast(context, '活动分页异常，请稍后重试。');
          return;
        }
        setState(() {
          for (final activity in data.records) {
            if (_seen.add(activity.id)) _addActivity(activity);
          }
          _current = data.current;
          _pages = data.pages;
          _visibleCount = matching.length < _displayPageSize
              ? _displayPageSize
              : matching.length + _displayPageSize;
          _loadingMore = false;
          _moreError = false;
          _scheduleFilter();
        });
      case Failure(:final exception):
        setState(() {
          _loadingMore = false;
          _moreError = true;
        });
        showAppToast(context, exception.message);
    }
  }

  void _openActivity(Activity activity) =>
      context.push('${RouteNames.activity}/${activity.id}');

  ActivityFilter? _registrationPhase(Activity activity, DateTime now) {
    final status = activity.status;
    if (status != 4 && status != 5) return null;
    final name = activity.statusName?.trim() ?? '';
    if (name.isNotEmpty && name != (status == 4 ? '待开始' : '进行中')) return null;
    final begin = activity.enrollBeginAt?.toLocal();
    final end = activity.enrollEndAt?.toLocal();
    if (begin == null || end == null || end.isBefore(begin)) return null;
    final time = now.toLocal();
    if (time.isBefore(begin)) {
      return status == 4 ? ActivityFilter.registrationUpcoming : null;
    }
    return time.isAfter(end) ? null : ActivityFilter.registrationOpen;
  }

  void _addActivity(Activity activity) {
    _buffer.add(activity);
    if (_filter == ActivityFilter.registrationUpcoming &&
        _registrationPhase(activity, widget.now()) ==
            ActivityFilter.registrationUpcoming) {
      _pendingIds.add(activity.id);
    }
  }

  List<Activity> _matching() {
    final now = widget.now();
    final items = _buffer
        .where(
          (a) => switch (_filter) {
            ActivityFilter.registrationUpcoming => _pendingIds.contains(a.id),
            ActivityFilter.registrationOpen =>
              _registrationPhase(a, now) == ActivityFilter.registrationOpen,
            _ => true,
          },
        )
        .toList();
    if (_filter.isRegistration && _query.orderBy == 1) {
      return const ActivityRankingService()
          .rank(items, now)
          .map((item) => item.activity)
          .toList();
    }
    return items;
  }

  void _scheduleFilter() {
    _filterTimer?.cancel();
    if (!_filter.isRegistration || _buffer.isEmpty) return;
    final now = widget.now();
    final next = const ActivityRankingService().nextRefreshAt(_buffer, now);
    final limit = now.add(const Duration(minutes: 1));
    final target = next != null && next.isBefore(limit) ? next : limit;
    _filterTimer = Timer(target.difference(now), () {
      if (!mounted) return;
      setState(_scheduleFilter);
    });
  }

  /// 点击底部/侧栏「活动」按钮时平滑回到列表顶部。
  void _scrollToTop() {
    _closeMenu();
    if (!_scrollController.hasClients) return;
    if (_scrollController.offset <= 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(0);
    } else {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// 三点指示器提交：回到列表顶、重载、Toast（08 `closePicker`）。
  void _onPlateCommit(int index) {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _replaceQuery(_query.copyWith(plate: index + 1));
    showAppToast(context, '已切换至${sidePlateNames[index]}');
  }

  void _toggleMenu(String kind) {
    if (_openMenu == kind) {
      _closeMenu();
      return;
    }
    setState(() {
      _openMenu = kind;
      _menuVisible = false;
    });
    // 挂载后下一帧再置 1，否则 AnimatedOpacity 首帧就是 1、看不到淡入。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _openMenu == kind) {
        setState(() => _menuVisible = true);
      }
    });
  }

  void _closeMenu() {
    if (_openMenu == null) return;
    setState(() => _menuVisible = false);
  }

  void _onFilterSelected(String label) {
    final status = _filterOfLabel(label);
    if (_filter != status || _query.orderBy != 1) {
      _filter = status;
      _replaceQuery(_query.copyWith(status: status.status, orderBy: 1));
    }
  }

  void _onSortSelected(String label) {
    _replaceQuery(_query.copyWith(orderBy: _orderOfLabel(label)));
  }

  String get _sortLabel {
    final label = _orderLabel(_query.orderBy);
    // 报名筛选 + 默认排序时显示「智能排序」（08 行为）。
    return _filter.isRegistration && label == '默认排序' ? '智能排序' : label;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.asData?.value?.jwtToken != next.asData?.value?.jwtToken ||
          previous?.asData?.value?.openId != next.asData?.value?.openId) {
        setState(_resetBuffer);
        ref.invalidate(activityPageProvider);
      }
    });
    ref.listen(activityPageProvider(_query), (previous, next) {
      if (next.isLoading && previous?.isLoading == false) {
        setState(_resetBuffer);
      }
      // 记下最近一次成功拿到数据的时间，供回前台刷新判断是否已旧。
      if (next.hasValue) _lastLoadedAt = widget.now();
    });
    ref.listen(activityScrollToTopSignalProvider, (previous, next) {
      if (previous == null || previous == next) return;
      _scrollToTop();
    });
    final page = ref.watch(activityPageProvider(_query));
    final isDesktop = AppBreakpoints.isDesktop(context);
    return Scaffold(
      // 键盘弹出不压缩页面（用户 2026-11-20）：默认 resizeToAvoidBottomInset
      // 为 true 时，点搜索框弹出输入法会把整页 body 压短，底部布局与
      // 三点板块指示器跟着上移；关掉后键盘盖在页面上，指示器不动。
      // 搜索框在页顶，不会被键盘遮住。
      resizeToAvoidBottomInset: false,
      bottomNavigationBar:
          isDesktop || AppNavigationScope.isProvidedByShell(context)
          ? null
          : const AppNavigation(selectedIndex: 0),
      body: Row(
        children: [
          if (isDesktop) ...[
            const DesktopNavigation(selectedIndex: 0),
            const VerticalDivider(width: 1),
          ],
          Expanded(
            child: SafeArea(
              top: false,
              child: ContentWidth(
                maxWidth: 1600,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Column(
                          children: [
                            _buildHeader(),
                            _buildSearch(),
                            _buildTools(),
                            Expanded(
                              child: Stack(
                                children: [
                                  AppPullRefresh(
                                    onRefresh: _refresh,
                                    child: _buildList(page),
                                  ),
                                  if (_openMenu != null) ...[
                                    Positioned.fill(
                                      child: GestureDetector(
                                        onTap: _closeMenu,
                                        child: Container(
                                          color: Colors.transparent,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      // 原型 `.menus{top:177px}`：内容区顶下方约 6px。
                                      top: 6,
                                      left: _openMenu == 'filter' ? 18 : null,
                                      right: _openMenu == 'sort' ? 18 : null,
                                      child: AnimatedOpacity(
                                        opacity: _menuVisible ? 1.0 : 0.0,
                                        duration: const Duration(
                                          milliseconds: 180,
                                        ),
                                        onEnd: () {
                                          if (!_menuVisible && mounted) {
                                            setState(() => _openMenu = null);
                                          }
                                        },
                                        child: _buildMenu(_openMenu!),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        Positioned.fill(
                          child: SideIndicatorOverlay(
                            plate: _query.plate - 1,
                            pageWidth: constraints.maxWidth,
                            pageHeight: constraints.maxHeight,
                            trackWidth: _horizontalInset(context),
                            onCommit: _onPlateCommit,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _horizontalInset(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= 360 ? 15.0 : 20.0;

  Widget _buildHeader() {
    final tokens = context.protoTokens;
    final inset = _horizontalInset(context);
    return Container(
      // 状态栏高度算进头部内边距（头部自带 surface 底色，SafeArea 的
      // 顶留白会是脚手架底色、与头部断色；故不用 SafeArea top，改在
      // 头部里顶开状态栏）。桌面端 viewPadding.top 为 0，外观不变。
      padding: EdgeInsets.fromLTRB(
        inset,
        MediaQuery.viewPaddingOf(context).top + 8,
        inset,
        0,
      ),
      color: tokens.surface,
      child: SizedBox(
        height: 39,
        child: Row(
          children: [
            // 320px + 大字号时标题本征宽会把队列 pill 挤出右缘：只在
            // 不够宽时等比缩小（正常宽度无变化），不截断、不换行。
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  '活动广场',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                    height: 1,
                    letterSpacing: 0.01 * 17,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Consumer(
              builder: (context, ref, _) {
                final count = ref.watch(
                  activityRegistrationQueueProvider.select(
                    (tasks) => tasks
                        .where((task) => task.cancellable || task.unresolved)
                        .length,
                  ),
                );
                return Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  backgroundColor: tokens.gold,
                  child: InkWell(
                    onTap: () => context.push(RouteNames.registrationQueue),
                    // 广场点击去水波纹（用户 2026-11-20）。
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        // 原型 .queue：浅色 #fff/#e4e7e8；深色 #292621/#484038。
                        color: tokens.plazaQueueFill,
                        border: Border.all(color: tokens.plazaQueueBorder),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      // 原型 .queue svg{color:var(--gold)}；文字继承
                      // :root #191e24，深色 #eee4d8。
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ProtoIcon('calendar', size: 19, color: tokens.gold),
                          const SizedBox(width: 6),
                          Text(
                            '预报名',
                            style: TextStyle(
                              fontFamily: ProtoTokens.fontFamily,
                              fontSize: 13,
                              color: tokens.plazaQueueText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch() {
    final tokens = context.protoTokens;
    final inset = _horizontalInset(context);
    return Container(
      color: tokens.surface,
      padding: EdgeInsets.fromLTRB(inset, 15, inset, 0),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: tokens.plazaSearchFill,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            ProtoIcon('search', size: 18, color: tokens.plazaSearchIcon),
            const SizedBox(width: 9),
            Expanded(
              child: TextField(
                key: const Key('activitySearchField'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _search(),
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 14,
                  color: tokens.ink,
                ),
                decoration: InputDecoration(
                  hintText: '搜索活动',
                  hintStyle: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 14,
                    color: tokens.plazaSearchPlaceholder,
                  ),
                  // 外层圆角容器已是搜索框本体；主题的 filled +
                  // OutlineInputBorder 会在里面再套一个输入框（框中框）。
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (_searchController.text.isNotEmpty)
              SizedBox(
                width: 30,
                height: 30,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: '清除搜索',
                  onPressed: () {
                    _searchController.clear();
                    _search();
                  },
                  icon: ProtoIcon(
                    'close',
                    size: 16,
                    color: tokens.plazaSearchClear,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTools() {
    final tokens = context.protoTokens;
    final inset = _horizontalInset(context);
    return Container(
      height: 63,
      padding: EdgeInsets.symmetric(horizontal: inset),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _ToolButton(
            key: const Key('activityStatusMenu'),
            icon: 'filter',
            label: _filter.label,
            open: _openMenu == 'filter',
            onTap: () => _toggleMenu('filter'),
          ),
          _ToolButton(
            key: const Key('activityOrderMenu'),
            icon: 'sort',
            label: _sortLabel,
            open: _openMenu == 'sort',
            onTap: () => _toggleMenu('sort'),
          ),
        ],
      ),
    );
  }

  Widget _buildMenu(String kind) {
    final tokens = context.protoTokens;
    final isFilter = kind == 'filter';
    final options = isFilter ? _filterOptions : _sortOptions;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: tokens.plazaMenuFill,
          border: Border.all(color: tokens.plazaMenuBorder),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: tokens.plazaMenuShadow,
              blurRadius: 35,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in options)
              Builder(
                builder: (context) {
                  final display =
                      !isFilter && _filter.isRegistration && option == '默认排序'
                      ? '智能排序'
                      : option;
                  final chosen = isFilter
                      ? _filter.label == option
                      : _orderLabel(_query.orderBy) == option;
                  return InkWell(
                    onTap: () {
                      _closeMenu();
                      if (isFilter) {
                        _onFilterSelected(option);
                      } else {
                        _onSortSelected(option);
                      }
                    },
                    // 广场点击去水波纹（用户 2026-11-20）。
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    borderRadius: BorderRadius.circular(7),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: chosen
                            ? tokens.plazaMenuChosenFill
                            : tokens.plazaMenuFill,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        display,
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 13,
                          fontWeight: chosen
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: chosen
                              ? tokens.plazaMenuChosenText
                              : tokens.ink,
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(AsyncValue<ActivityPageResult> page) {
    final isDesktop = AppBreakpoints.isDesktop(context);
    final inset = _horizontalInset(context);
    final listPadding = EdgeInsets.fromLTRB(inset, 10, inset, 8);
    return page.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      loading: () => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: listPadding,
        children: const [ActivityPlaceholder(itemCount: 4)],
      ),
      error: (error, _) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: listPadding,
        children: [
          _StatePanel(
            title: '活动加载失败',
            description: '请稍后重试',
            buttonLabel: '重新加载',
            onButton: () => ref.invalidate(activityPageProvider(_query)),
            tall: true,
          ),
        ],
      ),
      data: (firstPage) {
        if (!identical(_firstPage, firstPage)) {
          _resetBuffer();
          _firstPage = firstPage;
          final firstRecords = _query.orderBy == 1 && !_filter.isRegistration
              ? const ActivityRankingService()
                    .rank(firstPage.records, widget.now())
                    .map((item) => item.activity)
              : firstPage.records;
          for (final activity in firstRecords) {
            if (_seen.add(activity.id)) {
              _addActivity(activity);
            }
          }
          _current = firstPage.current;
          _pages = firstPage.pages;
          _visibleCount = _displayPageSize;
          _scheduleFilter();
        }
        final matching = _matching();
        final items = matching.take(_visibleCount).toList(growable: false);
        final canLoadMore =
            _visibleCount < matching.length || _current < _pages;
        final children = <Widget>[];
        if (items.isEmpty) {
          final partial = _current < _pages;
          children.add(
            _StatePanel(
              title: partial ? '已加载活动中暂无符合条件的活动' : '暂无符合条件的活动',
              description: partial ? '可以继续加载更多或切换筛选条件' : '试试更换搜索词或筛选条件',
              tall: !partial,
            ),
          );
        } else if (isDesktop) {
          children.add(
            RankedActivityGrid(
              activities: items,
              smartSort: false,
              now: widget.now,
              onTap: _openActivity,
              asSliver: false,
              runSpacing: 0,
            ),
          );
        } else {
          for (final activity in items) {
            children.add(
              ActivityCard(
                key: ValueKey('activity-${activity.id}'),
                activity: activity,
                now: widget.now,
                onTap: () => _openActivity(activity),
              ),
            );
          }
        }
        if (canLoadMore) {
          children.add(_buildMoreButton());
        }
        return ListView(
          key: const Key('activityList'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: listPadding,
          children: children,
        );
      },
    );
  }

  Widget _buildMoreButton() {
    final tokens = context.protoTokens;
    final label = _loadingMore
        ? '正在加载…'
        : _moreError
        ? '加载失败，点击重试'
        : '加载更多';
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 14),
      child: Center(
        child: InkWell(
          key: const Key('activityLoadMoreButton'),
          onTap: _loadingMore ? null : _loadMore,
          // 广场点击去水波纹（用户 2026-11-20）。
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minWidth: 142, minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              color: tokens.plazaMoreFill,
              border: Border.all(color: tokens.plazaMoreBorder),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_loadingMore)
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: tokens.plazaMoreIcon,
                    ),
                  )
                else
                  // 原型 loadMore 按钮是描边 chevron（m5 9 7 7 7-7，stroke 2），
                  // 不是实心三角；失败态也显示（原型「加载失败，点击重试」带 chevron）。
                  ProtoIcon(
                    'moreChevron',
                    size: 15,
                    color: tokens.plazaMoreIcon,
                  ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.plazaMoreText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.open,
    required this.onTap,
  });
  final String icon;
  final String label;
  // 下拉菜单是否打开：三角图标随之旋转（用户 2026-11-20 要求；
  // 原型里三角是静态的，这里按用户要求补动画过渡）。
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return InkWell(
      onTap: onTap,
      // 广场点击去水波纹（用户 2026-11-20）。
      splashFactory: NoSplash.splashFactory,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProtoIcon(icon, size: 17, color: tokens.ink),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 13,
                // 原型 .tool 字重 550；本工程只打包了 Noto Sans SC 400/700
                // 两档，Flutter 的 w500 会落到 Regular，所以用 w600 还原视觉。
                fontWeight: FontWeight.w600,
                color: tokens.ink,
              ),
            ),
            const SizedBox(width: 2),
            // 打开时三角向上（旋转 180°），180ms 与菜单淡入同节奏。
            AnimatedRotation(
              turns: open ? 0.5 : 0.0,
              duration: const Duration(milliseconds: 180),
              child: ProtoIcon('down', size: 11, color: tokens.ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// 空态 / 失败态面板（原型 `.state-panel.result-state`）。
class _StatePanel extends StatelessWidget {
  const _StatePanel({
    required this.title,
    required this.description,
    this.buttonLabel,
    this.onButton,
    this.tall = false,
  });
  final String title;
  final String description;
  final String? buttonLabel;
  final VoidCallback? onButton;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 原型 `.result-state{min-height:clamp(210px, 100dvh−310px, 616px)}`；
    // partial（已加载部分页）固定 210px。
    final minHeight = tall
        ? (MediaQuery.sizeOf(context).height - 310)
              .clamp(210.0, 616.0)
              .toDouble()
        : 210.0;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StateArtwork(isError: buttonLabel != null),
            // 原型 `.state-art{margin-bottom:18px}`。
            const SizedBox(height: 18),
            Text(
              title,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: tokens.plazaEmptyTitle,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 7),
            Text(
              description,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                color: tokens.plazaEmptyDesc,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (buttonLabel != null) ...[
              const SizedBox(height: 16),
              InkWell(
                onTap: onButton,
                // 广场点击去水波纹（用户 2026-11-20）。
                splashFactory: NoSplash.splashFactory,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 110,
                    minHeight: 44,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tokens.plazaActionFill,
                    border: Border.all(color: tokens.plazaActionBorder),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    buttonLabel!,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tokens.plazaActionText,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
