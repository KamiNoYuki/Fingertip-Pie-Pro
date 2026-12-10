// 预报名队列页（08 `queue_page.dart` 1:1）。
//
// 两组同屏（U27）：「待执行」（可取消的 waiting / queued / validating，
// 08 `queueTaskIsActive`）+「处理记录」（其余全部，含提交中/处理中/
// 结果待确认——08 的处理记录同样含这三态，卡片带「查询结果」动作）；
// 每组显示本地任务数（队列是本次运行进程内状态，无服务端 total）；
// 底部工具栏（已选 N 项 + 全选/取消所选/取消全部）+ 可关闭浮动提示；
// 取消确认走 bottom sheet。业务层复用正式项目现有 provider：
// 选择范围只含可取消任务（provider `cancel` 只对 cancellable 生效）；
// 「查询结果」直接调 provider 的只读 `query`（08 的查询 sheet 是
// 模拟提示，不移植；查询后卡片状态随 provider 更新）。

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../domain/activity_registration_choices.dart';
import '../providers/activity_registration_queue_provider.dart';

class RegistrationQueuePage extends ConsumerStatefulWidget {
  const RegistrationQueuePage({super.key});
  @override
  ConsumerState<RegistrationQueuePage> createState() =>
      _RegistrationQueuePageState();
}

class _RegistrationQueuePageState extends ConsumerState<RegistrationQueuePage> {
  final _selected = <int>{};

  /// 选择模式（08 `queueSelecting`，每次打开重置）。
  bool _selecting = false;

  /// 浮动提示是否已关闭（08 `queueNoticeDismissed`，每次打开重置）。
  bool _noticeDismissed = false;

  /// 浮动提示的淡入淡出状态（08：打开后下一帧淡入，点关闭先淡出，
  /// 动画结束后再卸载）。
  bool _noticeVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_noticeDismissed) {
        setState(() => _noticeVisible = true);
      }
    });
  }

  Future<void> _cancel(List<RegistrationTask> tasks) async {
    if (tasks.isEmpty) return;
    final accepted = await showProtoDetailSheet<bool>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          protoSheetHeading(context, '取消 ${tasks.length} 个自动报名任务？'),
          protoSheetText(context, '取消后不再自动尝试，已保存的配置仍可使用，不会取消已经提交的正式报名。'),
          protoSheetActions(
            context: context,
            secondaryLabel: '保留任务',
            onSecondary: () => Navigator.pop(context, false),
            primaryLabel: '确认取消',
            onPrimary: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true) return;
    final count = ref
        .read(activityRegistrationQueueProvider.notifier)
        .cancel(tasks);
    setState(() => _selected.removeAll(tasks.map((task) => task.id)));
    showAppToast(
      context,
      count == tasks.length
          ? '已取消 $count 个自动报名任务'
          : '已取消 $count 个任务；${tasks.length - count}个任务状态已变化或已提交，未取消。',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final tasks = ref.watch(activityRegistrationQueueProvider);
    final cancellable = tasks.where((task) => task.cancellable).toList();
    final selected = cancellable
        .where((task) => _selected.contains(task.id))
        .toList();
    final allSelected =
        cancellable.isNotEmpty && selected.length == cancellable.length;
    final ordered = [...tasks]
      ..sort((a, b) {
        final opening = a.opensAt.compareTo(b.opensAt);
        return opening != 0 ? opening : a.id.compareTo(b.id);
      });
    // 08 分组：待执行 = 可取消（waiting / queued / validating），
    // 处理记录 = 其余全部（含 submitting / processing / uncertain）。
    final active = ordered.where((task) => task.cancellable).toList();
    final history = ordered.where((task) => !task.cancellable).toList();
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    // Material 3 浮动提示位置规范：底部操作栏未升起时距底部安全区 24dp；
    // 操作栏升起后保持位于操作栏上方 16dp 不变。
    final noticeBottom = _selecting ? 16.0 : 24.0;
    final motionDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '预报名队列',
          // 详情页顶栏同款：显式原型字体，否则金色图测试环境
          // （主题 fallback 雅黑/苹方未加载）下标题成方块。
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.32,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _selecting = !_selecting;
                if (!_selecting) _selected.clear();
              });
            },
            // 用户 2026-11-20：右上角「选择」按钮不要任何点击效果。
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(52, 42),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              overlayColor: Colors.transparent,
              splashFactory: NoSplash.splashFactory,
            ),
            child: Text(
              _selecting ? '完成' : '选择',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                color: tokens.queueSelectMode,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Container(
          color: tokens.queueView,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SingleChildScrollView(
                      // 横向 padding 比 08 少 8：选中卡片外溢的 8px 由此来，
                      // 组头/空态/底部提示各补 8px 横向 padding 对齐。
                      padding: EdgeInsets.fromLTRB(
                        narrow ? 8 : 12,
                        4,
                        narrow ? 8 : 12,
                        _noticeDismissed ? 16 : noticeBottom + 68,
                      ),
                      child: tasks.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: ProtoPfEmptyState(
                                icon: 'calendar',
                                heading: '暂无预报名任务',
                                description: '在活动详情中可保存预报名配置',
                                actionLabel: '浏览活动',
                                onAction: () => context.go(RouteNames.activity),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _QueueGroup(
                                  title: '待执行',
                                  tasks: active,
                                  first: true,
                                  narrow: narrow,
                                  selecting: _selecting,
                                  selected: _selected,
                                  onToggleSelect: (task) => setState(() {
                                    if (_selected.contains(task.id)) {
                                      _selected.remove(task.id);
                                    } else {
                                      _selected.add(task.id);
                                    }
                                  }),
                                  onOpen: (task) => context.push(
                                    '${RouteNames.activity}/${task.draft.activityId}',
                                  ),
                                  onCancel: (task) => _cancel([task]),
                                  onQuery: (task) => ref
                                      .read(
                                        activityRegistrationQueueProvider
                                            .notifier,
                                      )
                                      .query(task),
                                ),
                                _QueueGroup(
                                  title: '处理记录',
                                  tasks: history,
                                  narrow: narrow,
                                  selecting: _selecting,
                                  selected: _selected,
                                  onToggleSelect: (task) => setState(() {
                                    if (_selected.contains(task.id)) {
                                      _selected.remove(task.id);
                                    } else {
                                      _selected.add(task.id);
                                    }
                                  }),
                                  onOpen: (task) => context.push(
                                    '${RouteNames.activity}/${task.draft.activityId}',
                                  ),
                                  onCancel: (task) => _cancel([task]),
                                  onQuery: (task) => ref
                                      .read(
                                        activityRegistrationQueueProvider
                                            .notifier,
                                      )
                                      .query(task),
                                ),
                              ],
                            ),
                    ),
                    if (!_noticeDismissed)
                      AnimatedPositioned(
                        duration: motionDuration,
                        curve: Curves.easeOutCubic,
                        left: narrow ? 16 : 20,
                        right: narrow ? 16 : 20,
                        bottom: noticeBottom,
                        child: ProtoFloatingNotice(
                          text: '仅本次运行有效，后台可能暂停；错过不补交，失败不自动重试。',
                          visible: _noticeVisible,
                          onClose: () => setState(() => _noticeVisible = false),
                          onHidden: () =>
                              setState(() => _noticeDismissed = true),
                        ),
                      ),
                  ],
                ),
              ),
              IgnorePointer(
                ignoring: !_selecting,
                child: ExcludeSemantics(
                  excluding: !_selecting,
                  child: AnimatedSwitcher(
                    duration: motionDuration,
                    transitionBuilder: (child, animation) => SizeTransition(
                      sizeFactor: animation,
                      alignment: Alignment.bottomCenter,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: _selecting
                        ? _QueueFooter(
                            active: cancellable,
                            selected: selected,
                            allSelected: allSelected,
                            onToggleSelectAll: () => setState(() {
                              if (allSelected) {
                                _selected.clear();
                              } else {
                                _selected.addAll(
                                  cancellable.map((task) => task.id),
                                );
                              }
                            }),
                            onCancelSelected: () => _cancel(selected),
                            onCancelAll: () => _cancel(cancellable),
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 队列分组（08 `_buildGroup`：3px 金色竖条 + 14px w650 标题 +
// 金色计数 + 50px 尾线；首组顶距 15，组间 21，头下 12）。
class _QueueGroup extends StatelessWidget {
  const _QueueGroup({
    required this.title,
    required this.tasks,
    required this.narrow,
    required this.selecting,
    required this.selected,
    required this.onToggleSelect,
    required this.onOpen,
    required this.onCancel,
    required this.onQuery,
    this.first = false,
  });

  final String title;
  final List<RegistrationTask> tasks;
  final bool narrow;
  final bool selecting;
  final Set<int> selected;
  final ValueChanged<RegistrationTask> onToggleSelect;
  final ValueChanged<RegistrationTask> onOpen;
  final ValueChanged<RegistrationTask> onCancel;
  final ValueChanged<RegistrationTask> onQuery;
  final bool first;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final tokens = context.protoTokens;
    return Padding(
      padding: EdgeInsets.only(top: first ? 15 : 21),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 15,
                  decoration: BoxDecoration(
                    color: tokens.queueGroupMark,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: tokens.queueGroupTitle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  '${tasks.length}',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.queueGroupCount,
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  width: 50,
                  height: 1,
                  margin: const EdgeInsets.only(left: 3),
                  color: tokens.queueGroupLine,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final task in tasks)
            _QueueCard(
              task: task,
              narrow: narrow,
              selecting: selecting,
              selected: selected.contains(task.id),
              onToggleSelect: () => onToggleSelect(task),
              onOpen: () => onOpen(task),
              onCancel: () => onCancel(task),
              onQuery: () => onQuery(task),
            ),
        ],
      ),
    );
  }
}

/// 任务卡片（08 `_buildCard`：minHeight 103；选中态浅橙底 + 圆角 10；
/// 其余底部分隔线；封面 132×76（窄屏 116×70），真实 coverUrl；
/// 标题 14 w650 最多两行；徽章 8px w500；报名/配置有效至两行；右侧「取消」/
/// 「查询结果」动作，左竖线分隔）。
/// 用户 2026-11-20：选中态只换底色，不改变任何几何（08 的横向外溢
/// 8px 已去掉，见 build 内注释）。
class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.task,
    required this.narrow,
    required this.selecting,
    required this.selected,
    required this.onToggleSelect,
    required this.onOpen,
    required this.onCancel,
    required this.onQuery,
  });

  final RegistrationTask task;
  final bool narrow;
  final bool selecting;
  final bool selected;
  final VoidCallback onToggleSelect;
  final VoidCallback onOpen;
  final VoidCallback onCancel;
  final VoidCallback onQuery;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final active = task.cancellable;
    final canQuery =
        task.status == RegistrationTaskStatus.uncertain ||
        task.status == RegistrationTaskStatus.processing;
    // 选中态只换底色（+ 圆角、去分隔线，均为绘制层），几何与未选中
    // 完全一致：外层横向 padding 恒为 8、内容 padding 恒为纵向 10。
    // 08 原型选中卡片会横向外溢 8px（外 padding 0、内 padding 8），
    // 实测它会让卡片整体宽 16px、视觉上像尺寸跳变；用户 2026-11-20
    // 要求选中 item 时不要有高度（尺寸）变化，故按用户要求去掉外溢。
    // 标题列宽、卡片高度在两种状态下逐像素相同（见 proto_batch4
    // 「queue selection keeps card size」回归测试）。
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        constraints: const BoxConstraints(minHeight: 103),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? tokens.queueItemSelectedFill : null,
          borderRadius: selected ? BorderRadius.circular(10) : null,
          border: selected
              ? null
              : Border(bottom: BorderSide(color: tokens.queueItemDivider)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: InkWell(
                onTap: () {
                  if (selecting && active) {
                    onToggleSelect();
                  } else {
                    onOpen();
                  }
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 封面取任务在 arm() 时随 Activity 存下的 coverUrl
                    //（真实图，AppNetworkImage 加载；活动本身无封面
                    // 或加载失败时显示原型底色 + 票根图标占位）。
                    ProtoPfCover(
                      coverUrl: task.coverUrl,
                      width: narrow ? 116 : 132,
                      height: narrow ? 70 : 76,
                      placeholderFill: tokens.queueCoverBg,
                      placeholderIconColor: tokens.queueLineIcon,
                    ),
                    SizedBox(width: narrow ? 8 : 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: ProtoTokens.fontFamily,
                              fontSize: narrow ? 12 : 14,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                              color: tokens.queueTitle,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                _QueueBadge(status: task.status),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    '${registrationRoleLabel(task.draft.role)} · ${task.draft.enrollWay == 1 ? '个人报名' : '团队报名'}${task.draft.teamName == null ? '' : ' · ${task.draft.teamName}'}',
                                    style: TextStyle(
                                      fontFamily: ProtoTokens.fontFamily,
                                      fontSize: narrow ? 10.5 : 11,
                                      height: 1.4,
                                      color: tokens.queueRole,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (active) ...[
                            _QueueLine(
                              icon: 'calendar',
                              text: '报名 ${_queueTime(task.opensAt)}',
                              narrow: narrow,
                            ),
                            _QueueLine(
                              icon: 'clock',
                              text:
                                  '配置有效至 ${_queueTime(task.draft.updatedAt.add(const Duration(hours: 24)))}',
                              narrow: narrow,
                            ),
                          ] else
                            _QueueLine(
                              icon: 'help',
                              text:
                                  task.message != null &&
                                      task.message!.isNotEmpty
                                  ? task.message!
                                  : (task.status ==
                                            RegistrationTaskStatus.succeeded
                                        ? '已成功报名'
                                        : task.label),
                              narrow: narrow,
                              message: true,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (active)
              _QueueItemAction(label: '取消', onPressed: onCancel)
            else if (canQuery)
              _QueueItemAction(label: '查询结果', onPressed: onQuery),
          ],
        ),
      ),
    );
  }
}

/// 状态徽章（08 `queueBadgeClass`：成功/错误/不确定/静默/等待五档；
// 上下内边距 1.5、字号 8 w500，用户验收值）。
class _QueueBadge extends StatelessWidget {
  const _QueueBadge({required this.status});

  final RegistrationTaskStatus status;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final (fill, color) = switch (status) {
      RegistrationTaskStatus.succeeded => (
        tokens.queueBadgeSuccessFill,
        tokens.queueBadgeSuccessText,
      ),
      RegistrationTaskStatus.failed ||
      RegistrationTaskStatus.missed ||
      RegistrationTaskStatus.expired => (
        tokens.queueBadgeErrorFill,
        tokens.queueBadgeErrorText,
      ),
      RegistrationTaskStatus.uncertain ||
      RegistrationTaskStatus.processing ||
      RegistrationTaskStatus.submitting => (
        tokens.queueBadgeUncertainFill,
        tokens.queueBadgeUncertainText,
      ),
      RegistrationTaskStatus.canceled => (
        tokens.queueBadgeMutedFill,
        tokens.queueBadgeMutedText,
      ),
      _ => (tokens.queueBadgeWaitingFill, tokens.queueBadgeWaitingText),
    };
    final label = switch (status) {
      RegistrationTaskStatus.waiting => '等待开启',
      RegistrationTaskStatus.queued => '排队中',
      RegistrationTaskStatus.validating => '校验中',
      RegistrationTaskStatus.submitting => '提交中',
      RegistrationTaskStatus.processing => '处理中',
      RegistrationTaskStatus.uncertain => '结果待确认',
      RegistrationTaskStatus.succeeded => '报名成功',
      RegistrationTaskStatus.failed => '未完成',
      RegistrationTaskStatus.canceled => '已取消',
      RegistrationTaskStatus.expired => '配置已过期',
      RegistrationTaskStatus.missed => '已错过开启',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 8,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

/// 卡片信息行（08 `_buildLine`：图标 13 + 间隔 5；文字 10.5px，
// 窄屏 9.5；消息行顶距 7，其余 4）。
class _QueueLine extends StatelessWidget {
  const _QueueLine({
    required this.icon,
    required this.text,
    required this.narrow,
    this.message = false,
  });

  final String icon;
  final String text;
  final bool narrow;
  final bool message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: EdgeInsets.only(top: message ? 7 : 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: ProtoIcon(icon, size: 13, color: tokens.queueLineIcon),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: narrow ? 9.5 : 10.5,
                height: 1.4,
                color: message ? tokens.queueMessage : tokens.queueLine,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 卡片右侧动作（08 `_buildItemAction`：左竖线分隔，标签 11px）。
class _QueueItemAction extends StatelessWidget {
  const _QueueItemAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      margin: const EdgeInsets.only(left: 3.5),
      padding: const EdgeInsets.only(left: 5),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: tokens.queueItemActionBorder)),
      ),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.only(left: 4),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 11,
            color: tokens.queueItemActionText,
          ),
        ),
      ),
    );
  }
}

/// 底部工具栏 + 浮动提示（08 `_buildFooter`：提示在底部栏上方 8px，
// 在流布局、200ms 淡入淡出；工具栏高 50，flex 95/72/100/100，
// 按钮间 1×22 竖线分隔）。
class _QueueFooter extends StatelessWidget {
  const _QueueFooter({
    required this.active,
    required this.selected,
    required this.allSelected,
    required this.onToggleSelectAll,
    required this.onCancelSelected,
    required this.onCancelAll,
  });

  final List<RegistrationTask> active;
  final List<RegistrationTask> selected;
  final bool allSelected;
  final VoidCallback onToggleSelectAll;
  final VoidCallback onCancelSelected;
  final VoidCallback onCancelAll;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(
            13,
            0,
            13,
            math.max(17, MediaQuery.of(context).padding.bottom),
          ),
          decoration: BoxDecoration(
            color: tokens.queueFooterFill,
            border: Border(top: BorderSide(color: tokens.queueFooterBorder)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x093D2F1C),
                blurRadius: 20,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: SizedBox(
            height: 50,
            child: Row(
              children: [
                Flexible(
                  flex: 95,
                  child: Center(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: ProtoTokens.fontFamily,
                          color: tokens.queueCount,
                        ),
                        children: [
                          const TextSpan(text: '已选 '),
                          TextSpan(
                            text: '${selected.length}',
                            style: TextStyle(color: tokens.queueCountB),
                          ),
                          const TextSpan(text: ' 项'),
                        ],
                      ),
                    ),
                  ),
                ),
                _ToolbarDivider(tokens: tokens),
                Flexible(
                  flex: 72,
                  child: _ToolbarButton(
                    label: allSelected ? '取消全选' : '全选',
                    enabled: active.isNotEmpty,
                    onPressed: onToggleSelectAll,
                  ),
                ),
                _ToolbarDivider(tokens: tokens),
                Flexible(
                  flex: 100,
                  child: _ToolbarButton(
                    label: '取消所选',
                    enabled: selected.isNotEmpty,
                    onPressed: onCancelSelected,
                  ),
                ),
                _ToolbarDivider(tokens: tokens),
                Flexible(
                  flex: 100,
                  child: _ToolbarButton(
                    label: '取消全部',
                    enabled: active.isNotEmpty,
                    onPressed: onCancelAll,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider({required this.tokens});

  final ProtoTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      color: tokens.queueToolbarBtnDivider,
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Center(
      child: TextButton(
        onPressed: enabled ? onPressed : null,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 3),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 11,
            color: enabled
                ? tokens.queueToolbarBtn
                : tokens.queueToolbarBtnDisabled,
          ),
        ),
      ),
    );
  }
}

/// 报名时间文案（08 `queueTime` + `formatDateTime`：空为“待定”，
// 格式 “M月d日 HH:mm”）。
String _queueTime(DateTime? t) {
  if (t == null) return '待定';
  final value = t.toLocal();
  final hh = value.hour.toString().padLeft(2, '0');
  final mm = value.minute.toString().padLeft(2, '0');
  return '${value.month}月${value.day}日 $hh:$mm';
}
