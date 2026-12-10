import 'package:flutter/material.dart';

abstract final class AppIconSize {
  static const small = 16.0;
  static const medium = 24.0;
  static const large = 32.0;
}

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = AppIconSize.medium,
    this.color,
    this.semanticLabel,
    this.tooltip,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final String? semanticLabel;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = Icon(
      icon,
      size: size,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
    final semanticChild = semanticLabel == null
        ? ExcludeSemantics(child: child)
        : Semantics(label: semanticLabel, image: true, child: child);
    return tooltip == null
        ? semanticChild
        : Tooltip(message: tooltip!, child: semanticChild);
  }
}
