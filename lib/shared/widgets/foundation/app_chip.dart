import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';

enum AppChipVariant { normal, status, category }

class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.variant = AppChipVariant.normal,
    this.icon,
    this.selected = false,
    this.enabled = true,
    this.onSelected,
    this.color,
    this.foregroundColor,
  });

  final String label;
  final AppChipVariant variant;
  final IconData? icon;
  final bool selected;
  final bool enabled;
  final ValueChanged<bool>? onSelected;
  final Color? color;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background =
        color ??
        switch (variant) {
          AppChipVariant.normal => colors.surfaceSubtle,
          AppChipVariant.status => colors.primaryContainer,
          AppChipVariant.category => colors.surfaceSubtle,
        };
    final foreground =
        foregroundColor ??
        switch (variant) {
          AppChipVariant.normal || AppChipVariant.category => colors.onSurface,
          AppChipVariant.status => colors.onPrimaryContainer,
        };
    final avatar = icon == null
        ? null
        : Icon(icon, size: AppChipMetrics.iconSize);
    final labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.small),
    );

    if (onSelected != null) {
      return FilterChip(
        label: labelWidget,
        avatar: avatar,
        selected: selected,
        onSelected: enabled ? onSelected : null,
        backgroundColor: background,
        selectedColor: colors.primaryContainer,
        labelStyle: TextStyle(color: foreground),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
        shape: shape,
      );
    }
    return Chip(
      label: labelWidget,
      avatar: avatar,
      backgroundColor: background,
      labelStyle: TextStyle(color: foreground),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
      shape: shape,
    );
  }
}

abstract final class AppChipMetrics {
  static const iconSize = 16.0;
}
