import '../data/models/schedule_models.dart';

/// Documented client timetable (not a server calendar or holiday guarantee).
abstract final class ScheduleCalendar {
  static const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  static const times = [
    '08:00–09:40',
    '10:05–11:45',
    '14:00–15:40',
    '16:05–17:45',
    '19:00–20:40',
    '20:50–22:30',
  ];
  static String periods(int slot) => '第${slot * 2 - 1}–${slot * 2}节';

  /// 08 `formatDetailWeeks`：区间合并，如“第1–3周、第5周、第10–12周”。
  static String formatWeeks(List<int> weeks) {
    final sorted = weeks.toSet().where((w) => w > 0).toList()..sort();
    if (sorted.isEmpty) return '未设置';
    final ranges = <String>[];
    var start = sorted.first;
    var last = start;
    void push() {
      ranges.add(start == last ? '第$start周' : '第$start–$last周');
    }

    for (final w in sorted.skip(1)) {
      if (w == last + 1) {
        last = w;
        continue;
      }
      push();
      start = w;
      last = w;
    }
    push();
    return ranges.join('、');
  }

  static DateTime start(TermInfo term) {
    final parts = term.startDate.split('-').map(int.parse).toList();
    if (parts.length != 3) throw const FormatException('学期日期格式异常');
    final date = DateTime.utc(parts[0], parts[1], parts[2]);
    if (date.year != parts[0] ||
        date.month != parts[1] ||
        date.day != parts[2]) {
      throw const FormatException('学期日期无效');
    }
    return date;
  }

  static int weekAt(TermInfo term, DateTime now) =>
      (DateTime.utc(
                now.year,
                now.month,
                now.day,
              ).difference(start(term)).inDays /
              7)
          .floor() +
      1;
  static DateTime dateAt(TermInfo term, int week, int day) =>
      start(term).add(Duration(days: (week - 1) * 7 + day - 1));
}

class ScheduleEntry {
  const ScheduleEntry({
    required this.title,
    required this.location,
    required this.details,
    required this.x,
    required this.y,
    required this.weeks,
    this.teacher,
    this.agenda,
  });
  factory ScheduleEntry.course(SchoolCourse c) => ScheduleEntry(
    title: c.name,
    location: c.location,
    details: c.classes,
    teacher: c.teacher,
    x: c.x,
    y: c.y,
    weeks: c.z,
  );
  factory ScheduleEntry.user(UserSchedule s) => ScheduleEntry(
    title: s.title,
    location: s.location,
    details: s.details,
    x: s.x,
    y: s.y,
    weeks: s.z,
    agenda: s,
  );
  final String title, location, details;
  final String? teacher;
  final int x, y;
  final List<int> weeks;
  final UserSchedule? agenda;
}

class ScheduleData {
  ScheduleData({
    required this.term,
    required this.courses,
    required this.agendas,
  }) {
    ScheduleCalendar.start(term);
    entries = List.unmodifiable([
      ...courses.map(ScheduleEntry.course),
      ...agendas.map(ScheduleEntry.user),
    ]);
  }
  final TermInfo term;
  final List<SchoolCourse> courses;
  final List<UserSchedule> agendas;
  late final List<ScheduleEntry> entries;
  int? get teachingWeeks {
    final weeks = courses.expand((course) => course.z);
    return weeks.isEmpty ? null : weeks.reduce((a, b) => a > b ? a : b);
  }

  int get lastWeek => entries.fold(
    teachingWeeks ?? 20,
    (max, entry) =>
        entry.weeks.fold(max, (max, week) => week > max ? week : max),
  );
  List<ScheduleEntry> inWeek(int week) =>
      entries.where((e) => e.weeks.contains(week)).toList()
        ..sort((a, b) {
          if (a.y != b.y) return a.y.compareTo(b.y);
          if (a.x != b.x) return a.x.compareTo(b.x);
          // 同格条目：Dart List.sort 不保证稳定（44 条实测会逆序），
          // 按标题定序，否则“2项安排”副标题与取色随排序实现而变。
          return a.title.compareTo(b.title);
        });
}
