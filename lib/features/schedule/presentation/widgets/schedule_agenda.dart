// 日程视图（08 `widgets/schedule_agenda.dart` 1:1）：按星期分组的列表。
//
// 每组标题“周三 11月18日 · 今天”+“N 项安排”；
// 条目为调色板底 + 左侧 3px 点缀条；无安排显示“这天没有安排”。
//
// 与 08 的不同（正式规则优先）：日期/今天按正式学期与真实日期算。
import 'package:flutter/material.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../domain/schedule_calendar.dart';
import 'schedule_entry_card.dart';
import 'schedule_palette.dart';
import 'schedule_style.dart';

class ScheduleAgenda extends StatelessWidget {
  const ScheduleAgenda({
    super.key,
    required this.data,
    required this.week,
    required this.palette,
    required this.dayKeys,
    required this.onEntry,
  });
  final ScheduleData data;
  final int week;
  final SchedulePalette palette;
  final Map<int, GlobalKey> dayKeys;
  final ValueChanged<ScheduleEntry> onEntry;

  @override
  Widget build(BuildContext context) {
    final entries = data.inWeek(week);
    return Column(
      children: [
        for (var day = 1; day <= 7; day++)
          _AgendaDay(
            key: dayKeys[day],
            data: data,
            day: day,
            week: week,
            items: entries.where((e) => e.x == day).toList(),
            palette: palette,
            onEntry: onEntry,
          ),
      ],
    );
  }
}

class _AgendaDay extends StatelessWidget {
  const _AgendaDay({
    super.key,
    required this.data,
    required this.day,
    required this.week,
    required this.items,
    required this.palette,
    required this.onEntry,
  });
  final ScheduleData data;
  final int day;
  final int week;
  final List<ScheduleEntry> items;
  final SchedulePalette palette;
  final ValueChanged<ScheduleEntry> onEntry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final date = ScheduleCalendar.dateAt(data.term, week, day);
    final isToday =
        date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
    return Padding(
      // 08 `.sch-agenda-day{margin-bottom:15px}` +
      // `.sch-agenda-heading{margin:4px 0 8px}`：组间 19px。
      padding: const EdgeInsets.only(top: 4, bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  '${ScheduleCalendar.weekdays[day - 1]} ${date.month}月${date.day}日${isToday ? ' · 今天' : ''}',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
              ),
              Text(
                '${items.length} 项安排',
                key: ValueKey('schedule-day-count-$day'),
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  color: tokens.scheduleAgendaLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Text(
              '这天没有安排',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                color: tokens.scheduleAgendaLabel,
              ),
            )
          else
            for (final entry in items)
              _AgendaItem(
                entry: entry,
                colors: palette.forEntry(entry, dark: dark),
                onTap: () => onEntry(entry),
              ),
        ],
      ),
    );
  }
}

class _AgendaItem extends StatelessWidget {
  const _AgendaItem({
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
                '${ScheduleCalendar.periods(entry.y)} · ${ScheduleCalendar.times[entry.y - 1]} · ${entry.location.isEmpty ? '未填写地点' : entry.location}',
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
