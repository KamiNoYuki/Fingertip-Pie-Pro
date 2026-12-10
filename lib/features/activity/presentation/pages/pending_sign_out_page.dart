// 待签退页（08 `pending_page.dart` 1:1）。
//
// 两组同屏（U27）：「签退中」（buttonStatus 2，warm 标签）+「未签退」
// （buttonStatus 3，muted 标签）；每组显示 server total（第 1 页
// `total`）、独立分页与加载/错误态（加载更多仅当
// `last.rawCount == 10 && pageCount * 10 < last.total`）；
// 卡片用活动卡片变体（封面 98 + 地点/时间 + 组标签 + 箭头）；
// 组织活动（isOrganized == true）与类型待确认（null）点按不出详情，
// 而是 toast 提示；底部提示「签退情况以活动实时状态为准」；
// 下拉刷新（AppPullRefresh）两组同时回到第 1 页。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/activity_repository.dart';
import '../providers/pending_sign_out_provider.dart';
import '../widgets/activity_metadata_row.dart';

class PendingSignOutPageView extends ConsumerStatefulWidget {
  const PendingSignOutPageView({super.key});
  @override
  ConsumerState<PendingSignOutPageView> createState() =>
      _PendingSignOutPageViewState();
}

class _PendingSignOutPageViewState
    extends ConsumerState<PendingSignOutPageView> {
  int _pageCount2 = 1;
  int _pageCount3 = 1;

  void _refresh() {
    ref.invalidate(pendingSignOutProvider((status: 2, page: 1)));
    ref.invalidate(pendingSignOutProvider((status: 3, page: 1)));
    setState(() {
      _pageCount2 = 1;
      _pageCount3 = 1;
    });
  }

  Future<void> _onRefresh() async {
    _refresh();
    try {
      await Future.wait([
        ref.read(pendingSignOutProvider((status: 2, page: 1)).future),
        ref.read(pendingSignOutProvider((status: 3, page: 1)).future),
      ]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.asData?.value?.jwtToken != next.asData?.value?.jwtToken &&
          (_pageCount2 != 1 || _pageCount3 != 1)) {
        _refresh();
      }
    });
    final tokens = context.protoTokens;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '待签退',
          style: TextStyle(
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
                children: [
                  _PendingGroup(
                    title: '签退中',
                    status: 2,
                    tagTone: ProtoPfTagTone.warm,
                    first: true,
                    pageCount: _pageCount2,
                    onLoadMore: () => setState(() => _pageCount2++),
                    onDetailReturned: _refresh,
                  ),
                  _PendingGroup(
                    title: '未签退',
                    status: 3,
                    tagTone: ProtoPfTagTone.muted,
                    pageCount: _pageCount3,
                    onLoadMore: () => setState(() => _pageCount3++),
                    onDetailReturned: _refresh,
                  ),
                  const ProtoPfFooterNote('签退情况以活动实时状态为准'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 待签退分组（08 `_PendingGroup`：组头 + 空态「暂无活动」+ 卡片；
// 每组独立分页、独立加载/错误态）。
class _PendingGroup extends ConsumerWidget {
  const _PendingGroup({
    required this.title,
    required this.status,
    required this.tagTone,
    required this.pageCount,
    required this.onLoadMore,
    required this.onDetailReturned,
    this.first = false,
  });

  final String title;
  final int status;
  final ProtoPfTagTone tagTone;
  final int pageCount;
  final VoidCallback onLoadMore;
  final VoidCallback onDetailReturned;
  final bool first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = [
      for (var i = 1; i <= pageCount; i++)
        ref.watch(pendingSignOutProvider((status: status, page: i))),
    ];
    final total = pages.first.asData?.value.total ?? 0;
    final children = <Widget>[
      ProtoPfSectionHead(title: title, count: total, first: first),
    ];
    for (var i = 0; i < pages.length; i++) {
      final page = i + 1;
      pages[i].when(
        skipLoadingOnRefresh: false,
        skipError: false,
        loading: () =>
            children.add(const Center(child: CircularProgressIndicator())),
        error: (error, _) => children.add(
          AppErrorState(
            message: error is ApiException ? error.message : '待签退活动加载失败。',
            onRetry: () => ref.invalidate(
              pendingSignOutProvider((status: status, page: page)),
            ),
          ),
        ),
        data: (result) {
          if (page == 1 && result.records.isEmpty) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 14),
                child: Text(
                  '暂无活动',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 11,
                    color: context.protoTokens.pfMuted,
                  ),
                ),
              ),
            );
          }
          for (final item in result.records) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PendingCard(
                  item: item,
                  groupTitle: title,
                  tagTone: tagTone,
                  onDetailReturned: onDetailReturned,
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
        last.rawCount == 10 &&
        pageCount * 10 < last.total) {
      children.add(ProtoPfMoreButton(label: '加载更多', onTap: onLoadMore));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// 待签退卡片（08 `_PendingCard`：圆角 11 卡片 + 封面 98 +
// 地点/时间 + 组标签 + 箭头；组织活动与类型待确认点按 toast）。
class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.item,
    required this.groupTitle,
    required this.tagTone,
    required this.onDetailReturned,
  });

  final PendingSignOutActivity item;
  final String groupTitle;
  final ProtoPfTagTone tagTone;
  final VoidCallback onDetailReturned;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final activity = item.activity;
    final note = item.isOrganized == true
        ? '组织活动请在小程序中查看'
        : item.isOrganized == null
        ? '活动类型暂无法确认'
        : null;
    return Container(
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
      child: InkWell(
        onTap: () {
          if (note != null) {
            showAppToast(context, note);
          } else {
            context
                .push(
                  '${RouteNames.activity}/${Uri.encodeComponent(activity.id)}',
                )
                .then((_) => onDetailReturned());
          }
        },
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ProtoPfCover(
                coverUrl: activity.coverUrl,
                width: 98,
                height: 98 * 232 / 322,
                placeholderFill: tokens.pfSoft,
                placeholderIconColor: tokens.pfMuted,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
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
                    const SizedBox(height: 4),
                    ProtoPfTag(label: groupTitle, tone: tagTone),
                    const SizedBox(height: 3),
                    ActivityMetadataRow(
                      topSpacing: 3,
                      icon: 'pin',
                      text: activity.location.isEmpty
                          ? '地点待定'
                          : activity.location,
                    ),
                    ActivityMetadataRow(
                      topSpacing: 3,
                      icon: 'calendar',
                      text: activity.startsAt == null
                          ? '时间待定'
                          : formatActivityDateTime(activity.startsAt!),
                    ),
                    if (note != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            ProtoIcon('info', size: 13, color: tokens.pfMuted),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                note,
                                style: TextStyle(
                                  fontFamily: ProtoTokens.fontFamily,
                                  fontSize: 10,
                                  height: 1.35,
                                  color: tokens.pfMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              ProtoIcon('arrow', size: 15, color: tokens.pfArrow),
            ],
          ),
        ),
      ),
    );
  }
}
