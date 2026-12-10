import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class MissingSignConfirmationDialog extends ConsumerWidget {
  const MissingSignConfirmationDialog({
    super.key,
    required this.session,
    required this.names,
    required this.expectedReduceScore,
    required this.continuation,
    required this.actionLabel,
  });
  final AuthSession session;
  final List<String> names;
  final int expectedReduceScore;
  final String continuation, actionLabel;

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
    }
    return AlertDialog(
      title: const Text('确认漏签情况'),
      content: SingleChildScrollView(
        child: Text(
          '尚未完成的签到：${names.join('、')}。\n'
          '本次活动不得分并会扣除 ${-expectedReduceScore} 积分。\n$continuation',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(actionLabel),
        ),
      ],
    );
  }
}
