import 'package:flutter/material.dart';

import 'schedule_palette.dart';
import 'schedule_style.dart';

class ScheduleEntryCard extends StatelessWidget {
  const ScheduleEntryCard({
    super.key,
    required this.colors,
    required this.radius,
    required this.onTap,
    required this.child,
    this.accentWidth = ScheduleMetrics.entryAccentWidth,
  });

  final ScheduleEntryColors colors;
  final double radius;
  final double accentWidth;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.background,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: accentWidth,
              child: ColoredBox(color: colors.accent),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
