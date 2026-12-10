// 活动卡片（08 `widgets/activity_row.dart` 1:1 移植：照片左行式）。
//
// 封面 43%（上限 163px）+ 标题 16px 单行省略 + 标题下徽章 +
// meta 12px（活动时间/地点/提示）+ 容量行 + 3px 进度条；
// 行间 padding-bottom 15、margin-bottom 14、1px 分隔线。
// 容量数字 15px 加粗（原型 `.capacity .text strong`）。
// 整行可点，进活动详情。
//
// 用户 2026-11-20 在真机上定的偏离（原型为准的规则让位，以用户为准）：
// 1. 右侧信息区除分数 `x/x` 外全部文本缩小 3 号：标题 16→13、徽章
//    11→8、meta 12→9、提示 11→8、容量 12→9（数字 15→12）；分数保持 10px。
// 2. 活动时间去掉「活动时间：」前缀，直接显示时间（推翻用户 2026-10-19
//    定的前缀）；无障碍语义标签里仍保留前缀。
// 3. 分数 `x/x` 顶到卡片最右（原型 `.capacity .fraction{margin-left:auto}`）。
// 4. 名额数字两边各留一个空格（「名额 12 人」）。
// 5. 广场点击去水波纹（用户 2026-11-20 14:45）：卡片 InkWell 用
//    `NoSplash` + 透明 overlay，点按不画任何按压墨水，只触发 onTap；
//    14px 行间距仍在 InkWell 之外（分隔线下方属于下一条的顶部）。
//
// 与 08 不同的三处（均有据可查，不改业务）：
// 1. 封面用真实 coverUrl（AppNetworkImage），不用 08 的演示精灵图；
// 2. 日期显示起止区间（用户 2026-10-19 定；08 只显示开始时间，
//    日期格式取 08 的 `M月d日 HH:mm`，跨年时补年份——
//    「calendar labels retain years」）；
// 3. 徽章除 08 的 `presentationOf` 外，另补正式项目独有的
//    personalLabel（已取消/已有报名申请/取消报名审核中~ 等本人报名
//    状态；08 的 presentationOf 没有这支，正式项目有而原型没展示的
//    重要状态按新视觉语言保留——Codex 审查五冲突规则）。
// 组织者与标签不画在卡片上（08 没有），仍进 semanticLabel 供无障碍使用。
// `variant` / `alwaysShowActivityStatus` 为兼容保留：variant 不再
// 改变视觉（08 只有一种行式）；alwaysShowActivityStatus 为真时
// 状态名徽章常显（「我的活动」页用，见 protoCardBadges）。

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/image/app_network_image.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../data/models/activity.dart';
import '../../domain/activity_business_state.dart';
import '../../domain/activity_ranking_service.dart';
import 'activity_metadata_row.dart';
import 'registration_countdown.dart';

enum ActivityCardVariant { compact, normal, featured }

/// 卡片徽章（08 `BadgeSpec`：文字 + tone + 图标）。
class ProtoCardBadge {
  const ProtoCardBadge({
    required this.text,
    required this.tone,
    required this.icon,
    this.countdownTarget,
  });
  final String text;
  final ProtoBadgeTone tone;
  final ProtoBadgeIcon icon;
  final DateTime? countdownTarget;
}

/// 徽章推导（08 `domain/ranking.dart` 的 `presentationOf`，
// 按推入顺序；输入取正式项目的 Activity + 业务态，
// 另补 personalLabel、alwaysShowActivityStatus 两处正式项目独有规则，
// 见文件头注释）。
List<ProtoCardBadge> protoCardBadges({
  required Activity activity,
  required ActivityBusinessState state,
  required DateTime now,
  bool alwaysShowActivityStatus = false,
}) {
  final display = state.presentation;
  final begin = activity.enrollBeginAt?.toLocal();
  final end = activity.enrollEndAt?.toLocal();
  final validReg = begin != null && end != null && !end.isBefore(begin);
  final statusName = activity.statusName?.trim();
  final expectedName = activity.status == 4
      ? '待开始'
      : activity.status == 5
      ? '进行中'
      : null;
  final goodName = statusName == null || statusName == expectedName;
  // 08 `phaseFilterOf`：待报名（仅 status 4 在窗口前）/ 报名中（窗口内）。
  String? phase;
  if ((activity.status == 4 || activity.status == 5) && goodName && validReg) {
    if (now.isBefore(begin)) {
      phase = activity.status == 4 ? '待报名' : null;
    } else if (!now.isAfter(end)) {
      phase = '报名中';
    }
  }
  final regEnded = validReg && now.isAfter(end);
  final capacity = ActivityCapacity(
    activity.applicantsNumber,
    activity.totalNumber,
  );
  final badges = <ProtoCardBadge>[];

  if (validReg && goodName && phase == '待报名' && activity.participates != true) {
    badges.add(
      ProtoCardBadge(
        text:
            '${RegistrationCountdown.formatDuration(begin.difference(now))}后开始报名',
        tone: ProtoBadgeTone.soon,
        icon: ProtoBadgeIcon.clock,
        countdownTarget: begin,
      ),
    );
  }
  if (validReg && goodName && phase == '报名中') {
    badges.add(
      const ProtoCardBadge(
        text: '报名进行中',
        tone: ProtoBadgeTone.open,
        icon: ProtoBadgeIcon.registering,
      ),
    );
  }
  if (validReg &&
      now.isAfter(end) &&
      activity.status != 8 &&
      activity.participates == false) {
    badges.add(
      const ProtoCardBadge(
        text: '报名已结束',
        tone: ProtoBadgeTone.finished,
        icon: ProtoBadgeIcon.ban,
      ),
    );
  }
  if (activity.participates == true) {
    badges.add(
      const ProtoCardBadge(
        text: '已报名',
        tone: ProtoBadgeTone.registered,
        icon: ProtoBadgeIcon.check,
      ),
    );
  }
  // 正式项目独有：本人报名状态（已取消/已有报名申请/取消报名审核中~ 等）。
  // 「已报名」已由上一支覆盖，不重复推入。
  final personalLabel = display?.personalLabel;
  if (personalLabel != null && personalLabel != '已报名') {
    final (tone, icon) = _personalBadge(display!.personalTone);
    badges.add(ProtoCardBadge(text: personalLabel, tone: tone, icon: icon));
  }
  if (phase == '报名中' &&
      capacity.remaining == 0 &&
      activity.participates != true) {
    badges.add(
      const ProtoCardBadge(
        text: '名额已满',
        tone: ProtoBadgeTone.error,
        icon: ProtoBadgeIcon.ban,
      ),
    );
  }
  if (regEnded || activity.status == 8 || alwaysShowActivityStatus) {
    // 08 只要求 statusName 非空；正式项目里空名字时 display.label
    // 是「状态待确认」——常显模式（我的活动）用它，08 规则下空名字不画。
    final label = statusName?.isNotEmpty == true
        ? statusName!
        : alwaysShowActivityStatus
        ? (display?.label ?? '状态待确认')
        : null;
    if (label != null) {
      final (tone, icon) = switch (activity.status) {
        5 => (ProtoBadgeTone.ongoing, ProtoBadgeIcon.people),
        6 => (ProtoBadgeTone.review, ProtoBadgeIcon.hourglass),
        8 => (ProtoBadgeTone.finished, ProtoBadgeIcon.calendarCheck),
        _ => (ProtoBadgeTone.pending, ProtoBadgeIcon.calendar),
      };
      badges.add(ProtoCardBadge(text: label, tone: tone, icon: icon));
    }
  }
  if (phase == '报名中' &&
      end != null &&
      end.difference(now) <= const Duration(hours: 24) &&
      end.isAfter(now)) {
    badges.add(
      ProtoCardBadge(
        text: '${RegistrationCountdown.formatDuration(end.difference(now))}后截止',
        tone: ProtoBadgeTone.soon,
        icon: ProtoBadgeIcon.clock,
        countdownTarget: end,
      ),
    );
  }
  return badges;
}

/// 本人报名状态 tone → 徽章 tone/图标（正式项目独有支的映射）。
(ProtoBadgeTone, ProtoBadgeIcon) _personalBadge(ActivityDisplayTone tone) {
  return switch (tone) {
    ActivityDisplayTone.registered => (
      ProtoBadgeTone.registered,
      ProtoBadgeIcon.check,
    ),
    ActivityDisplayTone.registering => (
      ProtoBadgeTone.open,
      ProtoBadgeIcon.registering,
    ),
    ActivityDisplayTone.upcoming => (ProtoBadgeTone.soon, ProtoBadgeIcon.clock),
    ActivityDisplayTone.ongoing => (
      ProtoBadgeTone.ongoing,
      ProtoBadgeIcon.people,
    ),
    ActivityDisplayTone.finished => (
      ProtoBadgeTone.finished,
      ProtoBadgeIcon.calendarCheck,
    ),
    ActivityDisplayTone.reviewing => (
      ProtoBadgeTone.review,
      ProtoBadgeIcon.hourglass,
    ),
    ActivityDisplayTone.full => (ProtoBadgeTone.error, ProtoBadgeIcon.ban),
    ActivityDisplayTone.neutral => (
      ProtoBadgeTone.pending,
      ProtoBadgeIcon.calendar,
    ),
  };
}

class ActivityCard extends StatefulWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    this.businessState,
    this.onTap,
    this.variant = ActivityCardVariant.normal,
    this.now = DateTime.now,
    this.alwaysShowActivityStatus = false,
  });

  final Activity activity;
  final ActivityBusinessState? businessState;
  final VoidCallback? onTap;
  final ActivityCardVariant variant;
  final DateTime Function() now;
  final bool alwaysShowActivityStatus;

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard>
    with WidgetsBindingObserver {
  static const _rankingService = ActivityRankingService();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleRefresh(DateTime now, List<ProtoCardBadge> badges) {
    _timer?.cancel();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if ((lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    // Only this card rebuilds on label changes. The ranking grid and page
    // keep their own slower refresh for ordering and filter membership.
    var next = _rankingService.nextRefreshAt([widget.activity], now);
    for (final badge in badges) {
      final target = badge.countdownTarget;
      if (target == null) continue;
      final update = now.add(
        RegistrationCountdown.untilNextLabel(target.difference(now)),
      );
      if (next == null || update.isBefore(next)) next = update;
    }
    if (next != null) {
      _timer = Timer(next.difference(now), () => setState(() {}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final activity = widget.activity;
    final onTap = widget.onTap;
    final alwaysShowActivityStatus = widget.alwaysShowActivityStatus;
    final currentNow = widget.now();
    final suppliedState = widget.businessState;
    final evaluatedAt = suppliedState?.presentation?.evaluatedAt;
    final nextBoundary = evaluatedAt == null
        ? null
        : _rankingService.nextRefreshAt([activity], evaluatedAt);
    final state =
        suppliedState != null &&
            (evaluatedAt == null || !currentNow.isBefore(evaluatedAt)) &&
            (nextBoundary == null || currentNow.isBefore(nextBoundary))
        ? suppliedState
        : _rankingService.evaluate(activity, currentNow);
    final display =
        state.presentation ??
        _rankingService.evaluate(activity, currentNow).presentation!;
    final badges = protoCardBadges(
      activity: activity,
      state: state,
      now: currentNow,
      alwaysShowActivityStatus: alwaysShowActivityStatus,
    );
    final deadline = display.timeHint == ActivityListTimeHint.closesAt
        ? display.timeTarget
        : null;
    if (deadline != null &&
        !badges.any((badge) => badge.countdownTarget == deadline)) {
      badges.add(
        ProtoCardBadge(
          text: '${_cardDate(deadline, display.evaluatedAt)} 截止',
          tone: ProtoBadgeTone.soon,
          icon: ProtoBadgeIcon.clock,
        ),
      );
    }
    _scheduleRefresh(currentNow, badges);
    final title = activity.title.trim().isEmpty
        ? '未命名活动'
        : activity.title.trim();
    final capacity = ActivityCapacity(
      activity.applicantsNumber,
      activity.totalNumber,
    );
    final capacityLabel = capacity.summary(display.capacityMode);
    final schedule = _schedule(
      activity.startsAt,
      activity.endsAt,
      display.evaluatedAt,
    );
    final organizer = activity.organizer?.trim() ?? '';
    final location = activity.location.trim();
    final hint = _hintText(display);
    final showProgress =
        capacity.remaining != null &&
        capacity.total != null &&
        capacity.current != null;
    final plateName = activityPlateName(activity.plate);
    final tags = [
      if (activity.category.trim().isNotEmpty) activity.category.trim(),
      if (activity.smallTypeName?.trim().isNotEmpty == true)
        activity.smallTypeName!.trim(),
      if (activity.levelName?.trim().isNotEmpty == true)
        activity.levelName!.trim(),
      ...activity.labels.where((label) => label.trim().isNotEmpty),
    ];
    final semanticLabel = [
      title,
      ?display.registrationReminderLabel,
      ?display.personalLabel,
      if (alwaysShowActivityStatus ||
          state.registrationTimeState == RegistrationTimeState.ended)
        display.label,
      '活动时间：${_fullSchedule(activity.startsAt, activity.endsAt)}',
      if (organizer.isNotEmpty) '单位：$organizer',
      if (location.isNotEmpty) '地点：$location',
      if (activity.enrollBeginAt != null)
        '报名开始：${_fullDate(activity.enrollBeginAt!)}',
      if (activity.enrollEndAt != null)
        '报名截止：${_fullDate(activity.enrollEndAt!)}',
      if (capacityLabel != null)
        display.capacityMode == ActivityCapacityMode.remaining &&
                capacity.remaining != null
            ? '根据报名统计剩余 ${capacity.remaining} 人'
            : capacityLabel,
      ...tags.toSet(),
    ].join('，');
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final coverWidth = (constraints.maxWidth * 0.43).clamp(0.0, 163.0);
          // 行间距（margin-bottom 14）在 InkWell 之外，分隔线下方
          // 属于下一条的顶部（用户 2026-11-20）；卡片本身已去水波纹，
          // 点按不画墨水。
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            child: InkWell(
              onTap: onTap,
              // 广场点击去水波纹（用户 2026-11-20）：不画按压墨水，
              // 点按只触发 onTap。
              splashFactory: NoSplash.splashFactory,
              overlayColor: WidgetStateProperty.all(Colors.transparent),
              child: Container(
                padding: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: tokens.divider)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _ActivityCover(
                      url: activity.coverUrl,
                      width: coverWidth,
                      plateName: plateName,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: ProtoTokens.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: tokens.ink,
                              height: 1.25,
                              letterSpacing: -0.03 * 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (badges.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  for (final b in badges)
                                    ProtoActivityBadge(
                                      text: b.text,
                                      tone: b.tone,
                                      icon: b.icon,
                                      fontSize: 8,
                                    ),
                                ],
                              ),
                            ),
                          ActivityMetadataRow.plaza(
                            icon: 'calendar',
                            text: schedule,
                          ),
                          if (location.isNotEmpty)
                            ActivityMetadataRow.plaza(
                              icon: 'pin',
                              text: location,
                            ),
                          if (hint != null)
                            // 原型 `.hint-text{min-height:20px}`。
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 20),
                              child: Text(
                                hint,
                                style: TextStyle(
                                  fontFamily: ProtoTokens.fontFamily,
                                  fontSize: 8,
                                  color: tokens.plazaHintText,
                                ),
                              ),
                            ),
                          if (capacityLabel != null)
                            _CardCapacity(
                              label: capacityLabel,
                              current: capacity.current,
                              total: capacity.total,
                              showFraction:
                                  display.capacityMode ==
                                  ActivityCapacityMode.remaining,
                              showProgress: showProgress,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 提示行保留时间不完善与报名开放时刻。
  static String? _hintText(ActivityListPresentation display) {
    return switch (display.timeHint) {
      ActivityListTimeHint.scheduleIncomplete => '活动时间待完善',
      ActivityListTimeHint.registrationIncomplete => '报名时间待完善',
      ActivityListTimeHint.opensAt =>
        display.timeTarget == null
            ? null
            : '${_cardDate(display.timeTarget!, display.evaluatedAt)} 开放',
      _ => null,
    };
  }

  /// 08 `formatDateTime`：`M月d日 HH:mm`；跨年或 forceYear 时补年份。
  static String _cardDate(
    DateTime date,
    DateTime now, {
    bool forceYear = false,
  }) {
    final local = date.toLocal();
    final year = forceYear || local.year != now.toLocal().year
        ? '${local.year}年'
        : '';
    return '$year${local.month}月${local.day}日 ${_clock(local)}';
  }

  static String _schedule(DateTime? begin, DateTime? end, DateTime now) {
    if (begin == null || (end != null && end.isBefore(begin))) return '时间待完善';
    final start = begin.toLocal();
    final finish = end?.toLocal();
    final crossYear = finish != null && start.year != finish.year;
    final first = _cardDate(start, now, forceYear: crossYear);
    if (finish == null) return first;
    final sameDay =
        start.year == finish.year &&
        start.month == finish.month &&
        start.day == finish.day;
    // 同日用 '–' + 时钟；跨日用 08 `_range` 的 ' — ' + 完整日期。
    return sameDay
        ? '$first–${_clock(finish)}'
        : '$first — ${_cardDate(finish, now, forceYear: crossYear)}';
  }

  static String _clock(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  static String _fullDate(DateTime date) =>
      _cardDate(date, date, forceYear: true);
  static String _fullSchedule(DateTime? begin, DateTime? end) => begin == null
      ? '活动时间待完善${end == null ? '' : '，结束 ${_fullDate(end)}'}'
      : '${_fullDate(begin)}${end == null ? '' : ' 至 ${_fullDate(end)}'}';
}

class _CardCapacity extends StatelessWidget {
  const _CardCapacity({
    required this.label,
    required this.current,
    required this.total,
    required this.showFraction,
    required this.showProgress,
  });

  final String label;
  final int? current;
  final int? total;
  final bool showFraction;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          ProtoIcon('people', size: 15, color: tokens.plazaCapacityText),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _CapacityText(text: label)),
                    if (showFraction && current != null && total != null)
                      Expanded(
                        child: Text(
                          '$current / $total',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 10,
                            color: tokens.plazaFractionText,
                          ),
                        ),
                      ),
                  ],
                ),
                if (showProgress)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        height: 3,
                        width: double.infinity,
                        color: tokens.plazaProgressTrack,
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: current! / total!,
                          child: Container(
                            decoration: BoxDecoration(
                              color: tokens.plazaProgressFill,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 容量文案：数字部分 12px 加粗，其余 9px（用户 2026-11-20：右侧
/// 信息区除分数外全部缩小 3 号；原型是数字 15px、其余 12px）。
/// 数字两边各留一个空格（「名额 12 人」）。
class _CapacityText extends StatelessWidget {
  const _CapacityText({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final match = RegExp(r'^(.*?)(\d+(?:\s*/\s*\d+)?)(.*)$').firstMatch(text);
    if (match == null) {
      return Text(
        text,
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 9,
          color: tokens.plazaCapacityText,
        ),
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: match.group(1)!.trimRight()),
          TextSpan(
            text: ' ${match.group(2)} ',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
              letterSpacing: 0.01 * 12,
            ),
          ),
          TextSpan(text: match.group(3)!.trimLeft()),
        ],
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 9,
          color: tokens.plazaCapacityText,
        ),
      ),
    );
  }
}

/// 封面（08 `CoverImage` 的几何：宽 43% 上限 163，高 = 宽×232/322，
// 圆角 11，缎带 93×17、top 10、left -25、旋转 -43°、板块全名 9px；
// 图片用真实 coverUrl 的 AppNetworkImage，不用 08 的演示精灵图）。
class _ActivityCover extends StatelessWidget {
  const _ActivityCover({this.url, required this.width, this.plateName});
  final String? url;
  final double width;
  final String? plateName;

  double get height => width * 232 / 322;

  @override
  Widget build(BuildContext context) {
    final h = height;
    return SizedBox(
      width: width,
      height: h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final pixelRatio = MediaQuery.devicePixelRatioOf(context);
                  final cacheWidth = (constraints.maxWidth * pixelRatio)
                      .round();
                  return AppNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    memCacheWidth: cacheWidth,
                    maxWidthDiskCache: cacheWidth,
                    fallbackIcon: Icons.local_activity_outlined,
                  );
                },
              ),
            ),
            if (plateName != null) ProtoPlateRibbon(label: plateName!),
          ],
        ),
      ),
    );
  }
}
