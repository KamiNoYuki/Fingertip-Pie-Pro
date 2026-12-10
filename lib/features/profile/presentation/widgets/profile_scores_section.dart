import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../data/models/profile_scores.dart';
import '../providers/profile_scores_provider.dart';
import 'profile_score_widgets.dart';

class ProfileScoresSection extends ConsumerWidget {
  const ProfileScoresSection({super.key, this.skeleton = false});

  final bool skeleton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = skeleton ? null : ref.watch(profileScoreOverviewProvider);
    final fitness = skeleton ? null : ref.watch(fitnessResultsProvider);
    final year = fitness?.asData?.value?.firstOrNull;
    final colors = ScoreColors(context, ScoreBoard.perfection);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text(
              '积分与体测',
              style: colors.text(19, weight: FontWeight.w700),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= ScoreLayout.overviewWide;
              final gap = wide ? 12.0 : 8.0;
              final columns = wide ? 4 : 2;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final board in ScoreBoard.values)
                    SizedBox(
                      width: width,
                      child: skeleton
                          ? const AppSkeleton(
                              variant: AppSkeletonVariant.card,
                              height: ScoreLayout.tileHeight,
                            )
                          : _ScoreTile(
                              board: board,
                              wide: wide,
                              narrow: constraints.maxWidth < 330,
                              score: board == ScoreBoard.fitness
                                  ? year?.score
                                  : overview?.asData?.value.scoreFor(board),
                              badge: board == ScoreBoard.fitness
                                  ? year?.badge ??
                                        (fitness?.asData != null &&
                                                fitness?.asData?.value == null
                                            ? '待完成问卷'
                                            : null)
                                  : (overview?.asData?.value.isLocked(board) ==
                                            true
                                        ? '待完成问卷'
                                        : null),
                              loading: board == ScoreBoard.fitness
                                  ? fitness?.isLoading == true
                                  : overview?.isLoading == true,
                              failed: board == ScoreBoard.fitness
                                  ? fitness?.hasError == true
                                  : overview?.hasError == true,
                            ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ScoreTile extends StatelessWidget {
  const _ScoreTile({
    required this.board,
    required this.wide,
    required this.narrow,
    required this.score,
    required this.badge,
    required this.loading,
    required this.failed,
  });

  final ScoreBoard board;
  final bool wide;
  final bool narrow;
  final num? score;
  final String? badge;
  final bool loading;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final colors = ScoreColors(context, board);
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.line),
        borderRadius: BorderRadius.circular(ScoreLayout.radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        hoverColor: colors.tint.withValues(alpha: .7),
        onTap: () => context.push(RouteNames.profileScore(board.slug)),
        child: Stack(
          children: [
            ScoreFold(
              color: colors.tint.withValues(alpha: .65),
              summary: false,
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: wide ? 104 : ScoreLayout.tileHeight,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 14 : (narrow ? 8 : 12),
                  vertical: wide ? 12 : 10,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ScoreIcon(board, colors),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            board.title,
                            style: colors.text(14, weight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    if (loading)
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: AppSkeleton(
                          variant: AppSkeletonVariant.text,
                          width: 42,
                          height: 18,
                        ),
                      )
                    else
                      ScoreAmount(
                        colors: colors,
                        score: score,
                        badge: failed ? '加载失败' : badge,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
