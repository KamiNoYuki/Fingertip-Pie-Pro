import 'package:flutter/material.dart';

import '../../domain/schedule_calendar.dart';

class ScheduleEntryColors {
  const ScheduleEntryColors({
    required this.accent,
    required this.background,
    required this.foreground,
  });

  final Color accent;
  final Color background;
  final Color foreground;
}

class SchedulePalette {
  SchedulePalette(ScheduleData data) {
    final weeks = <int, Set<String>>{};
    for (final course in data.courses) {
      for (final week in course.z) {
        weeks.putIfAbsent(week, () => <String>{}).add(course.name);
      }
    }
    final neighbors = <String, Set<String>>{
      for (final course in data.courses) course.name: <String>{},
    };
    for (final titles in weeks.values) {
      for (final title in titles) {
        neighbors[title]!.addAll(titles.where((other) => other != title));
      }
    }
    final titles = neighbors.keys.toList()..sort();
    final usage = List<int>.filled(_courseSwatches.length, 0);
    for (final title in titles) {
      final preferred = _courseIndex(title);
      final related = neighbors[title]!
          .map((name) => _courses[name])
          .whereType<_Swatch>()
          .toList();
      var selected = preferred;
      var bestDistance = -1.0;
      var leastUsed = 0x7FFFFFFF;
      for (var offset = 0; offset < _courseSwatches.length; offset++) {
        final index = (preferred + offset) % _courseSwatches.length;
        final candidate = _courseSwatches[index];
        var distance = double.infinity;
        for (final other in related) {
          final lightDistance = _colorDistance(
            candidate.light.background,
            other.light.background,
          );
          final darkDistance = _colorDistance(
            candidate.dark.background,
            other.dark.background,
          );
          final pairDistance = lightDistance < darkDistance
              ? lightDistance
              : darkDistance;
          if (pairDistance < distance) distance = pairDistance;
        }
        if (distance > bestDistance ||
            (distance == bestDistance && usage[index] < leastUsed)) {
          selected = index;
          bestDistance = distance;
          leastUsed = usage[index];
        }
      }
      _courses[title] = _courseSwatches[selected];
      usage[selected]++;
    }
  }

  final Map<String, _Swatch> _courses = {};

  ScheduleEntryColors forEntry(ScheduleEntry entry, {required bool dark}) {
    final swatch = entry.agenda == null ? _courses[entry.title]! : _personal;
    return dark ? swatch.dark : swatch.light;
  }

  // Use a stable preference to break ties between equally distinct colors.
  // FNV-1a over UTF-16 code units, with a 32-bit result on every platform.
  static int _courseIndex(String name) {
    var hash = 0x811C9DC5;
    for (final unit in name.codeUnits) {
      hash ^= unit;
      // Split the FNV prime (0x01000193) to keep multiplication exact on web.
      hash = ((hash << 24) + hash * 0x193) & 0xFFFFFFFF;
    }
    return hash % _courseSwatches.length;
  }
}

double _colorDistance(Color first, Color second) {
  final red = first.r - second.r;
  final green = first.g - second.g;
  final blue = first.b - second.b;
  return red * red + green * green + blue * blue;
}

class _Swatch {
  const _Swatch(this.light, this.dark);

  final ScheduleEntryColors light;
  final ScheduleEntryColors dark;
}

final _personal = _Swatch(
  const ScheduleEntryColors(
    background: Color(0xFFEEE8E5),
    foreground: Color(0xFF53423A),
    accent: Color(0xFF998278),
  ),
  ScheduleEntryColors(
    background: Color.lerp(
      const Color(0xFF201E1B),
      const Color(0xFFEEE8E5),
      0.19,
    )!,
    foreground: Color.lerp(
      const Color(0xFFFFF1E4),
      const Color(0xFF53423A),
      0.26,
    )!,
    accent: const Color(0xFF998278),
  ),
);

// Fresh Dopamine. Each pair has the same color identity in both themes.
const _courseSwatches = [
  // Peach pink
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFFFE1EC),
      foreground: Color(0xFFA92C65),
      accent: Color(0xFFF65A9B),
    ),
    ScheduleEntryColors(
      background: Color(0xFF48283A),
      foreground: Color(0xFFFFC0DA),
      accent: Color(0xFFF47BAD),
    ),
  ),
  // Vivid orange
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFFFE5D3),
      foreground: Color(0xFFA34C16),
      accent: Color(0xFFFF914D),
    ),
    ScheduleEntryColors(
      background: Color(0xFF493225),
      foreground: Color(0xFFFFD2B1),
      accent: Color(0xFFFFAA70),
    ),
  ),
  // Lemon yellow
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFFFF3C4),
      foreground: Color(0xFF86600A),
      accent: Color(0xFFF4BF35),
    ),
    ScheduleEntryColors(
      background: Color(0xFF443C25),
      foreground: Color(0xFFFFE7A2),
      accent: Color(0xFFEAC65A),
    ),
  ),
  // Apple green
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFDDF6CC),
      foreground: Color(0xFF39752A),
      accent: Color(0xFF76CE51),
    ),
    ScheduleEntryColors(
      background: Color(0xFF293E2A),
      foreground: Color(0xFFC4F3AD),
      accent: Color(0xFF91D978),
    ),
  ),
  // Aqua
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFD5F5F8),
      foreground: Color(0xFF187689),
      accent: Color(0xFF45C5D8),
    ),
    ScheduleEntryColors(
      background: Color(0xFF234047),
      foreground: Color(0xFFB5EDF3),
      accent: Color(0xFF62CBD8),
    ),
  ),
  // Electric blue
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFDEE9FF),
      foreground: Color(0xFF315DAF),
      accent: Color(0xFF5C8CFA),
    ),
    ScheduleEntryColors(
      background: Color(0xFF283653),
      foreground: Color(0xFFC5D8FF),
      accent: Color(0xFF82A8FF),
    ),
  ),
  // Lavender
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFEBDEFF),
      foreground: Color(0xFF7850B2),
      accent: Color(0xFFAD83F2),
    ),
    ScheduleEntryColors(
      background: Color(0xFF392D50),
      foreground: Color(0xFFE0CAFF),
      accent: Color(0xFFBD9CF5),
    ),
  ),
  // Coral red
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFFFE0DF),
      foreground: Color(0xFFB04349),
      accent: Color(0xFFF46F73),
    ),
    ScheduleEntryColors(
      background: Color(0xFF492B32),
      foreground: Color(0xFFFFC6C8),
      accent: Color(0xFFF78C91),
    ),
  ),
  // Mint green
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFD9F7E9),
      foreground: Color(0xFF23775A),
      accent: Color(0xFF4BC99C),
    ),
    ScheduleEntryColors(
      background: Color(0xFF244138),
      foreground: Color(0xFFB6F1D6),
      accent: Color(0xFF70D8B0),
    ),
  ),
  // Orchid pink
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFF9DDF8),
      foreground: Color(0xFF963D96),
      accent: Color(0xFFE87DD9),
    ),
    ScheduleEntryColors(
      background: Color(0xFF472C47),
      foreground: Color(0xFFF4C6F1),
      accent: Color(0xFFE996E0),
    ),
  ),
  // Cream apricot
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFFFF0D9),
      foreground: Color(0xFF976021),
      accent: Color(0xFFF2B76A),
    ),
    ScheduleEntryColors(
      background: Color(0xFF473827),
      foreground: Color(0xFFFFE3BA),
      accent: Color(0xFFEFC18A),
    ),
  ),
  // Sky blue
  _Swatch(
    ScheduleEntryColors(
      background: Color(0xFFDDF2FF),
      foreground: Color(0xFF286B9A),
      accent: Color(0xFF6BB9EF),
    ),
    ScheduleEntryColors(
      background: Color(0xFF273D4D),
      foreground: Color(0xFFC2E8FF),
      accent: Color(0xFF8BC9F3),
    ),
  ),
];
