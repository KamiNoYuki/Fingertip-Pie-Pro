import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/activity_sign_in.dart';
import '../providers/activity_sign_in_provider.dart';

/// An uncertain write remains visible even if the current sign button changes.
class PendingSignInSection extends ConsumerStatefulWidget {
  const PendingSignInSection({super.key, required this.activityId});
  final String activityId;

  @override
  ConsumerState<PendingSignInSection> createState() =>
      _PendingSignInSectionState();
}

class _PendingSignInSectionState extends ConsumerState<PendingSignInSection>
    with WidgetsBindingObserver {
  final _checking = <(String, int, int)>{};
  final _messages = <(String, int, int), String>{};
  var _generation = 0;
  var _visible = true;
  var _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled;
    if (visible != _visible) _generation++;
    _visible = visible;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground != _foreground) _generation++;
    _foreground = foreground;
  }

  @override
  void didUpdateWidget(covariant PendingSignInSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activityId != widget.activityId) {
      _generation++;
      _messages.clear();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _query(AuthSession session, (String, int, int) key) async {
    if (!_visible || !_foreground || !_checking.add(key)) return;
    final generation = _generation;
    setState(() => _messages.remove(key));
    try {
      final result = await ref
          .read(activitySignInProvider.notifier)
          .queryUncertain(activityId: key.$2, signId: key.$3);
      if (!mounted ||
          generation != _generation ||
          !_visible ||
          !_foreground ||
          !identical(session, ref.read(authProvider).asData?.value) ||
          int.tryParse(widget.activityId) != key.$2 ||
          ref.read(activitySignInProvider)[key] != SignInResultKind.uncertain) {
        return;
      }
      setState(() => _messages[key] = result.message ?? '签到结果仍待确认，请稍后查询。');
    } finally {
      _checking.remove(key);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).asData?.value;
    ref.listen(authProvider, (previous, next) {
      if (!identical(previous?.asData?.value, next.asData?.value)) {
        _generation++;
        _messages.clear();
      }
    });
    final activityId = int.tryParse(widget.activityId);
    final entries =
        ref
            .watch(activitySignInProvider)
            .entries
            .where(
              (entry) =>
                  session != null &&
                  activityId != null &&
                  entry.key.$1 == session.openId &&
                  entry.key.$2 == activityId &&
                  entry.value == SignInResultKind.uncertain,
            )
            .map((entry) => entry.key)
            .toList()
          ..sort((a, b) => a.$3.compareTo(b.$3));
    if (session == null || entries.isEmpty) return const SizedBox.shrink();
    // 08 面板容器（panelFill 底 + panelBorder 边，圆角 10，
    // padding 13，上边距 14）；行为不变。
    final tokens = context.protoTokens;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: tokens.detailPanelFill,
        border: Border.all(color: tokens.detailPanelBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '签到结果待确认',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: tokens.detailTitle,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '上次提交未收到确定结果。请查询记录并核实，暂勿重复签到。',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              height: 1.55,
              color: tokens.detailRowVal,
            ),
          ),
          for (final key in entries) ...[
            const SizedBox(height: AppSpacing.space3),
            Text(
              '批次编号 ${key.$3}',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.detailTitle,
              ),
            ),
            if (_messages[key] case final message?) ...[
              const SizedBox(height: AppSpacing.space1),
              Text(
                message,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 12,
                  height: 1.55,
                  color: tokens.detailRowVal,
                ),
              ),
            ],
            AppButton(
              key: ValueKey('queryPendingSignIn-${key.$3}'),
              label: _checking.contains(key) ? '正在查询…' : '查询签到记录',
              variant: AppButtonVariant.text,
              icon: Icons.search_rounded,
              onPressed: _checking.contains(key)
                  ? null
                  : () => _query(session, key),
            ),
          ],
        ],
      ),
    );
  }
}
