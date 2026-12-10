import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../shared/widgets/foundation/foundation.dart';

enum ActivityTagType { category, level, education, organizer }

class ActivityTag {
  const ActivityTag(this.label, this.type);

  final String label;
  final ActivityTagType type;
}

class ActivityTagList extends StatelessWidget {
  const ActivityTagList({
    super.key,
    required this.tags,
    this.maxVisible = 3,
    this.singleLine = false,
  });

  final List<ActivityTag> tags;
  final int maxVisible;
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    final unique = <String, ActivityTag>{};
    for (final tag in tags) {
      final label = tag.label.trim();
      if (label.isNotEmpty) {
        unique.putIfAbsent(label, () => ActivityTag(label, tag.type));
      }
    }
    if (singleLine && unique.isNotEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final values = unique.values.toList(growable: false);
          final style = Theme.of(context).textTheme.labelMedium!;
          double width(String text) {
            final painter = TextPainter(
              text: TextSpan(text: text, style: style),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout();
            final result = painter.width + AppSpacing.space2 * 2;
            painter.dispose();
            return result;
          }

          var count = 0;
          var used = 0.0;
          for (var i = 0; i < values.length && i < maxVisible; i++) {
            final next =
                used +
                (i == 0 ? 0 : AppSpacing.space1) +
                width(values[i].label);
            if (next > constraints.maxWidth) break;
            count++;
            used = next;
          }
          while (count > 0 && count < values.length) {
            final overflow =
                AppSpacing.space1 + width('+${values.length - count}');
            if (used + overflow <= constraints.maxWidth) break;
            count--;
            used -=
                width(values[count].label) +
                (count == 0 ? 0 : AppSpacing.space1);
          }
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.space1),
                AppBadge(label: values[i].label, variant: AppBadgeVariant.hint),
              ],
              if (count < values.length) ...[
                if (count > 0) const SizedBox(width: AppSpacing.space1),
                Flexible(
                  child: AppBadge(
                    label: '+${values.length - count}',
                    variant: AppBadgeVariant.hint,
                  ),
                ),
              ],
            ],
          );
        },
      );
    }
    final visible = unique.values.take(maxVisible).toList(growable: false);
    final hidden = unique.length - visible.length;
    if (visible.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: AppSpacing.space1,
      runSpacing: AppSpacing.space1,
      children: [
        for (final tag in visible)
          AppChip(
            label: tag.label,
            variant: tag.type == ActivityTagType.category
                ? AppChipVariant.category
                : AppChipVariant.normal,
          ),
        if (hidden > 0)
          AppChip(label: '+$hidden', variant: AppChipVariant.normal),
      ],
    );
  }
}
