import 'package:flutter/material.dart';

enum AppTextStyle {
  display,
  headlineLarge,
  headline,
  titleLarge,
  title,
  bodyLarge,
  body,
  bodySmall,
  label,
  caption,
}

class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style = AppTextStyle.body,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.softWrap,
    this.semanticsLabel,
  });

  final String data;
  final AppTextStyle style;
  final Color? color;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final bool? softWrap;
  final String? semanticsLabel;

  TextStyle _textStyle(TextTheme textTheme) => switch (style) {
    AppTextStyle.display => textTheme.displayLarge!,
    AppTextStyle.headlineLarge => textTheme.headlineLarge!,
    AppTextStyle.headline => textTheme.headlineMedium!,
    AppTextStyle.titleLarge => textTheme.titleLarge!,
    AppTextStyle.title => textTheme.titleMedium!,
    AppTextStyle.bodyLarge => textTheme.bodyLarge!,
    AppTextStyle.body => textTheme.bodyMedium!,
    AppTextStyle.bodySmall => textTheme.bodySmall!,
    AppTextStyle.label => textTheme.labelMedium!,
    AppTextStyle.caption => textTheme.labelSmall!,
  };

  @override
  Widget build(BuildContext context) => Text(
    data,
    semanticsLabel: semanticsLabel,
    style: _textStyle(Theme.of(context).textTheme).copyWith(color: color),
    maxLines: maxLines,
    overflow: overflow,
    textAlign: textAlign,
    softWrap: softWrap,
  );
}
