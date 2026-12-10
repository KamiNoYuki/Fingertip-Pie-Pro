// 我的活动页（阶段三批 5 按 08 `profile_features/activities_page.dart` 重建）。
//
// 4 组同屏：待开始 / 进行中 / 已结束 / 状态待确认（最后一组仅当有内容
// 时显示）；每组先显示 3 条，「展开更多XX活动」每次 +9；卡片点按进
// 活动详情；无参与活动时空态，按钮回广场；下拉刷新（AppPullRefresh）
// 重新加载。
// 业务保留：组内保持服务端返回顺序（08 的「含 -base- 排前面」是原型
// 演示数据的排序，不移植，见决策表 #4）；分组按活动时间状态
//（`ActivityRankingService.evaluate`）；加载失败整页错误态 + 重试。
// U18：某服务端页失败时保留已加载数据、Toast「加载失败，请稍后再试」
// 并显示「重新加载」重试行（从失败页起续拉，见 `myActivitiesProvider`）。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../activity/data/models/activity.dart';
import '../../../activity/domain/activity_business_state.dart';
import '../../../activity/domain/activity_ranking_service.dart';
import '../../../activity/presentation/providers/my_activities_provider.dart';
import '../../../activity/presentation/widgets/activity_metadata_row.dart';
import '../../../activity/presentation/widgets/activity_placeholder.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  /// 每组已展开条数（原型 groupVisible，缺省 3）。
  final Map<String, int> _visible = {};

  /// U18 重试进行中（按钮禁用 + 文案变化）。
  bool _retrying = false;

  int _limit(String key) => _visible[key] ?? 3;

  Future<void> _refresh() async {
    try {
      ref.invalidate(myActivitiesProvider);
      await ref.read(myActivitiesProvider.future);
    } catch (_) {
      // 失败由 provider 的错误态展示。
    }
  }

  Future<void> _retryFailedPage() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await ref.read(myActivitiesProvider.notifier).retryFailedPage();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // U18：出现部分失败时 Toast 精确文案「加载失败，请稍后再试」。
    // 状态对象每次加载/重试都新建，identical 比较可区分“新一次失败”。
    ref.listen(myActivitiesProvider, (previous, next) {
      final data = next.asData?.value;
      if (data == null || !data.hasPartialFailure) return;
      if (identical(previous?.asData?.value, data)) return;
      showAppToast(context, '加载失败，请稍后再试');
    });
    final state = ref.watch(myActivitiesProvider);
    return Scaffold(
      // 2-1（用户 2026-11-20 决定 A）：原型 `.pf-head` 48px 居中头。
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 48,
        title: Text(
          '我的活动',
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.32,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: AppPullRefresh(
          onRefresh: _refresh,
          child: ContentWidth(
            maxWidth: 580,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageRegular,
                16,
                AppSpacing.pageRegular,
                AppSpacing.space8,
              ),
              children: [
                state.when(
                  loading: () => const ActivityPlaceholder(),
                  error: (error, _) => AppErrorState(
                    title: '活动加载失败',
                    message: error is ApiException
                        ? error.message
                        : '请检查网络后重试。',
                    onRetry: _refresh,
                  ),
                  data: (result) {
                    final items = result.records;
                    if (items.isEmpty) {
                      return ProtoPfEmptyState(
                        icon: 'activity',
                        heading: '暂无参与活动',
                        description: '去活动广场发现感兴趣的活动。',
                        actionLabel: '浏览活动广场',
                        onAction: () => context.go(RouteNames.activity),
                      );
                    }
                    final now = DateTime.now();
                    const rankingService = ActivityRankingService();
                    final grouped = <String, List<Activity>>{
                      'upcoming': [],
                      'inProgress': [],
                      'ended': [],
                      'other': [],
                    };
                    for (final activity in items) {
                      final timeState = rankingService
                          .evaluate(activity, now)
                          .activityTimeState;
                      final key = switch (timeState) {
                        ActivityTimeState.upcoming => 'upcoming',
                        ActivityTimeState.inProgress => 'inProgress',
                        ActivityTimeState.ended => 'ended',
                        _ => 'other',
                      };
                      grouped[key]!.add(activity);
                    }
                    const groups = [
                      ('upcoming', '待开始'),
                      ('inProgress', '进行中'),
                      ('ended', '已结束'),
                      ('other', '状态待确认'),
                    ];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < groups.length; i++)
                          if (groups[i].$1 != 'other' ||
                              grouped['other']!.isNotEmpty)
                            _Group(
                              title: groups[i].$2,
                              items: grouped[groups[i].$1]!,
                              limit: _limit(groups[i].$1),
                              first: i == 0,
                              onMore: () => setState(
                                () => _visible[groups[i].$1] =
                                    _limit(groups[i].$1) + 9,
                              ),
                            ),
                        if (result.hasPartialFailure)
                          _PartialFailureRetry(
                            retrying: _retrying,
                            onRetry: _retryFailedPage,
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.items,
    required this.limit,
    required this.first,
    required this.onMore,
  });

  final String title;
  final List<Activity> items;
  final int limit;
  final bool first;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProtoPfSectionHead(title: title, count: items.length, first: first),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 14),
            child: Text(
              '暂无活动',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                color: tokens.pfMuted,
              ),
            ),
          ),
        for (final activity in items.take(limit))
          _MyActivityCard(activity: activity),
        if (items.length > limit)
          ProtoPfMoreButton(label: '展开更多$title活动', onTap: onMore),
      ],
    );
  }
}

/// U18 部分失败重试行：错误信息条 +「重新加载」。
class _PartialFailureRetry extends StatelessWidget {
  const _PartialFailureRetry({required this.retrying, required this.onRetry});

  final bool retrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProtoPfInfoBox(
          icon: 'info',
          text: '部分活动加载失败，已显示已加载的内容。',
          error: true,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: ProtoPfSmallPrimaryButton(
            label: retrying ? '正在重新加载…' : '重新加载',
            onPressed: retrying ? null : onRetry,
          ),
        ),
      ],
    );
  }
}

/// 我的活动卡片（圆角 11 卡片 + 与右侧信息区等高的封面 + 单行标题/状态标签/时间 + 箭头）。
class _MyActivityCard extends StatelessWidget {
  const _MyActivityCard({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final status = activity.statusName ?? '状态待确认';
    final tone = switch (activity.status) {
      5 => ProtoPfTagTone.live,
      8 => ProtoPfTagTone.muted,
      _ => ProtoPfTagTone.warm,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        // 原型 `.pf-activity .pf-cover`：宽 108px、上限 30%（窄屏 95px）。
        final coverWidth = constraints.maxWidth <= 350
            ? 95.0
            : (108.0).clamp(0.0, constraints.maxWidth * 0.30);
        return Container(
          margin: const EdgeInsets.only(bottom: 9),
          decoration: BoxDecoration(
            color: tokens.pfCard,
            border: Border.all(color: tokens.pfLine),
            borderRadius: BorderRadius.circular(11),
            boxShadow: [
              BoxShadow(
                color: tokens.pfShadow,
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => context.push(
                '${RouteNames.activity}/${Uri.encodeComponent(activity.id)}',
              ),
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: coverWidth,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ProtoPfCover(
                                coverUrl: activity.coverUrl,
                                width: coverWidth,
                                plateName: activityPlateName(activity.plate),
                                plateRibbonScale: 0.8125,
                                placeholderFill: tokens.pfSoft,
                                placeholderIconColor: tokens.pfMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activity.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: ProtoTokens.fontFamily,
                                fontSize: 13,
                                height: 1.45,
                                fontWeight: FontWeight.w600,
                                color: tokens.pfText,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 5,
                              runSpacing: 5,
                              children: [
                                ProtoPfTag(label: status, tone: tone),
                              ],
                            ),
                            ActivityMetadataRow.myActivities(
                              icon: 'calendar',
                              text: activity.startsAt == null
                                  ? '时间待完善'
                                  : formatActivityDateTime(activity.startsAt!),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Center(
                        child: ProtoIcon(
                          'arrow',
                          size: 15,
                          color: tokens.pfArrow,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
