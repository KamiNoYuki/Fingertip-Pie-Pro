import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/profile_scores.dart';
import '../providers/profile_scores_provider.dart';
import '../widgets/profile_score_widgets.dart';

class ProfileScorePage extends ConsumerStatefulWidget {
  const ProfileScorePage({super.key, required this.board});
  final ScoreBoard board;

  @override
  ConsumerState<ProfileScorePage> createState() => _ProfileScorePageState();
}

class _ProfileScorePageState extends ConsumerState<ProfileScorePage> {
  String _type = '';
  String? _year;
  int _pageCount = 1;

  ScoreBoard get board => widget.board;
  bool get _isFitness => board == ScoreBoard.fitness;

  PointPageQuery _query(String id, String type, int page) =>
      (board: board, id: id, type: type, page: page);

  Future<void> _refresh() async {
    try {
      if (_isFitness) {
        await ref.refresh(fitnessResultsProvider.future).then<void>((_) {});
        return;
      }
      final summary = ref.read(pointSummaryProvider(board)).asData?.value;
      if (summary case PointSummary(:final id?, :final groups)) {
        final types = {
          '',
          _type,
          ...groups.map((group) => group.type).whereType<String>(),
        };
        for (final type in types) {
          for (var page = 1; page <= _pageCount; page++) {
            ref.invalidate(pointPageProvider(_query(id, type, page)));
          }
        }
      }
      setState(() => _pageCount = 1);
      await ref.refresh(pointSummaryProvider(board).future).then<void>((_) {});
    } catch (_) {
      // The watched provider renders the error and retry action.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.asData?.value?.jwtToken != next.asData?.value?.jwtToken) {
        setState(() {
          _type = '';
          _year = null;
          _pageCount = 1;
        });
      }
    });
    final colors = ScoreColors(context, board);
    final tokens = context.protoTokens;
    final result = _isFitness
        ? ref.watch(fitnessResultsProvider)
        : ref.watch(pointSummaryProvider(board));
    final content = result.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      loading: () => const _ScorePageSkeleton(),
      error: (error, _) => _error(colors, error, _refresh),
      data: (data) => switch (data) {
        null => _ScoreMessage(
          board: board,
          colors: colors,
          title: '完成问卷后可查看',
          detail: '请在原小程序完成相关问卷。',
        ),
        final PointSummary summary => _pointsContent(colors, summary),
        final List<FitnessYear> years => _fitnessContent(colors, years),
        _ => throw StateError('Unsupported score data'),
      },
    );
    return Scaffold(
      backgroundColor: tokens.pfBg,
      appBar: AppBar(
        backgroundColor: tokens.pfBg,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 48,
        leadingWidth: 72,
        centerTitle: true,
        leading: IconButton(
          icon: ProtoIcon('back', size: 19, color: tokens.pfText),
          tooltip: '返回我的',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.profile);
            }
          },
        ),
        title: Text(
          board.title,
          style: colors
              .text(16, weight: FontWeight.w600, color: tokens.pfText)
              .copyWith(letterSpacing: .32),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: tokens.pfLine),
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) => ContentWidth(
            maxWidth: constraints.maxWidth >= ScoreLayout.detailWide
                ? 960
                : 620,
            child: AppPullRefresh(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  constraints.maxWidth <= 350 ? 15 : 20,
                  16,
                  constraints.maxWidth <= 350 ? 15 : 20,
                  28,
                ),
                children: [content],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _error(ScoreColors colors, Object error, VoidCallback retry) =>
      _ScoreMessage(
        board: board,
        colors: colors,
        title: '成绩加载失败',
        detail: error is ApiException ? error.message : '请稍后重试。',
        retry: retry,
      );

  Widget _pointsContent(ScoreColors colors, PointSummary summary) {
    final activeType = summary.groups.any((group) => group.type == _type)
        ? _type
        : '';
    final id = summary.id;
    final providers = [
      if (id != null)
        for (var page = 1; page <= _pageCount; page++)
          pointPageProvider(_query(id, activeType, page)),
    ];
    final pages = providers.map(ref.watch).toList();
    final total = pages.firstOrNull?.asData?.value.total;
    final overallTotal = id == null || activeType.isEmpty
        ? total
        : ref.watch(pointPageProvider(_query(id, '', 1))).asData?.value.total;
    final records = [
      for (final state in pages) ...?state.asData?.value.records,
    ];
    final groupNames = {
      for (final group in summary.groups) group.type: group.name,
    };
    final groupById = id == null || activeType.isNotEmpty
        ? const <String, String>{}
        : _readRecordGroups(id, records, summary.groups);

    return _ScoreColumns(
      leading: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SummaryCard(
            board: board,
            colors: colors,
            label: '累计积分',
            score: summary.total,
            metadata: overallTotal != null ? '$overallTotal 条积分记录' : null,
          ),
          const SizedBox(height: ScoreLayout.sectionGap),
          _SectionHeading(
            colors: colors,
            title: '积分分类',
            end: _ScoreControl(
              colors: colors,
              selected: activeType.isEmpty,
              onTap: () => _selectType(''),
              child: const Text('全部'),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 6.0;
              final width = (constraints.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final group in summary.groups)
                    if (group.type case final type?)
                      SizedBox(
                        width: width,
                        child: _ScoreControl(
                          colors: colors,
                          selected: type == activeType,
                          onTap: () => _selectType(type),
                          child: Row(
                            children: [
                              Expanded(child: Text(group.name ?? type)),
                              const SizedBox(width: 5),
                              Text(
                                group.value == null
                                    ? '—'
                                    : '${displayScore(group.value)}分',
                                style: colors.text(
                                  13,
                                  color: colors.accent,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              );
            },
          ),
        ],
      ),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeading(
            colors: colors,
            title: '积分明细',
            end: total == null
                ? null
                : Text('$total 条', style: colors.text(13, color: colors.muted)),
          ),
          if (id == null)
            _ScoreMessage(board: board, colors: colors, title: '暂无积分记录')
          else ...[
            if (records.isNotEmpty)
              _PointRecords(
                colors: colors,
                records: records,
                groupNames: groupNames,
                groupById: groupById,
                activeType: activeType,
              ),
            for (final (index, state) in pages.indexed)
              state.when(
                skipLoadingOnRefresh: false,
                loading: () => const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: AppSkeleton(
                    variant: AppSkeletonVariant.card,
                    height: 60,
                  ),
                ),
                error: (error, _) => _error(
                  colors,
                  error,
                  () => ref.invalidate(providers[index]),
                ),
                data: (data) => index == 0 && data.records.isEmpty
                    ? _ScoreMessage(
                        board: board,
                        colors: colors,
                        title: '暂无积分记录',
                      )
                    : const SizedBox.shrink(),
              ),
            if (pages.last.asData?.value.hasMore(_pageCount) == true)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ProtoPfMoreButton(
                  label: '加载更多',
                  onTap: () => setState(() => _pageCount++),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Map<String, String> _readRecordGroups(
    String id,
    List<PointRecord> records,
    List<PointGroup> groups,
  ) {
    final pendingIds = {
      for (final record in records)
        if (record.type == null && record.typeName == null && record.id != null)
          record.id!,
    };
    if (pendingIds.isEmpty) return const {};

    // The unfiltered endpoint omits category fields. Filtered pages supply
    // those labels through matching record IDs and share the filter's provider.
    final typesById = <String, String>{};
    for (final group in groups) {
      final type = group.type;
      if (type == null) continue;
      for (var page = 1; page <= _pageCount; page++) {
        final result = ref
            .watch(pointPageProvider(_query(id, type, page)))
            .asData
            ?.value;
        if (result == null) break;
        for (final record in result.records) {
          if (record.id case final recordId? when pendingIds.remove(recordId)) {
            typesById[recordId] = type;
          }
        }
        if (pendingIds.isEmpty) return typesById;
        if (!result.hasMore(page)) break;
      }
    }
    return typesById;
  }

  void _selectType(String type) {
    if (_type == type) return;
    setState(() {
      _type = type;
      _pageCount = 1;
    });
  }

  Widget _fitnessContent(ScoreColors colors, List<FitnessYear> years) {
    final year =
        years.where((item) => item.year == _year).firstOrNull ??
        years.firstOrNull;
    if (year == null) {
      return _ScoreMessage(board: board, colors: colors, title: '暂无体测成绩');
    }
    return _ScoreColumns(
      leading: _SummaryCard(
        board: board,
        colors: colors,
        label: '体测总分',
        score: year.score,
        badge: year.badge,
        control: PopupMenuButton<String>(
          tooltip: '测试年度',
          initialValue: year.year,
          color: colors.surface,
          onSelected: (value) => setState(() => _year = value),
          itemBuilder: (context) => [
            for (final item in years)
              PopupMenuItem(
                value: item.year!,
                child: Text('${item.year} 年', style: colors.text(14)),
              ),
          ],
          child: _ScoreControl(
            colors: colors,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${year.year} 年'),
                const SizedBox(width: 8),
                ProtoIcon('dtArrow', size: 13, color: colors.muted),
              ],
            ),
          ),
        ),
      ),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeading(
            colors: colors,
            title: '项目成绩',
            end: year.hasResults && year.items.isNotEmpty
                ? Text(
                    '${year.items.length} 项',
                    style: colors.text(13, color: colors.muted),
                  )
                : null,
          ),
          if (year.hasResults && year.items.isNotEmpty)
            _FitnessTable(colors: colors, items: year.items)
          else
            _ScoreMessage(board: board, colors: colors, title: '本年度暂无体测成绩'),
        ],
      ),
    );
  }
}

class _ScoreColumns extends StatelessWidget {
  const _ScoreColumns({required this.leading, required this.trailing});

  final Widget leading;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= ScoreLayout.detailWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: leading),
          const SizedBox(width: 24),
          Expanded(flex: 6, child: trailing),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        leading,
        const SizedBox(height: ScoreLayout.sectionGap),
        trailing,
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.board,
    required this.colors,
    required this.label,
    required this.score,
    this.badge,
    this.metadata,
    this.control,
  });

  final ScoreBoard board;
  final ScoreColors colors;
  final String label;
  final num? score;
  final String? badge;
  final String? metadata;
  final Widget? control;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: ScoreLayout.summaryHeight),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(ScoreLayout.radius),
      border: Border.all(color: Color.lerp(colors.tint, colors.accent, .16)!),
      gradient: LinearGradient(
        begin: const Alignment(-1, -.65),
        end: const Alignment(1, .65),
        colors: [colors.tint, colors.surface],
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        ScoreFold(color: colors.tint, summary: true),
        Positioned(
          right: 17,
          bottom: -12,
          child: ExcludeSemantics(
            child: Opacity(
              opacity: .27,
              child: Container(
                width: 100,
                height: 100,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: colors.tint,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.accent),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.accent),
                  ),
                  alignment: Alignment.center,
                  child: ProtoIcon(
                    scoreIcon(board),
                    size: 40,
                    color: colors.accent,
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: colors.text(
                        15,
                        weight: FontWeight.w700,
                        color: colors.accent,
                      ),
                    ),
                  ),
                  ?control,
                ],
              ),
              const SizedBox(height: 10),
              ScoreAmount(
                colors: colors,
                score: score,
                badge: badge,
                large: true,
              ),
              if (metadata case final value?) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.only(top: 9),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: colors.accent.withValues(alpha: .22),
                      ),
                    ),
                  ),
                  child: Text(
                    value,
                    style: colors.text(13, color: colors.muted),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.colors, required this.title, this.end});

  final ScoreColors colors;
  final String title;
  final Widget? end;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 30),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 16,
            decoration: BoxDecoration(
              color: colors.accentLine,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: colors.text(16, weight: FontWeight.w700),
              ),
            ),
          ),
          ?end,
        ],
      ),
    ),
  );
}

class _ScoreControl extends StatelessWidget {
  const _ScoreControl({
    required this.colors,
    required this.child,
    this.selected = false,
    this.onTap,
  });

  final ScoreColors colors;
  final Widget child;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: onTap == null ? null : selected,
    button: onTap == null ? null : true,
    child: Material(
      color: selected ? colors.tint : colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: selected ? colors.accentLine : colors.line),
        borderRadius: BorderRadius.circular(9),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: DefaultTextStyle(
            style: colors.text(
              14,
              color: selected ? colors.accent : colors.ink,
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _PointRecords extends StatelessWidget {
  const _PointRecords({
    required this.colors,
    required this.records,
    required this.groupNames,
    required this.groupById,
    required this.activeType,
  });
  final ScoreColors colors;
  final List<PointRecord> records;
  final Map<String?, String?> groupNames;
  final Map<String, String> groupById;
  final String activeType;

  @override
  Widget build(BuildContext context) {
    String format(DateTime date) =>
        '${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
    return ScoreCard(
      colors: colors,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          children: [
            for (final (index, record) in records.indexed) ...[
              if (index != 0)
                Divider(height: 1, thickness: 1, color: colors.line),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      ScoreBadge(
                        colors: colors,
                        neutral: true,
                        minHeight: 28,
                        label: record.date == null ? '—' : format(record.date!),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              record.name ?? '积分记录',
                              style: colors.text(15, weight: FontWeight.w600),
                            ),
                            if ([
                                  record.typeName ??
                                      groupNames[record.type ??
                                          groupById[record.id] ??
                                          activeType],
                                  record.role,
                                ].whereType<String>().join(' · ')
                                case final detail when detail.isNotEmpty)
                              Text(
                                detail,
                                style: colors.text(13, color: colors.muted),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ScoreBadge(
                        colors: colors,
                        minHeight: 28,
                        textSize: 15,
                        label:
                            '${(record.score ?? 0) > 0 ? '+' : ''}${displayScore(record.score)}',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FitnessTable extends StatelessWidget {
  const _FitnessTable({required this.colors, required this.items});

  final ScoreColors colors;
  final List<FitnessItem> items;

  @override
  Widget build(BuildContext context) => ScoreCard(
    colors: colors,
    child: Table(
      columnWidths: const {
        0: FlexColumnWidth(1.35),
        1: FlexColumnWidth(1.12),
        2: FlexColumnWidth(.65),
        3: FlexColumnWidth(.76),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(horizontalInside: BorderSide(color: colors.line)),
      children: [
        TableRow(
          decoration: BoxDecoration(color: colors.neutral),
          children: [
            for (final label in ['测试项目', '实测值', '得分', '等级'])
              _cell(
                Text(
                  label,
                  style: colors.text(
                    13,
                    color: colors.muted,
                    weight: FontWeight.w600,
                  ),
                ),
                first: label == '测试项目',
                last: label == '等级',
                header: true,
              ),
          ],
        ),
        for (final item in items)
          TableRow(
            children: [
              _cell(
                Text(
                  item.name!,
                  style: colors.text(14, weight: FontWeight.w600),
                ),
                first: true,
              ),
              _cell(
                Text(
                  item.value == null
                      ? '—'
                      : [item.value, item.unit].whereType<String>().join(' '),
                  style: colors.text(14, color: colors.muted),
                ),
              ),
              _cell(
                Text(
                  displayScore(item.score),
                  style: colors.text(14, weight: FontWeight.w700),
                ),
              ),
              _cell(
                item.level == null
                    ? Text('—', style: colors.text(12, color: colors.muted))
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ScoreBadge(
                          colors: colors,
                          label: item.level!,
                          neutral: item.level == '及格',
                        ),
                      ),
                last: true,
              ),
            ],
          ),
      ],
    ),
  );

  Widget _cell(
    Widget child, {
    bool first = false,
    bool last = false,
    bool header = false,
  }) => Container(
    constraints: BoxConstraints(minHeight: header ? 38 : 44),
    padding: EdgeInsets.fromLTRB(first ? 12 : 6, 9, last ? 12 : 6, 9),
    alignment: last ? Alignment.centerRight : Alignment.centerLeft,
    child: child,
  );
}

class _ScoreMessage extends StatelessWidget {
  const _ScoreMessage({
    required this.board,
    required this.colors,
    required this.title,
    this.detail,
    this.retry,
  });

  final ScoreBoard board;
  final ScoreColors colors;
  final String title;
  final String? detail;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => ScoreCard(
    colors: colors,
    child: Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 145),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScoreIcon(board, colors, large: true),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: colors.text(16, weight: FontWeight.w700),
            ),
            if (detail case final text?) ...[
              const SizedBox(height: 8),
              Text(
                text,
                textAlign: TextAlign.center,
                style: colors.text(14, color: colors.muted),
              ),
            ],
            if (retry case final action?) ...[
              const SizedBox(height: 8),
              _ScoreControl(
                colors: colors,
                onTap: action,
                selected: true,
                child: const Text('重试'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _ScorePageSkeleton extends StatelessWidget {
  const _ScorePageSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSkeleton(
        variant: AppSkeletonVariant.card,
        height: ScoreLayout.summaryHeight,
      ),
      SizedBox(height: 10),
      AppSkeleton(variant: AppSkeletonVariant.card, height: 54),
      SizedBox(height: 10),
      AppSkeleton(variant: AppSkeletonVariant.card, height: 54),
    ],
  );
}
