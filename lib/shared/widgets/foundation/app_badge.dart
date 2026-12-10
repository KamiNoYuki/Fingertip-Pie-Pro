import 'package:flutter/material.dart';

import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';

enum AppBadgeVariant { status, number, hint }

class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.variant = AppBadgeVariant.status,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.semanticLabel,
    this.labelStyle,
  });

  final String label;
  final AppBadgeVariant variant;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final String? semanticLabel;

  /// 标签文字样式：只覆盖传了的属性（其余走主题 labelMedium）。
  /// 不传时行为与之前一致。
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background =
        backgroundColor ??
        switch (variant) {
          AppBadgeVariant.status => colors.primaryContainer,
          AppBadgeVariant.number => colors.primary,
          AppBadgeVariant.hint => colors.tertiaryContainer,
        };
    final foreground =
        foregroundColor ??
        switch (variant) {
          AppBadgeVariant.status => colors.onPrimaryContainer,
          AppBadgeVariant.number => colors.onPrimary,
          AppBadgeVariant.hint => colors.onTertiaryContainer,
        };
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: AppBadgeMetrics.iconSize, color: foreground),
          const SizedBox(width: AppSpacing.space1),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle == null
                ? Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: foreground,
                  )
                : Theme.of(context).textTheme.labelMedium
                      ?.merge(labelStyle)
                      .copyWith(color: foreground),
          ),
        ),
      ],
    );
    return Semantics(
      label: semanticLabel ?? label,
      child: Container(
        constraints: const BoxConstraints(maxWidth: AppBadgeMetrics.maxWidth),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.space1,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: content,
      ),
    );
  }
}

abstract final class AppBadgeMetrics {
  static const iconSize = 16.0;
  static const maxWidth = 280.0;
}
