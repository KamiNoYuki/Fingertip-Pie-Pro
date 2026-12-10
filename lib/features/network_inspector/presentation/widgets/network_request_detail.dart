import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/network/inspector/network_request_record.dart';
import 'network_inspector_widgets.dart';

class NetworkRequestDetail extends StatelessWidget {
  const NetworkRequestDetail({super.key, required this.record});

  final NetworkRequestRecord record;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NetworkMethodBadge(record.method),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.path,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 8),
                    NetworkStatusBadge(
                      record.status,
                      statusCode: record.statusCode,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const TabBar(
          tabs: [
            Tab(text: '概览'),
            Tab(text: 'Request'),
            Tab(text: 'Response'),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              _OverviewTab(record: record),
              _RequestTab(record: record),
              _ResponseTab(record: record),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.record});

  final NetworkRequestRecord record;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      _Section(
        title: '请求概览',
        child: _KeyValueList(
          values: {
            'Request ID': record.id,
            'Method': record.method,
            '完整 URL': record.url,
            'Host': record.host,
            'Path': record.path,
            'Status Code': record.statusCode?.toString() ?? '-',
            '请求状态': record.status.label,
            '开始时间': formatTime(record.startedAt, milliseconds: true),
            '结束时间': record.completedAt == null
                ? '-'
                : formatTime(record.completedAt!, milliseconds: true),
            '总耗时': formatDuration(record),
            '请求大小': formatBytes(record.requestSize),
            '响应大小': formatBytes(record.responseSize),
            'Content-Type': record.contentType ?? '-',
          },
        ),
      ),
      if (record.error != null) ...[
        const SizedBox(height: 24),
        _Section(
          title: '异常信息',
          child: InspectorCodeViewer(
            content: [
              if (record.errorType != null) 'Type: ${record.errorType}',
              record.error!,
            ].join('\n'),
            copyLabel: '复制异常信息',
          ),
        ),
      ],
    ],
  );
}

class _RequestTab extends StatelessWidget {
  const _RequestTab({required this.record});

  final NetworkRequestRecord record;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      _Section(
        title: 'URL',
        child: InspectorCodeViewer(content: record.url, copyLabel: '复制 URL'),
      ),
      const SizedBox(height: 24),
      _Section(
        title: 'Query Parameters',
        child: _KeyValueList(
          values: record.queryParameters,
          emptyLabel: '无 Query Parameters',
        ),
      ),
      const SizedBox(height: 24),
      _Section(
        title: 'Request Headers',
        child: _KeyValueList(
          values: record.requestHeaders,
          emptyLabel: '无 Request Headers',
          copyLabel: '复制 Request Headers',
        ),
      ),
      const SizedBox(height: 24),
      _Section(
        title: 'Request Body',
        child: InspectorCodeViewer(
          content: record.requestBody.content,
          copyLabel: '复制 Request Body',
          truncated: record.requestBody.truncated,
        ),
      ),
    ],
  );
}

class _ResponseTab extends StatelessWidget {
  const _ResponseTab({required this.record});

  final NetworkRequestRecord record;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      _Section(
        title: 'Status',
        child: _KeyValueList(
          values: {
            'HTTP Status': record.statusCode?.toString() ?? '-',
            '状态': record.status.label,
            '耗时': formatDuration(record),
            if (record.errorType != null) '错误类型': record.errorType!,
          },
        ),
      ),
      const SizedBox(height: 24),
      _Section(
        title: 'Response Headers',
        child: _KeyValueList(
          values: record.responseHeaders,
          emptyLabel: '无 Response Headers',
          copyLabel: '复制 Response Headers',
        ),
      ),
      const SizedBox(height: 24),
      _Section(
        title: 'Response Body',
        child: InspectorCodeViewer(
          content: record.responseBody.content,
          copyLabel: '复制 Response Body',
          truncated: record.responseBody.truncated,
        ),
      ),
      if (record.error != null) ...[
        const SizedBox(height: 24),
        _Section(
          title: 'Error',
          child: InspectorCodeViewer(
            content: record.error!,
            copyLabel: '复制异常信息',
          ),
        ),
      ],
    ],
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 10),
      child,
    ],
  );
}

class _KeyValueList extends StatelessWidget {
  const _KeyValueList({
    required this.values,
    this.emptyLabel = '暂无数据',
    this.copyLabel,
  });

  final Map<String, Object?> values;
  final String emptyLabel;
  final String? copyLabel;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return Text(
        emptyLabel,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      );
    }
    final entries = values.entries.toList(growable: false);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          if (copyLabel != null) ...[
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: copyLabel,
                onPressed: () => _copy(context),
                icon: const Icon(Icons.copy_rounded, size: 18),
              ),
            ),
            const Divider(height: 1),
          ],
          for (var index = 0; index < entries.length; index++) ...[
            _KeyValueRow(
              name: entries[index].key,
              value: _displayValue(entries[index].value),
            ),
            if (index != entries.length - 1)
              const Divider(height: 1, indent: 12, endIndent: 12),
          ],
        ],
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    final text = values.entries
        .map((entry) => '${entry.key}: ${_displayValue(entry.value)}')
        .join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('已复制')));
  }

  String _displayValue(Object? value) {
    if (value is Map || value is List) {
      return const JsonEncoder.withIndent('  ').convert(value);
    }
    return value?.toString() ?? 'null';
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({required this.name, required this.value});

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final nameWidget = SelectableText(
          name,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            fontFamily: 'monospace',
          ),
        );
        final valueWidget = SelectableText(
          value,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
        );
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [nameWidget, const SizedBox(height: 6), valueWidget],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 144, child: nameWidget),
            const SizedBox(width: 12),
            Expanded(child: valueWidget),
          ],
        );
      },
    ),
  );
}
