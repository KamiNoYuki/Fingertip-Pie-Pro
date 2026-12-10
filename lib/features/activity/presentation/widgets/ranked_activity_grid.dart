import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../data/models/activity.dart';
import '../../domain/activity_business_state.dart';
import '../../domain/activity_ranking_service.dart';
import 'activity_card.dart';
import 'activity_card_grid.dart';

class RankedActivityGrid extends StatefulWidget {
  const RankedActivityGrid({
    super.key,
    required this.activities,
    required this.onTap,
    this.smartSort = true,
    this.now = DateTime.now,
    this.alwaysShowActivityStatus = false,
    this.asSliver = true,
    this.spacing = AppSpacing.list,
    this.runSpacing = AppSpacing.list,
  });

  final List<Activity> activities;
  final ValueChanged<Activity> onTap;
  final bool smartSort;
  final DateTime Function() now;
  final bool alwaysShowActivityStatus;

  /// 为 false 时用普通 Wrap 网格（广场桌面列表用；卡片自带下边距时
  /// runSpacing 可传 0）。
  final bool asSliver;
  final double spacing;
  final double runSpacing;

  @override
  State<RankedActivityGrid> createState() => _RankedActivityGridState();
}

class _RankedActivityGridState extends State<RankedActivityGrid>
    with WidgetsBindingObserver {
  static const _rankingService = ActivityRankingService();
  Timer? _transitionTimer;
  late List<RankedActivity> _ranked;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshRanking();
  }

  @override
  void didUpdateWidget(covariant RankedActivityGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.activities, widget.activities) ||
        oldWidget.smartSort != widget.smartSort ||
        oldWidget.now != widget.now) {
      _refreshRanking();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _transitionTimer?.cancel();
    super.dispose();
  }

  void _refreshRanking() {
    final now = widget.now();
    _ranked = widget.smartSort
        ? _rankingService.rank(widget.activities, now)
        : [
            for (final activity in widget.activities)
              RankedActivity(
                activity: activity,
                state: _rankingService.evaluate(activity, now),
              ),
          ];
    _scheduleTransition(now);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_refreshRanking);
  }

  void _scheduleTransition(DateTime now) {
    _transitionTimer?.cancel();
    final next = _rankingService.nextRefreshAt(widget.activities, now);
    const refreshInterval = Duration(minutes: 1);
    final scheduled = next == null
        ? now.add(refreshInterval)
        : (next.isBefore(now.add(refreshInterval))
              ? next
              : now.add(refreshInterval));
    _transitionTimer = Timer(scheduled.difference(now), () {
      if (!mounted) return;
      setState(_refreshRanking);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ActivityCardGrid(
      asSliver: widget.asSliver,
      spacing: widget.spacing,
      runSpacing: widget.runSpacing,
      itemCount: _ranked.length,
      itemBuilder: (context, index) {
        final item = _ranked[index];
        return ActivityCard(
          key: ValueKey('activity-${item.activity.id}'),
          activity: item.activity,
          businessState: item.state,
          alwaysShowActivityStatus: widget.alwaysShowActivityStatus,
          now: widget.now,
          onTap: () => widget.onTap(item.activity),
        );
      },
    );
  }
}
