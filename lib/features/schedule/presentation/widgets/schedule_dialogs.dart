// 日程弹窗：详情 / 多项格 / 删除确认（08 `widgets/schedule_dialogs.dart` 1:1）。
//
// 详情：课程只读“知道了”，个人日程可删除/编辑；
// 多项格先列出全部条目再进详情；删除走确认弹窗。
//
// 与 08 的不同（正式规则优先）：删除走真实 provider（onDelete 返回 null
// 表示成功、返回文案表示失败，失败时留在确认框内显示）；取消删除后按
// 08 重新打开详情；教学周用正式 `ScheduleCalendar.formatWeeks` 区间合并。
import 'package:flutter/material.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/foundation/app_button.dart';
import '../../../../shared/widgets/escape_pop.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../domain/schedule_calendar.dart';
import 'schedule_entry_card.dart';
import 'schedule_palette.dart';
import 'schedule_style.dart';

Future<void> showScheduleDetail(
  BuildContext context,
  ScheduleEntry entry,
  SchedulePalette palette, {
  required VoidCallback onEdit,
  required Future<String?> Function() onDelete,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: context.protoTokens.scheduleOverlay,
    barrierDismissible: false,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: dialogContext.protoTokens.scheduleDetailDialogFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ScheduleMetrics.dialogRadius),
      ),
      child: _ScheduleDetailDialog(
        entry: entry,
        colors: palette.forEntry(
          entry,
          dark: Theme.of(dialogContext).brightness == Brightness.dark,
        ),
        onEdit: onEdit,
        onDelete: onDelete,
        onReopenDetail: () => showScheduleDetail(
          context,
          entry,
          palette,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
      ),
    ),
  );
}

class _ScheduleDetailDialog extends StatelessWidget {
  const _ScheduleDetailDialog({
    required this.entry,
    required this.colors,
    required this.onEdit,
    required this.onDelete,
    required this.onReopenDetail,
  });
  final ScheduleEntry entry;
  final ScheduleEntryColors colors;
  final VoidCallback onEdit;
  final Future<String?> Function() onDelete;
  final VoidCallback onReopenDetail;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;
    return EscapePop(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: maxHeight > 720 ? 720 : maxHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DetailTop(entry: entry, colors: colors),
            // Flexible（松约束）而非 Expanded：内容短时滚动区不撑满
            // ConstrainedBox 的最大高度，否则底部出现大片留白把对话框拉长。
            Flexible(
              child: SingleChildScrollView(
                // 08 `.detail-body` 列表 margin-top 5。
                padding: const EdgeInsets.fromLTRB(23, 5, 23, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 时间行与其他行同样式（用户 2026-11-20 决定）：不要
                    // 08 `.is-detail .detail-time` 的浅色圆角框卡片
                    //（背景 #faf7f1、边框 #f2ede3、圆角 11），直接用
                    // 普通 `_DetailRow`（11px 行距 + 底边分隔线）。
                    _DetailRow(
                      colors: colors,
                      isCourse: entry.agenda == null,
                      icon: 'schClock',
                      label: '时间',
                      value:
                          '${ScheduleCalendar.weekdays[entry.x - 1]} · ${ScheduleCalendar.periods(entry.y)}',
                      sub: ScheduleCalendar.times[entry.y - 1],
                    ),
                    _DetailRow(
                      colors: colors,
                      isCourse: entry.agenda == null,
                      icon: 'schPin',
                      label: '地点',
                      value: entry.location.isEmpty ? '未填写地点' : entry.location,
                    ),
                    if (entry.agenda == null)
                      _DetailRow(
                        colors: colors,
                        isCourse: true,
                        icon: 'schPerson',
                        label: '教师',
                        value: entry.teacher ?? '暂无教师信息',
                      ),
                    if (entry.agenda == null)
                      _DetailRow(
                        colors: colors,
                        isCourse: true,
                        icon: 'classroom',
                        label: '班级',
                        value: entry.details.isEmpty ? '未填写' : entry.details,
                      ),
                    _DetailRow(
                      colors: colors,
                      isCourse: entry.agenda == null,
                      icon: 'schCalendar',
                      label: '教学周',
                      value: ScheduleCalendar.formatWeeks(entry.weeks),
                      // 无备注时教学周为末行，无底边。
                      isLast: entry.details.isEmpty,
                    ),
                    if (entry.agenda != null && entry.details.isNotEmpty)
                      _DetailRow(
                        colors: colors,
                        isCourse: false,
                        icon: 'note',
                        label: '备注',
                        value: entry.details,
                        // 备注在末行，无底边。
                        isLast: true,
                      ),
                  ],
                ),
              ),
            ),
            _DetailFooter(
              entry: entry,
              colors: colors,
              onEdit: onEdit,
              onDelete: onDelete,
              onReopenDetail: onReopenDetail,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailTop extends StatelessWidget {
  const _DetailTop({required this.entry, required this.colors});
  final ScheduleEntry entry;
  final ScheduleEntryColors colors;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final isCourse = entry.agenda == null;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final eyebrowColor = isCourse
        ? colors.foreground
        : tokens.scheduleDetailEyebrow;
    final titleColor = isCourse
        ? colors.foreground
        : tokens.scheduleDetailTitle;
    final closeColor = dark
        ? tokens.scheduleEditorCloseText
        : const Color(0xFF747570);
    return Container(
      decoration: BoxDecoration(
        color: tokens.scheduleDetailTopFill,
        border: Border(
          bottom: BorderSide(color: tokens.scheduleDetailTopBorder),
        ),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ScheduleMetrics.dialogRadius),
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(23, 21, 23, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      isCourse ? '课程详情' : '个人日程',
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: eyebrowColor,
                        letterSpacing: 0.02 * 11,
                        height: 16 / 11,
                      ),
                    ),
                  ],
                ),
                // 08 `.detail-top` 精修层：h2 21px、与眉标间距 8、
                // 右留白 36、行高 1.35。
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 36),
                  child: Text(
                    entry.title,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isCourse ? '本学期课程安排' : '我的日程安排',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 11,
                    color: tokens.scheduleDetailCaption,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            // 08 精修层：关闭 right 14、top 12、颜色 #747570。
            right: 14,
            top: 12,
            child: SizedBox(
              width: 40,
              height: 40,
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.of(context).pop(),
                tooltip: '关闭详情',
                icon: ProtoIcon(
                  'close',
                  size: 19,
                  color: isCourse ? colors.foreground : closeColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.sub,
    required this.colors,
    this.isCourse = false,
    this.isLast = false,
  });
  final String icon;
  final String label;
  final String value;
  final String? sub;

  final ScheduleEntryColors colors;
  final bool isCourse;

  /// 是否为列表末行：08 `.detail-row:last-child{border-bottom:0}`。
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final iconFill = isCourse
        ? colors.background
        : tokens.scheduleDetailIconFill;
    final iconText = isCourse
        ? colors.foreground
        : tokens.scheduleDetailIconText;
    return Container(
      // 08 `.detail-row` 普通行 11px；末行无底边。
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: Border(
          bottom: isLast
              ? BorderSide.none
              : BorderSide(color: tokens.scheduleDetailRowBorder),
        ),
      ),
      child: Row(
        // 08 `.is-detail .detail-row`：align-items: center、gap 12。
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconFill,
              // 08 精修层图标圆角 9。
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: ProtoIcon(icon, size: 18, color: iconText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 11,
                    color: tokens.scheduleDetailLabel,
                    // 08 精修层 label 行高 1.35。
                    height: 1.35,
                  ),
                ),
                // 08 精修层 value margin-top 3。
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.scheduleDetailValue,
                    // 08 精修层 value 行高 1.45。
                    height: 1.45,
                  ),
                ),
                if (sub != null) ...[
                  // 08 精修层 sub margin-top 2。
                  const SizedBox(height: 2),
                  Text(
                    sub!,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 12,
                      color: tokens.scheduleDetailSub,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailFooter extends StatelessWidget {
  const _DetailFooter({
    required this.entry,
    required this.colors,
    required this.onEdit,
    required this.onDelete,
    required this.onReopenDetail,
  });
  final ScheduleEntry entry;
  final ScheduleEntryColors colors;
  final VoidCallback onEdit;
  final Future<String?> Function() onDelete;
  final VoidCallback onReopenDetail;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isCourse = entry.agenda == null;
    return Container(
      // 08 `.detail-footer` 生效值 13px 23px 17px。
      padding: const EdgeInsets.fromLTRB(23, 13, 23, 17),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: tokens.scheduleDetailFooterBorder),
        ),
      ),
      child: Row(
        children: [
          if (!isCourse) ...[
            Expanded(
              flex: 10,
              child: _FooterButton(
                label: '删除日程',
                background: dark
                    ? tokens.scheduleEditorFieldFill
                    : Colors.white,
                foreground: tokens.scheduleDetailDelete,
                border: tokens.scheduleDetailDeleteBorder,
                onTap: () {
                  Navigator.of(context).pop();
                  showScheduleConfirmDelete(
                    context,
                    entry,
                    onDelete: onDelete,
                    onReopenDetail: onReopenDetail,
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 16,
              child: _FooterButton(
                label: '编辑日程',
                background: tokens.scheduleDetailActionFill,
                foreground: Colors.white,
                border: tokens.scheduleDetailActionBorder,
                onTap: () {
                  Navigator.of(context).pop();
                  onEdit();
                },
              ),
            ),
          ] else
            Expanded(
              flex: 16,
              child: _FooterButton(
                label: '知道了',
                background: dark ? colors.background : colors.foreground,
                foreground: dark ? colors.foreground : colors.background,
                border: dark ? colors.accent : colors.foreground,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
        ],
      ),
    );
  }
}

class _FooterButton extends StatelessWidget {
  const _FooterButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.border,
    required this.onTap,
  });
  final String label;
  final Color background;
  final Color foreground;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppButton.dialog(
      label: label,
      onPressed: onTap,
      background: background,
      foreground: foreground,
      border: border,
      labelStyle: const TextStyle(
        fontSize: 13,
        fontFamily: ProtoTokens.fontFamily,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

Future<void> showScheduleCellDialog(
  BuildContext context,
  List<ScheduleEntry> items,
  SchedulePalette palette, {
  required ValueChanged<ScheduleEntry> onEntry,
}) {
  final first = items.first;
  return showDialog<void>(
    context: context,
    barrierColor: context.protoTokens.scheduleOverlay,
    barrierDismissible: false,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: context.protoTokens.scheduleDialogFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ScheduleMetrics.dialogRadius),
      ),
      child: EscapePop(
        // 08 `.sch-dialog{max-height:85%}` 可滚动。
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${ScheduleCalendar.weekdays[first.x - 1]} ${ScheduleCalendar.periods(first.y)} · ${items.length}项安排',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 17,
                      // 08 `.sch-dialog h2` 无字重，即 400。
                      fontWeight: FontWeight.w400,
                      color: context.protoTokens.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final entry in items)
                    _CellItem(
                      entry: entry,
                      colors: palette.forEntry(
                        entry,
                        dark: Theme.of(context).brightness == Brightness.dark,
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        onEntry(entry);
                      },
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _GenericButton(
                        label: '关闭',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CellItem extends StatelessWidget {
  const _CellItem({
    required this.entry,
    required this.colors,
    required this.onTap,
  });
  final ScheduleEntry entry;
  final ScheduleEntryColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ScheduleEntryCard(
        colors: colors,
        radius: ScheduleMetrics.agendaRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 9, 10, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.agenda == null
                    ? entry.title
                    : '${entry.title} · 个人日程',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.foreground,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.location.isEmpty ? '未填写地点' : entry.location,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  color: colors.foreground,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showScheduleConfirmDelete(
  BuildContext context,
  ScheduleEntry entry, {
  required Future<String?> Function() onDelete,
  required VoidCallback onReopenDetail,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: context.protoTokens.scheduleOverlay,
    barrierDismissible: false,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: context.protoTokens.scheduleDialogFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ScheduleMetrics.dialogRadius),
      ),
      child: EscapePop(
        child: _ConfirmDeleteBody(
          entry: entry,
          onDelete: onDelete,
          onReopenDetail: onReopenDetail,
        ),
      ),
    ),
  );
}

class _ConfirmDeleteBody extends StatefulWidget {
  const _ConfirmDeleteBody({
    required this.entry,
    required this.onDelete,
    required this.onReopenDetail,
  });
  final ScheduleEntry entry;
  final Future<String?> Function() onDelete;
  final VoidCallback onReopenDetail;

  @override
  State<_ConfirmDeleteBody> createState() => _ConfirmDeleteBodyState();
}

class _ConfirmDeleteBodyState extends State<_ConfirmDeleteBody> {
  bool _deleting = false;
  String? _error;

  Future<void> _confirm() async {
    if (_deleting) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    final error = await widget.onDelete();
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _deleting = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '删除这条日程？',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 17,
              // 08 `.sch-dialog h2` 无字重，即 400。
              fontWeight: FontWeight.w400,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            '“${widget.entry.title}”将在所有选定教学周中删除。',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 13,
              color: tokens.scheduleDialogText,
              height: 1.6,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 9),
            Text(
              _error!,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                color: tokens.scheduleEditorError,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _GenericButton(
                label: '取消',
                onTap: _deleting
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        widget.onReopenDetail();
                      },
              ),
              const SizedBox(width: 8),
              _GenericButton(
                label: _deleting ? '删除中…' : '删除',
                danger: true,
                onTap: _deleting ? null : _confirm,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GenericButton extends StatelessWidget {
  const _GenericButton({
    required this.label,
    required this.onTap,
    this.danger = false,
  });
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return AppButton.dialog(
      label: label,
      onPressed: onTap,
      height: 40,
      radius: 8,
      horizontalPadding: 12,
      background: Theme.of(context).brightness == Brightness.dark
          ? tokens.scheduleEditorFieldFill
          : Colors.white,
      foreground: danger
          ? tokens.scheduleEditorError
          : tokens.scheduleGenericText,
      border: tokens.scheduleGenericBorder,
      labelStyle: const TextStyle(
        fontSize: 13,
        fontFamily: ProtoTokens.fontFamily,
      ),
    );
  }
}
