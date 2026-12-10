import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, outlined, text, danger }

/// 共享主按钮。默认样式走主题；原型页（登录提交）可用可选参数覆盖颜色、
/// 圆角与加载态文案——全部可选，不传时行为与之前一致。
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
    this.semanticLabel,
    this.focusNode,
    this.backgroundColor,
    this.foregroundColor,
    this.disabledBackgroundColor,
    this.disabledForegroundColor,
    this.borderRadius,
    this.loadingLabel,
    this.loadingSize,
    this.labelStyle,
    this.style,
    this.height,
  });

  factory AppButton.dialog({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    required Color background,
    required Color foreground,
    required Color border,
    required TextStyle labelStyle,
    double height = 44,
    double radius = 10,
    double? horizontalPadding,
    bool outlined = true,
    bool splash = true,
  }) {
    final enabled = onPressed != null;
    final buttonStyle = ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(
        enabled ? background : background.withValues(alpha: 0.45),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? null : foreground,
      ),
      side: WidgetStatePropertyAll(
        BorderSide(color: enabled ? border : border.withValues(alpha: 0.45)),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      padding: horizontalPadding == null
          ? null
          : WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: horizontalPadding),
            ),
      splashFactory: splash ? null : NoSplash.splashFactory,
      textStyle: WidgetStatePropertyAll(labelStyle),
    );
    return AppButton(
      key: key,
      label: label,
      onPressed: onPressed,
      variant: outlined ? AppButtonVariant.outlined : AppButtonVariant.text,
      height: height,
      style: buttonStyle,
    );
  }

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final ButtonStyle? style;
  final double? height;

  /// 仅 primary 生效；不传时走主题。
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? disabledBackgroundColor;
  final Color? disabledForegroundColor;
  final BorderRadiusGeometry? borderRadius;

  /// 加载态文案：传了则加载时显示「 spinner + 文案」，不传则只显示 spinner。
  final String? loadingLabel;

  /// 加载 spinner 边长；不传时用 [AppButtonMetrics.loadingSize]。
  final double? loadingSize;

  /// 标签文字样式：只覆盖传了的属性（其余走按钮主题样式）。原型页用它
  /// 指定原型字体/字号；不传时行为与之前一致。
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = onPressed != null && !isLoading;
    final foreground =
        foregroundColor ??
        switch (variant) {
          AppButtonVariant.primary => colors.onPrimary,
          AppButtonVariant.secondary => colors.onSecondaryContainer,
          AppButtonVariant.outlined || AppButtonVariant.text => colors.primary,
          AppButtonVariant.danger => colors.onError,
        };
    final spinnerSize = loadingSize ?? AppButtonMetrics.loadingSize;
    final spinner = SizedBox(
      width: spinnerSize,
      height: spinnerSize,
      child: CircularProgressIndicator(
        strokeWidth: AppButtonMetrics.loadingStrokeWidth,
        color: foreground,
        // 原型加载 spinner 的半透明白色轨道（仅原型加载文案样式时用，
        // 其余调用方保持原来的无轨道外观）。
        backgroundColor: loadingLabel == null
            ? null
            : const Color(0x70FFFFFF),
      ),
    );
    final child = isLoading
        ? loadingLabel == null
              ? spinner
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    spinner,
                    const SizedBox(width: 8),
                    Text(loadingLabel!, style: labelStyle),
                  ],
                )
        : Text(label, style: labelStyle);
    final primaryStyle =
        backgroundColor == null &&
            foregroundColor == null &&
            disabledBackgroundColor == null &&
            disabledForegroundColor == null &&
            borderRadius == null
        ? null
        : FilledButton.styleFrom(
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            disabledBackgroundColor: disabledBackgroundColor,
            disabledForegroundColor: disabledForegroundColor,
            shape: borderRadius == null
                ? null
                : RoundedRectangleBorder(borderRadius: borderRadius!),
          );

    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        focusNode: focusNode,
        onPressed: enabled ? onPressed : null,
        style: primaryStyle,
        child: child,
      ),
      AppButtonVariant.secondary => FilledButton.tonal(
        focusNode: focusNode,
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      AppButtonVariant.outlined => OutlinedButton(
        focusNode: focusNode,
        onPressed: enabled ? onPressed : null,
        style: style,
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        focusNode: focusNode,
        onPressed: enabled ? onPressed : null,
        style: style,
        child: child,
      ),
      AppButtonVariant.danger => FilledButton(
        focusNode: focusNode,
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: colors.error,
          foregroundColor: colors.onError,
        ),
        child: child,
      ),
    };

    final content = icon != null && !isLoading
        ? switch (variant) {
            AppButtonVariant.primary => FilledButton.icon(
              focusNode: focusNode,
              onPressed: enabled ? onPressed : null,
              style: primaryStyle,
              icon: Icon(icon),
              label: child,
            ),
            AppButtonVariant.secondary => FilledButton.tonalIcon(
              focusNode: focusNode,
              onPressed: enabled ? onPressed : null,
              icon: Icon(icon),
              label: child,
            ),
            AppButtonVariant.outlined => OutlinedButton.icon(
              focusNode: focusNode,
              onPressed: enabled ? onPressed : null,
              style: style,
              icon: Icon(icon),
              label: child,
            ),
            AppButtonVariant.text => TextButton.icon(
              focusNode: focusNode,
              onPressed: enabled ? onPressed : null,
              style: style,
              icon: Icon(icon),
              label: child,
            ),
            AppButtonVariant.danger => FilledButton.icon(
              focusNode: focusNode,
              onPressed: enabled ? onPressed : null,
              icon: Icon(icon),
              label: child,
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
            ),
          }
        : button;

    final result = expanded || height != null
        ? SizedBox(
            width: expanded ? double.infinity : null,
            height: height,
            child: content,
          )
        : content;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      child: result,
    );
  }
}

abstract final class AppButtonMetrics {
  static const loadingSize = 20.0;
  static const loadingStrokeWidth = 2.0;
}
