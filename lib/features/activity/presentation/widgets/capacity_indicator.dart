import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../domain/activity_business_state.dart';

class CapacityIndicator extends StatelessWidget {
  const CapacityIndicator({
    super.key,
    required this.current,
    required this.total,
    this.remaining,
    this.warningLevel = SlotWarningLevel.available,
    this.inline = false,
    this.mode = ActivityCapacityMode.neutral,
  });

  final int? current;
  final int? total;
  final int? remaining;
  final SlotWarningLevel warningLevel;
  final bool inline;
  final ActivityCapacityMode mode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final capacity = ActivityCapacity(current, total);
    final safeTotal = capacity.total;
    final safeCurrent = capacity.current;
    final safeRemaining = capacity.remaining;
    final full = safeRemaining == 0;
    final warning =
        warningLevel == SlotWarningLevel.limited ||
        warningLevel == SlotWarningLevel.tight ||
        warningLevel == SlotWarningLevel.almostFull;
    final color =
        (inline && mode != ActivityCapacityMode.remaining) ||
            safeRemaining == null
        ? colors.textSecondary
        : full
        ? colors.fullCapacity
        : warning
        ? colors.registrationStartingSoon
        : colors.activityRegistering;
    final summary = capacity.summary(mode);
    if (summary == null) return const SizedBox.shrink();
    if (inline) {
      return Semantics(
        label: mode == ActivityCapacityMode.remaining && safeRemaining != null
            ? '根据报名统计剩余 $safeRemaining 人'
            : summary,
        excludeSemantics: true,
        child: AppText(summary, style: AppTextStyle.bodySmall, color: color),
      );
    }
    // 08 名额条（`_buildCapacity`）：容器 capFill/border 圆角 9，
    // padding 12/10；people 18 + 「已报名 X / Y 人」11px +
    // 「剩余 N 人」（N 15px w700）；3px 进度条。
    // 08 的演示 quirk（已报名且 current==0 时按 1 人显示）不移植。
    final tokens = context.protoTokens;
    final capLabel = safeCurrent != null && safeTotal != null
        ? '已报名 $safeCurrent / $safeTotal 人'
        : summary;
    final remainingText = safeRemaining == null
        ? '剩余待确认'
        : '剩余 $safeRemaining 人';
    final ratio = safeTotal != null && safeCurrent != null && safeTotal > 0
        ? (safeCurrent / safeTotal).clamp(0.0, 1.0)
        : null;
    return Semantics(
      label: safeRemaining == null ? capLabel : '$capLabel，$remainingText',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.detailCapFill,
          border: Border.all(color: tokens.detailCapBorder),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: [
            ProtoIcon('people', size: 18, color: tokens.detailCapIcon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  // The two texts share one line (08): measure them at the
                  // current text scale and scale the whole row down when
                  // they do not fit (e.g. 320px + scale 2.0 needs ~485px
                  // for a 226px column). At normal widths nothing scales
                  // and the remaining text stays right-aligned.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final available = constraints.maxWidth;
                      final scaler = MediaQuery.textScalerOf(context);
                      double measure(TextSpan span) {
                        final painter = TextPainter(
                          text: span,
                          textDirection: TextDirection.ltr,
                          textScaler: scaler,
                        )..layout();
                        final width = painter.width;
                        painter.dispose();
                        return width;
                      }

                      final capSpan = TextSpan(
                        text: capLabel,
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 11,
                          color: tokens.detailCapTop,
                        ),
                      );
                      final remSpan = TextSpan(
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 11,
                          color: tokens.detailCapTop,
                        ),
                        children: safeRemaining == null
                            ? const [TextSpan(text: '剩余待确认')]
                            : [
                                const TextSpan(text: '剩余 '),
                                TextSpan(
                                  text: '$safeRemaining',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.detailCapStrong,
                                  ),
                                ),
                                const TextSpan(text: ' 人'),
                              ],
                      );
                      // 12px minimum gap between the two texts.
                      final total =
                          measure(capSpan) + 12 + measure(remSpan);
                      final width = total > available ? total : available;
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: width,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                capLabel,
                                style: TextStyle(
                                  fontFamily: ProtoTokens.fontFamily,
                                  fontSize: 11,
                                  color: tokens.detailCapTop,
                                ),
                              ),
                              RichText(text: remSpan),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  if (ratio != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 3,
                          backgroundColor: tokens.detailBarTrack,
                          valueColor: AlwaysStoppedAnimation(
                            tokens.detailBarFill,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
