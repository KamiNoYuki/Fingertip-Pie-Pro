import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../shared/widgets/foundation/app_dialog_action.dart';
import '../providers/network_inspector_provider.dart';
import '../widgets/network_inspector_widgets.dart';
import '../widgets/network_request_detail.dart';

class NetworkInspectorPage extends ConsumerStatefulWidget {
  const NetworkInspectorPage({super.key, this.selectedRequestId});

  final String? selectedRequestId;

  @override
  ConsumerState<NetworkInspectorPage> createState() =>
      _NetworkInspectorPageState();
}

class _NetworkInspectorPageState extends ConsumerState<NetworkInspectorPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  int _unseenRequests = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (_isNearBottom && _unseenRequests != 0) {
      setState(() => _unseenRequests = 0);
    }
  }

  bool get _isNearBottom =>
      !_scrollController.hasClients ||
      _scrollController.position.maxScrollExtent -
              _scrollController.position.pixels <
          80;

  @override
  Widget build(BuildContext context) {
    final inspector = ref.watch(networkInspectorProvider);
    ref.listen(networkInspectorProvider.select((value) => value.totalCount), (
      previous,
      next,
    ) {
      if (previous == null || next <= previous) return;
      final added = next - previous;
      if (_isNearBottom) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToLatest());
      } else {
        setState(() => _unseenRequests += added);
      }
    });
    final width = MediaQuery.sizeOf(context).width;
    final splitView = width >= 1000;
    final selected = widget.selectedRequestId == null
        ? null
        : ref
              .read(networkInspectorProvider.notifier)
              .findById(widget.selectedRequestId!);

    if (!kDebugMode) {
      return const Scaffold(
        body: Center(child: Text('Network Inspector 仅在 Debug 模式启用')),
      );
    }
    if (!splitView && widget.selectedRequestId != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('请求详情')),
        body: selected == null
            ? const _MissingRequest()
            : NetworkRequestDetail(record: selected),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Network Inspector · ${inspector.totalCount}'),
        actions: [
          IconButton(
            tooltip: '清空请求记录',
            onPressed: inspector.totalCount == 0 ? null : _confirmClear,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: splitView
          ? LayoutBuilder(
              builder: (context, constraints) {
                final listWidth = math.min(
                  500.0,
                  math.max(390.0, constraints.maxWidth * 0.4),
                );
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: listWidth,
                      child: _buildList(inspector, selected?.id),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: selected == null
                          ? const _SelectRequest()
                          : NetworkRequestDetail(record: selected),
                    ),
                  ],
                );
              },
            )
          : _buildList(inspector, null),
    );
  }

  Widget _buildList(NetworkInspectorState inspector, String? selectedId) {
    return Stack(
      children: [
        Column(
          children: [
            _Filters(
              state: inspector,
              searchController: _searchController,
              onSearchChanged: ref
                  .read(networkInspectorProvider.notifier)
                  .setSearchQuery,
              onMethodChanged: ref
                  .read(networkInspectorProvider.notifier)
                  .setMethod,
              onStatusChanged: ref
                  .read(networkInspectorProvider.notifier)
                  .setStatusFilter,
            ),
            const Divider(height: 1),
            Expanded(
              child: inspector.records.isEmpty
                  ? _EmptyRequests(hasFilters: inspector.totalCount > 0)
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: inspector.records.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final record = inspector.records[index];
                        return NetworkRequestTile(
                          key: ValueKey(record.id),
                          record: record,
                          selected: selectedId == record.id,
                          onTap: () {
                            final location =
                                '${RouteNames.networkInspector}/${record.id}';
                            if (MediaQuery.sizeOf(context).width >= 1000) {
                              context.go(location);
                            } else {
                              context.push(location);
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
        if (_unseenRequests > 0)
          Positioned(
            left: 0,
            right: 0,
            bottom: 16,
            child: Center(
              child: FilledButton.icon(
                onPressed: _scrollToLatest,
                icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                label: Text('有 $_unseenRequests 条新请求'),
              ),
            ),
          ),
      ],
    );
  }

  void _scrollToLatest() {
    if (!mounted || !_scrollController.hasClients) return;
    setState(() => _unseenRequests = 0);
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空请求记录？'),
        content: Text(
          defaultTargetPlatform == TargetPlatform.android
              ? '只清空检查器列表；已保存到下载目录的 HAR 文件不会删除。'
              : '只会清空调试记录，不会影响真实请求、业务数据或登录状态。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          AppDialogAction(
            child: FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('清空'),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(networkInspectorProvider.notifier).clear();
      if (mounted && widget.selectedRequestId != null) {
        context.go(RouteNames.networkInspector);
      }
    }
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.state,
    required this.searchController,
    required this.onSearchChanged,
    required this.onMethodChanged,
    required this.onStatusChanged,
  });

  final NetworkInspectorState state;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onMethodChanged;
  final ValueChanged<NetworkStatusFilter> onStatusChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: '搜索 URL、Path 或 Host',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: state.searchQuery.isEmpty
                ? null
                : IconButton(
                    tooltip: '清除搜索',
                    onPressed: () {
                      searchController.clear();
                      onSearchChanged('');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth < 430
                ? constraints.maxWidth
                : (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey(state.method),
                    initialValue: state.method,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Method',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('全部')),
                      for (final method in state.availableMethods)
                        DropdownMenuItem(value: method, child: Text(method)),
                    ],
                    onChanged: onMethodChanged,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: DropdownButtonFormField<NetworkStatusFilter>(
                    initialValue: state.statusFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: '状态',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: NetworkStatusFilter.all,
                        child: Text('全部'),
                      ),
                      DropdownMenuItem(
                        value: NetworkStatusFilter.success,
                        child: Text('成功'),
                      ),
                      DropdownMenuItem(
                        value: NetworkStatusFilter.failed,
                        child: Text('失败'),
                      ),
                      DropdownMenuItem(
                        value: NetworkStatusFilter.pending,
                        child: Text('请求中'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) onStatusChanged(value);
                    },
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

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests({required this.hasFilters});

  final bool hasFilters;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasFilters ? Icons.filter_alt_off_outlined : Icons.http_rounded,
            size: 48,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 14),
          Text(
            hasFilters ? '没有匹配的请求' : '暂无网络请求',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters ? '调整搜索或筛选条件' : 'App 发起请求后会实时显示在这里',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SelectRequest extends StatelessWidget {
  const _SelectRequest();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.data_object_rounded,
          size: 52,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        const Text('选择一条请求查看详情'),
      ],
    ),
  );
}

class _MissingRequest extends StatelessWidget {
  const _MissingRequest();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('该请求记录已被清空或超过保留上限'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => context.go(RouteNames.networkInspector),
          child: const Text('返回请求列表'),
        ),
      ],
    ),
  );
}
