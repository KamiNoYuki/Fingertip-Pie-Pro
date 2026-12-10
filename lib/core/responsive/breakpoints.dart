import 'package:flutter/widgets.dart';

abstract final class AppBreakpoints {
  static const compact = 600.0;
  static const medium = 900.0;
  static const expanded = 1200.0;
  static const wide = 1600.0;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < medium;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= medium;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expanded;

  static int activityColumnCount(double availableWidth) {
    if (availableWidth < compact) return 1;
    if (availableWidth < 960) return 2;
    if (availableWidth < 1500) return 3;
    if (availableWidth < 2100) return 4;
    if (availableWidth < 2700) return 5;
    return 6;
  }
}
