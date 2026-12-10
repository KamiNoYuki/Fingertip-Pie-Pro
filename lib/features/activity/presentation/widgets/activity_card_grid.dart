import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/responsive/breakpoints.dart';

class ActivityCardGrid extends StatelessWidget {
  const ActivityCardGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.asSliver = false,
    this.spacing = AppSpacing.list,
    this.runSpacing = AppSpacing.list,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final bool asSliver;

  /// 列间距（横向）。
  final double spacing;

  /// 行间距（纵向）。广场卡片自带 14px 下边距，桌面网格传 0，
  /// 纵向节奏只由卡片自己承担。
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    if (asSliver) {
      return SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns = AppBreakpoints.activityColumnCount(
            constraints.crossAxisExtent,
          );
          final rows = (itemCount / columns).ceil();
          // Variable-height rows preserve large text without a fixed grid extent.
          return SliverList.builder(
            itemCount: rows,
            itemBuilder: (context, row) => Padding(
              padding: EdgeInsets.only(
                bottom: row == rows - 1 ? 0 : runSpacing,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var column = 0; column < columns; column++) ...[
                    if (column > 0) SizedBox(width: spacing),
                    Expanded(
                      child: row * columns + column < itemCount
                          ? itemBuilder(context, row * columns + column)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = AppBreakpoints.activityColumnCount(
          constraints.maxWidth,
        );
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: [
            for (var index = 0; index < itemCount; index++)
              SizedBox(width: itemWidth, child: itemBuilder(context, index)),
          ],
        );
      },
    );
  }
}
