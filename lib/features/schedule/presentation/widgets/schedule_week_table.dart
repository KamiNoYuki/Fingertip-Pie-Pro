// 周课表 7×6 网格（08 `widgets/schedule_grid.dart` 1:1）。
//
// 列：44px 时间列 + 7 列；45px 表头，时段行按内容和可用高度展开。
// 单格：调色板底 + 左侧点缀条；多格显示“N项安排”；空格点按新增；
// 今天列头/空格高亮 scheduleTodayFill。
//
// 与 08 的不同（正式规则优先）：周次/日期/今天按正式学期与真实日期算
// （C12：周条是动态 lastWeek；C13：统计按所选周算）；配色走正式
// SchedulePalette 根据整学期课程和周次分配色组。
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../domain/schedule_calendar.dart';
import 'schedule_entry_card.dart';
import 'schedule_palette.dart';
import 'schedule_style.dart';

class ScheduleWeekTable extends StatelessWidget {
  const ScheduleWeekTable({
    super.key,
    required this.data,
    required this.week,
    this.minimumHeight = 0,
    required this.palette,
    required this.onEntry,
    required this.onEmpty,
    required this.onCell,
  });
  final ScheduleData data;
  final int week;
  final double minimumHeight;
  final SchedulePalette palette;
  final ValueChanged<ScheduleEntry> onEntry;
  final void Function(int day, int slot) onEmpty;
  final void Function(int day, int slot) onCell;

  bool _isToday(int day) {
    final now = DateTime.now();
    final date = ScheduleCalendar.dateAt(data.term, week, day);
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final entries = data.inWeek(week);
    final month = ScheduleCalendar.dateAt(data.term, week, 1).month;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minimumHeight),
      child: _WeekTableLayout(
        children: [
          Row(
            children: [
              SizedBox(
                width: ScheduleMetrics.gridTimeWidth,
                height: ScheduleMetrics.gridHeaderHeight,
                child: Center(
                  child: Text(
                    '$month月',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: ScheduleMetrics.gridGap),
              for (var day = 1; day <= 7; day++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: day == 7 ? 0 : ScheduleMetrics.gridGap,
                    ),
                    child: _ColHead(
                      day: day,
                      week: week,
                      data: data,
                      today: _isToday(day),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: ScheduleMetrics.gridRowGap),
          for (var slot = 1; slot <= 6; slot++) ...[
            if (slot == 3 || slot == 5) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 2),
                child: SizedBox(
                  width: double.infinity,
                  height: ScheduleMetrics.periodDividerHeight,
                  child: CustomPaint(painter: _PeriodDividerPainter()),
                ),
              ),
              const SizedBox(height: ScheduleMetrics.gridRowGap),
            ],
            LayoutId(
              id: slot,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: ScheduleMetrics.gridMinRowHeight,
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: ScheduleMetrics.gridTimeWidth,
                        child: _TimeCell(slot: slot),
                      ),
                      const SizedBox(width: ScheduleMetrics.gridGap),
                      for (var day = 1; day <= 7; day++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: day == 7 ? 0 : ScheduleMetrics.gridGap,
                            ),
                            // 格子 key 保留：旧测试用它定位格子做尺寸 sweep。
                            child: KeyedSubtree(
                              key: ValueKey('schedule-cell-$day-$slot'),
                              child: _Cell(
                                entries: entries
                                    .where((e) => e.x == day && e.y == slot)
                                    .toList(),
                                day: day,
                                slot: slot,
                                today: _isToday(day),
                                palette: palette,
                                onEmpty: onEmpty,
                                onEntry: onEntry,
                                onCell: onCell,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (slot < 6) const SizedBox(height: ScheduleMetrics.gridRowGap),
          ],
        ],
      ),
    );
  }
}

class _WeekTableLayout extends MultiChildRenderObjectWidget {
  const _WeekTableLayout({required super.children});

  @override
  RenderBox createRenderObject(BuildContext context) => _RenderWeekTable();
}

class _RenderWeekTable extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MultiChildLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MultiChildLayoutParentData> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MultiChildLayoutParentData) {
      child.parentData = MultiChildLayoutParentData();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final rowConstraints = BoxConstraints.tightFor(width: width);
    var height = 0.0;
    visitChildren((child) {
      height += (child as RenderBox).getDryLayout(rowConstraints).height;
    });
    return constraints.constrain(Size(width, height));
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final rowConstraints = BoxConstraints.tightFor(width: width);
    final slotHeights = <double>[];
    var fixedHeight = 0.0;
    var naturalHeight = 0.0;
    var child = firstChild;
    while (child != null) {
      child.layout(rowConstraints, parentUsesSize: true);
      final data = child.parentData! as MultiChildLayoutParentData;
      final height = child.size.height;
      naturalHeight += height;
      if (data.id == null) {
        fixedHeight += height;
      } else {
        slotHeights.add(height);
      }
      child = data.nextSibling;
    }

    // Give tall rows their natural height first and share the remaining space
    // among the shorter rows. The viewport handles any excess natural height.
    var slotFloor = 0.0;
    if (constraints.minHeight > naturalHeight) {
      var remaining = constraints.minHeight - fixedHeight;
      slotHeights.sort();
      for (var i = slotHeights.length - 1; i >= 0; i--) {
        slotFloor = remaining / (i + 1);
        if (slotHeights[i] <= slotFloor) break;
        remaining -= slotHeights[i];
      }
    }

    var top = 0.0;
    child = firstChild;
    while (child != null) {
      final data = child.parentData! as MultiChildLayoutParentData;
      if (data.id != null && child.size.height < slotFloor) {
        // A minimum lets content changes invalidate the table's layout.
        // A tight height makes the row a relayout boundary.
        child.layout(
          rowConstraints.copyWith(minHeight: slotFloor),
          parentUsesSize: true,
        );
      }
      data.offset = Offset(0, top);
      top += child.size.height;
      child = data.nextSibling;
    }
    size = constraints.constrain(Size(width, top));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

class _PeriodDividerPainter extends CustomPainter {
  const _PeriodDividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const dashLength = ScheduleMetrics.periodDividerDashLength;
    const stride = dashLength + ScheduleMetrics.periodDividerDashGap;
    final paint = Paint()..color = ScheduleMetrics.periodDividerColor;
    for (var x = 0.0; x < size.width; x += stride) {
      canvas.drawRect(
        Rect.fromLTRB(x, 0, math.min(x + dashLength, size.width), size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PeriodDividerPainter oldDelegate) => false;
}

class _ColHead extends StatelessWidget {
  const _ColHead({
    required this.day,
    required this.week,
    required this.data,
    required this.today,
  });
  final int day;
  final int week;
  final ScheduleData data;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final date = ScheduleCalendar.dateAt(data.term, week, day);
    return Container(
      height: ScheduleMetrics.gridHeaderHeight,
      decoration: BoxDecoration(
        color: today ? tokens.scheduleTodayFill : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              ScheduleCalendar.weekdays[day - 1],
              softWrap: false,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                color: today
                    ? tokens.scheduleTodayText2
                    : tokens.scheduleColHead,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${date.day}',
              softWrap: false,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: today
                    ? tokens.scheduleTodayText2
                    : tokens.scheduleColHead,
              ),
            ),
            if (today)
              Container(
                height: 2,
                width: 14,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: tokens.scheduleTodayUnderline,
                  borderRadius: BorderRadius.circular(2),
                ),
              )
            else
              const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}

class _TimeCell extends StatelessWidget {
  const _TimeCell({required this.slot});
  final int slot;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final parts = ScheduleCalendar.times[slot - 1].split('–');
    // 空间较紧时按比例缩放节次与时间。
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${slot * 2 - 1}–${slot * 2}',
            softWrap: false,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: tokens.scheduleTimeText,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${parts[0]}\n${parts[1]}',
            softWrap: false,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 10,
              color: tokens.scheduleTimeSub,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.entries,
    required this.day,
    required this.slot,
    required this.today,
    required this.palette,
    required this.onEmpty,
    required this.onEntry,
    required this.onCell,
  });
  final List<ScheduleEntry> entries;
  final int day;
  final int slot;
  final bool today;
  final SchedulePalette palette;
  final void Function(int day, int slot) onEmpty;
  final ValueChanged<ScheduleEntry> onEntry;
  final void Function(int day, int slot) onCell;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    if (entries.isEmpty) {
      return Material(
        color: today ? tokens.scheduleTodayFill : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onEmpty(day, slot),
          child: const SizedBox.shrink(),
        ),
      );
    }
    final first = entries.first;
    final colors = palette.forEntry(
      first,
      dark: Theme.of(context).brightness == Brightness.dark,
    );
    if (entries.length == 1) {
      return ScheduleTile(
        entry: first,
        colors: colors,
        title: entries.first.title,
        subtitle: entries.first.location.isEmpty
            ? '未填写地点'
            : entries.first.location,
        centerSubtitle: entries.first.agenda == null,
        showPersonalTag: entries.first.agenda != null,
        onTap: () => onEntry(entries.first),
      );
    }
    return ScheduleTile(
      entry: first,
      colors: colors,
      title: '${entries.length}项安排',
      subtitle: '${entries.first.title}等',
      showPersonalTag: false,
      onTap: () => onCell(day, slot),
    );
  }
}

/// 周表格子，含调色板底、左侧点缀条及标题/地点。
class ScheduleTile extends StatelessWidget {
  const ScheduleTile({
    super.key,
    required this.entry,
    required this.colors,
    required this.title,
    required this.subtitle,
    required this.showPersonalTag,
    required this.onTap,
    this.centerSubtitle = false,
  });
  final ScheduleEntry entry;
  final ScheduleEntryColors colors;
  final String title;
  final String subtitle;
  final bool showPersonalTag;
  final VoidCallback onTap;
  final bool centerSubtitle;

  @override
  Widget build(BuildContext context) {
    final subtitleText = Text(
      subtitle,
      textAlign: centerSubtitle ? TextAlign.center : null,
      style: TextStyle(
        fontFamily: ProtoTokens.fontFamily,
        fontSize: 10,
        color: colors.foreground,
        height: 1.15,
      ),
    );
    return ScheduleEntryCard(
      colors: colors,
      radius: ScheduleMetrics.tileRadius,
      onTap: onTap,
      accentWidth: entry.agenda == null
          ? ScheduleMetrics.entryAccentWidth
          : ScheduleMetrics.personalTileAccentWidth,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5, 5, 3, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showPersonalTag)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '个人',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: colors.foreground,
                    height: 1.1,
                  ),
                ),
              ),
            Text(
              title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colors.foreground,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 3),
            if (centerSubtitle)
              // 补齐外层左右相差的 2dp，让换行地点也按整格对齐。
              Padding(
                padding: const EdgeInsets.only(right: 2),
                child: SizedBox(
                  width: double.infinity,
                  child: subtitleText,
                ),
              )
            else
              subtitleText,
          ],
        ),
      ),
    );
  }
}
