// 签到记录页（08 `history_page.dart` 1:1）。
//
// 标题带数量（第 1 页 `total`，如“签到记录 (5)”）；每条记录：
// 活动标题/时间/地点 + 两组按钮「签到 x/y」与「签退 x」；
// 点批次弹 bottom sheet（G8：正式项目原用 AlertDialog）；
// 加载更多每次 +1 服务端页（每页 10 条，08 的 +4 是演示分页，
// 正式项目沿用服务端分页）；下拉刷新（AppPullRefresh）。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/sign_history_repository.dart';
import '../providers/sign_history_provider.dart';
import '../widgets/activity_metadata_row.dart';

class SignHistoryPage extends ConsumerStatefulWidget {
  const SignHistoryPage({super.key});
  @override
  ConsumerState<SignHistoryPage> createState() => _SignHistoryPageState();
}

class _SignHistoryPageState extends ConsumerState<SignHistoryPage> {
  int pageCount = 1;

  Future<void> _onRefresh() async {
    for (var i = 1; i <= pageCount; i++) {
      ref.invalidate(signHistoryPageProvider(i));
    }
    setState(() => pageCount = 1);
    try {
      await ref.read(signHistoryPageProvider(1).future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.asData?.value?.jwtToken != next.asData?.value?.jwtToken &&
          pageCount != 1) {
        setState(() => pageCount = 1);
      }
    });
    final tokens = context.protoTokens;
    final pages = [
      for (var i = 1; i <= pageCount; i++)
        ref.watch(signHistoryPageProvider(i)),
    ];
    final total = pages.first.asData?.value.total;
    final children = <Widget>[];
    for (var i = 0; i < pages.length; i++) {
      final index = i + 1;
      pages[i].when(
        skipLoadingOnRefresh: false,
        skipError: false,
        loading: () =>
            children.add(const Center(child: CircularProgressIndicator())),
        error: (error, _) => children.add(
          AppErrorState(
            message: error is ApiException ? error.message : '签到记录加载失败，请重试。',
            onRetry: () => ref.invalidate(signHistoryPageProvider(index)),
          ),
        ),
        data: (result) {
          final items = result.records;
          if (i == 0 && items.isEmpty) {
            children.add(
              const ProtoPfEmptyState(icon: 'activity', heading: '暂无签到记录'),
            );
          }
          for (final item in items) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _HistoryCard(
                  record: item,
                  onShowBatches: (type) => _showBatches(context, item, type),
                ),
              ),
            );
          }
        },
      );
    }
    final last = pages.last.asData?.value;
    if (!pages.last.isLoading &&
        !pages.last.hasError &&
        last != null &&
        last.records.length == 10 &&
        (last.total == null || pageCount * 10 < last.total!)) {
      children.add(
        ProtoPfMoreButton(
          label: '加载更多',
          onTap: () => setState(() => pageCount++),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '签到记录${total != null ? ' ($total)' : ''}',
          style: const TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.32,
          ),
        ),
      ),
      body: Container(
        color: tokens.pfBg,
        child: ContentWidth(
          maxWidth: 580,
          child: AppPullRefresh(
            onRefresh: _onRefresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showBatches(BuildContext context, SignHistoryRecord record, int type) {
    showProtoDetailSheet<void>(
      context,
      _BatchSheet(record: record, type: type),
    );
  }
}

/// 签到记录卡片（08 `_HistoryCard`：圆角 11 卡片 + 活动图标 +
// 标题/时间/地点 + 两组批次按钮）。
class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.record, required this.onShowBatches});

  final SignHistoryRecord record;
  final ValueChanged<int> onShowBatches;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.pfCard,
        border: Border.all(color: tokens.pfLine),
        borderRadius: BorderRadius.circular(11),
        boxShadow: [
          BoxShadow(
            color: tokens.pfShadow,
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ProtoPfRoundIcon('activity'),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.name.isEmpty ? '活动' : record.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 13,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: tokens.pfText,
                      ),
                    ),
                    const SizedBox(height: 5),
                    if (record.beginTime.isNotEmpty)
                      ActivityMetadataRow(
                        icon: 'calendar',
                        text: record.beginTime,
                      ),
                    if (record.siteName.isNotEmpty)
                      ActivityMetadataRow(icon: 'pin', text: record.siteName),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: ProtoPfBatchButton(
                  label: '签到',
                  value:
                      '${record.signedNumber ?? '—'} / ${record.signNumber ?? '—'}',
                  onTap: () => onShowBatches(1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ProtoPfBatchButton(
                  label: '签退',
                  value: '${record.signOutNumber ?? '—'}',
                  onTap: () => onShowBatches(2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 签到/签退批次 bottom sheet（08 `showPfBatchSheet`：标题 + 活动名 +
// 批次行（圆点 + 名称 + 时间段 + 状态标签）；G8：正式项目原用
// AlertDialog，改 bottom sheet；数据用真实 `signBatchesProvider`）。
class _BatchSheet extends ConsumerWidget {
  const _BatchSheet({required this.record, required this.type});

  final SignHistoryRecord record;
  final int type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.protoTokens;
    final key = (activityId: record.activityId, type: type);
    final result = ref.watch(signBatchesProvider(key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        protoSheetHeading(context, type == 1 ? '签到批次' : '签退批次'),
        ProtoPfSheetSub(record.name.isEmpty ? '活动' : record.name),
        result.when(
          skipLoadingOnRefresh: false,
          skipError: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: error is ApiException ? error.message : '批次加载失败，请重试。',
            onRetry: () => ref.invalidate(signBatchesProvider(key)),
          ),
          data: (items) => items.isEmpty
              ? const Text('暂无批次记录')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in items)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: tokens.pfLine),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: tokens.pfBatchDot,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name.isEmpty ? '批次' : item.name,
                                    style: TextStyle(
                                      fontFamily: ProtoTokens.fontFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.pfText,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    [
                                      item.beginTime,
                                      item.endTime,
                                    ].where((s) => s.isNotEmpty).join(' — '),
                                    style: TextStyle(
                                      fontFamily: ProtoTokens.fontFamily,
                                      fontSize: 10,
                                      color: tokens.pfMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ProtoPfTag(
                              label: _batchStatusText(item, type),
                              tone: _batchDone(item, type)
                                  ? ProtoPfTagTone.positive
                                  : ProtoPfTagTone.muted,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 15),
          child: ProtoDetailButton.secondary(
            flex: false,
            label: '关闭',
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }
}

String _batchStatusText(SignBatch item, int type) {
  final name = item.statusName.trim();
  if (name.isNotEmpty) return name;
  final status = item.displaySignStatus ?? item.signStatus;
  if (status == 1) return type == 2 ? '已签退' : '已签到';
  if (status == 0 && type == 2) return '未签退';
  // The original history template displays 未签到 for the remaining branch.
  return '未签到';
}

/// 批次是否已完成（标签 tone 用）：服务端状态名已签到/已签退，
// 或 displaySignStatus/signStatus == 1。
bool _batchDone(SignBatch item, int type) {
  final name = item.statusName.trim();
  if (name == '已签到' || name == '已签退') return true;
  if (name.isNotEmpty) return false;
  return (item.displaySignStatus ?? item.signStatus) == 1;
}
