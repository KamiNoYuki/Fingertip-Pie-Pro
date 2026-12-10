import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../data/models/profile_scores.dart';

abstract final class ScoreLayout {
  static const radius = 14.0;
  static const sectionGap = 20.0;
  static const tileHeight = 94.0;
  static const summaryHeight = 146.0;
  static const overviewWide = 680.0;
  static const detailWide = 900.0;
}

class ScoreColors {
  ScoreColors(BuildContext context, ScoreBoard board)
    : dark = Theme.of(context).brightness == Brightness.dark {
    final (text, fill, border) = switch ((dark, board)) {
      (false, ScoreBoard.perfection) => (
        const Color(0xff895215),
        const Color(0xfff8ecd9),
        const Color(0xffbc833c),
      ),
      (false, ScoreBoard.career) => (
        const Color(0xff69552a),
        const Color(0xfff4eddd),
        const Color(0xffa4894c),
      ),
      (false, ScoreBoard.classroom) => (
        const Color(0xff89482f),
        const Color(0xfff8e9e0),
        const Color(0xffbc795a),
      ),
      (false, ScoreBoard.fitness) => (
        const Color(0xff456447),
        const Color(0xffedf1e8),
        const Color(0xff7d9a7e),
      ),
      (true, ScoreBoard.perfection) => (
        const Color(0xfff2c187),
        const Color(0xff3e3022),
        const Color(0xffb5854b),
      ),
      (true, ScoreBoard.career) => (
        const Color(0xffe5ce92),
        const Color(0xff383124),
        const Color(0xffa48e56),
      ),
      (true, ScoreBoard.classroom) => (
        const Color(0xfff3b69c),
        const Color(0xff402e29),
        const Color(0xffad7865),
      ),
      (true, ScoreBoard.fitness) => (
        const Color(0xffbdd5b6),
        const Color(0xff2e382d),
        const Color(0xff839f7a),
      ),
    };
    accent = text;
    tint = fill;
    accentLine = border;
  }

  final bool dark;
  late final Color accent;
  late final Color tint;
  late final Color accentLine;
  Color get ink => Color(dark ? 0xfff4ede5 : 0xff2e2923);
  Color get muted => Color(dark ? 0xffc1b6aa : 0xff6d6359);
  Color get surface => Color(dark ? 0xff282420 : 0xfffffdfa);
  Color get line => Color(dark ? 0xff484039 : 0xffe9e1d7);
  Color get neutral => Color(dark ? 0xff342e28 : 0xfff6f2ed);

  TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
  }) => TextStyle(
    fontFamily: ProtoTokens.fontFamily,
    fontFamilyFallback: AppTypography.fontFamilyFallback,
    color: color ?? ink,
    fontSize: size,
    fontWeight: weight,
    height: 1.35,
  );
}

String displayScore(num? value) => switch (value) {
  null => '—',
  final num value when value == value.truncate() => value.toInt().toString(),
  final num value => value.toString(),
};

String scoreIcon(ScoreBoard board) => switch (board) {
  ScoreBoard.perfection => 'scoreMedal',
  ScoreBoard.career => 'scoreWork',
  ScoreBoard.classroom => 'scoreBook',
  ScoreBoard.fitness => 'scorePulse',
};

class ScoreIcon extends StatelessWidget {
  const ScoreIcon(this.board, this.colors, {super.key, this.large = false});

  final ScoreBoard board;
  final ScoreColors colors;
  final bool large;

  @override
  Widget build(BuildContext context) => Container(
    width: large ? 40 : 28,
    height: large ? 40 : 28,
    decoration: BoxDecoration(
      color: colors.tint,
      borderRadius: BorderRadius.circular(large ? 12 : 8),
    ),
    alignment: Alignment.center,
    child: ProtoIcon(
      scoreIcon(board),
      size: large ? 22 : 17,
      color: colors.accent,
    ),
  );
}

class ScoreAmount extends StatelessWidget {
  const ScoreAmount({
    super.key,
    required this.colors,
    required this.score,
    this.badge,
    this.large = false,
  });

  final ScoreColors colors;
  final num? score;
  final String? badge;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final amount = Text.rich(
      TextSpan(
        text: displayScore(score),
        style: colors
            .text(
              large ? 46 : 28,
              color: colors.accent,
              weight: FontWeight.w700,
            )
            .copyWith(
              height: 1,
              fontFeatures: const [FontFeature.tabularFigures()],
              letterSpacing: large ? -1.38 : -.84,
            ),
        children: [
          if (score != null)
            TextSpan(
              text: ' 分',
              style: colors.text(large ? 14 : 13, color: colors.muted),
            ),
        ],
      ),
    );
    return Wrap(
      spacing: large ? 8 : 5,
      runSpacing: 4,
      alignment: large ? WrapAlignment.start : WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: amount,
        ),
        if (badge case final label?)
          ScoreBadge(colors: colors, label: label, padded: large),
      ],
    );
  }
}

class ScoreBadge extends StatelessWidget {
  const ScoreBadge({
    super.key,
    required this.colors,
    required this.label,
    this.padded = false,
    this.neutral = false,
    this.minHeight = 0,
    this.textSize = 12,
  });

  final ScoreColors colors;
  final String label;
  final bool padded;
  final bool neutral;
  final double minHeight;
  final double textSize;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: minHeight),
    padding: EdgeInsets.symmetric(
      horizontal: padded ? 8 : 6,
      vertical: padded ? 4 : 2,
    ),
    decoration: BoxDecoration(
      color: neutral ? colors.neutral : colors.tint,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Align(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        label,
        style: colors.text(
          textSize,
          color: neutral ? colors.muted : colors.accent,
          weight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class ScoreFold extends StatelessWidget {
  const ScoreFold({super.key, required this.color, required this.summary});

  final Color color;
  final bool summary;

  @override
  Widget build(BuildContext context) => Positioned(
    right: 0,
    bottom: 0,
    child: IgnorePointer(
      child: ClipPath(
        clipper: const _FoldClipper(),
        child: ColoredBox(
          color: color,
          child: SizedBox(width: summary ? 210 : 45, height: summary ? 56 : 26),
        ),
      ),
    ),
  );
}

class _FoldClipper extends CustomClipper<Path> {
  const _FoldClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_FoldClipper oldClipper) => false;
}

class ScoreCard extends StatelessWidget {
  const ScoreCard({super.key, required this.colors, required this.child});

  final ScoreColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: colors.surface,
      border: Border.all(color: colors.line),
      borderRadius: BorderRadius.circular(ScoreLayout.radius),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(ScoreLayout.radius),
      child: child,
    ),
  );
}
