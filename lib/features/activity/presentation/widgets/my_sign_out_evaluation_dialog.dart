import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/sign_out_evaluation_provider.dart';

class MySignOutEvaluationDialog extends ConsumerWidget {
  const MySignOutEvaluationDialog({
    super.key,
    required this.activityId,
    required this.session,
  });
  final int activityId;
  final AuthSession session;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void close() {
      if (!context.mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    }

    ref.listen(authProvider, (_, next) {
      if (!identical(session, next.asData?.value)) close();
    });
    if (!identical(session, ref.watch(authProvider).asData?.value)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => close());
      return const SizedBox.shrink();
    }
    final result = ref.watch(mySignOutEvaluationProvider(activityId));
    return AlertDialog(
      title: const Text('我的评价'),
      content: SizedBox(
        width: 480,
        child: result.when(
          skipLoadingOnRefresh: false,
          skipError: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: error is ApiException ? error.message : '评价查询失败。',
            onRetry: () =>
                ref.invalidate(mySignOutEvaluationProvider(activityId)),
          ),
          data: (evaluation) => evaluation == null
              ? const Text('评价数据暂不可用。')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (evaluation.totalStar?.isNotEmpty == true)
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.space3,
                          runSpacing: AppSpacing.space2,
                          children: [
                            Text(
                              '总评分：${evaluation.totalStar}',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            _RatingStars(value: evaluation.totalStar!),
                          ],
                        ),
                      if (evaluation.createTime?.isNotEmpty == true)
                        Text('时间：${evaluation.createTime}'),
                      if (evaluation.workName?.isNotEmpty == true)
                        Text('签退作品：${evaluation.workName}'),
                      if (evaluation.items == null)
                        const Text('评价项目暂不可用。')
                      else if (evaluation.items!.isEmpty)
                        const Text('暂无评价项目。')
                      else ...[
                        const SizedBox(height: AppSpacing.space3),
                        for (final item in evaluation.items!)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.space3,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name.isEmpty ? '评价项目' : item.name,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: AppSpacing.space2),
                                if (item.type == 1 &&
                                    item.star?.isNotEmpty == true)
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacing.space2,
                                    children: [
                                      _RatingStars(value: item.star!),
                                      Text('${item.star} 星'),
                                    ],
                                  )
                                else if (item.type == 2 &&
                                    item.content?.isNotEmpty == true)
                                  Text(item.content!)
                                else
                                  const Text('暂无可展示内容。'),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}

class _RatingStars extends StatelessWidget {
  const _RatingStars({required this.value});
  final String value;

  @override
  Widget build(BuildContext context) {
    final score = double.tryParse(value);
    if (score == null || !score.isFinite || score < 0 || score > 5) {
      return const SizedBox.shrink();
    }
    return Semantics(
      label: '$value 星，满分 5 星',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < 5; index++)
              Icon(
                score >= index + 1
                    ? Icons.star
                    : score > index
                    ? Icons.star_half
                    : Icons.star_border,
                color:
                    Theme.of(context).colorScheme.brightness == Brightness.dark
                    ? AppPalette.warning500
                    : AppPalette.orange700,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
