import 'package:flutter/material.dart';

/// Applies the text button's dimensions to a filled dialog action.
class AppDialogAction extends StatelessWidget {
  const AppDialogAction({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final defaultTextStyle = const TextButton(
      onPressed: null,
      child: SizedBox.shrink(),
    ).defaultStyleOf(context);
    final textStyle =
        TextButtonTheme.of(context).style?.merge(defaultTextStyle) ??
        defaultTextStyle;
    final filledStyle =
        FilledButtonTheme.of(context).style ?? const ButtonStyle();
    return FilledButtonTheme(
      data: FilledButtonThemeData(
        style: filledStyle.copyWith(
          minimumSize: textStyle.minimumSize,
          padding: textStyle.padding,
          textStyle: textStyle.textStyle,
        ),
      ),
      child: child,
    );
  }
}
