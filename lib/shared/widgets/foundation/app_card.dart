import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_shadow.dart';
import '../../../app/theme/app_spacing.dart';

enum AppCardVariant { standard, elevated, outlined }

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.variant = AppCardVariant.standard,
    this.padding = const EdgeInsets.all(AppSpacing.space4),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final AppCardVariant variant;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outlined = variant == AppCardVariant.outlined;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card),
      side: outlined ? BorderSide(color: colors.borderSubtle) : BorderSide.none,
    );
    final content = Padding(padding: padding, child: child);
    final card = Card(
      elevation: variant == AppCardVariant.elevated
          ? AppShadow.elevationRaised
          : AppShadow.elevationCard,
      color: colors.surfaceRaised,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : MergeSemantics(
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  content,
                  // 在不透明封面上方绘制整卡反馈，外层 Card 负责圆角裁剪。
                  Positioned.fill(
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(onTap: onTap),
                    ),
                  ),
                ],
              ),
            ),
    );
    return semanticLabel == null
        ? card
        : Semantics(container: true, label: semanticLabel, child: card);
  }
}
