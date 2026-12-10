import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/network/inspector/network_request_record.dart';

extension NetworkRequestStatusView on NetworkRequestStatus {
  String get label => switch (this) {
    NetworkRequestStatus.pending => '请求中',
    NetworkRequestStatus.success => '成功',
    NetworkRequestStatus.httpError => 'HTTP 错误',
    NetworkRequestStatus.networkError => '网络错误',
    NetworkRequestStatus.timeout => '超时',
    NetworkRequestStatus.cancelled => '已取消',
    NetworkRequestStatus.parseError => '解析错误',
    NetworkRequestStatus.unknownError => '未知错误',
  };

  Color color(ColorScheme colors) => switch (this) {
    NetworkRequestStatus.pending => colors.tertiary,
    NetworkRequestStatus.success => const Color(0xFF2E7D32),
    NetworkRequestStatus.httpError ||
    NetworkRequestStatus.networkError ||
    NetworkRequestStatus.timeout ||
    NetworkRequestStatus.parseError ||
    NetworkRequestStatus.unknownError => colors.error,
    NetworkRequestStatus.cancelled => colors.onSurfaceVariant,
  };
}

class NetworkMethodBadge extends StatelessWidget {
  const NetworkMethodBadge(this.method, {super.key});

  final String method;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 54),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        method,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.fade,
        style: TextStyle(
          color: colors.onPrimaryContainer,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}

class NetworkStatusBadge extends StatelessWidget {
  const NetworkStatusBadge(this.status, {super.key, this.statusCode});

  final NetworkRequestStatus status;
  final int? statusCode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = status.color(colors);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        statusCode == null ? status.label : '${statusCode!} · ${status.label}',
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class NetworkRequestTile extends StatelessWidget {
  const NetworkRequestTile({
    super.key,
    required this.record,
    required this.onTap,
    this.selected = false,
  });

  final NetworkRequestRecord record;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: selected ? colors.secondaryContainer : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      record.host,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        NetworkStatusBadge(
                          record.status,
                          statusCode: record.statusCode,
                        ),
                        _Meta(
                          icon: Icons.timer_outlined,
                          text: formatDuration(record),
                        ),
                        _Meta(
                          icon: Icons.schedule_rounded,
                          text: formatTime(record.startedAt),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        size: 14,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      const SizedBox(width: 4),
      Text(
        text,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 12,
        ),
      ),
    ],
  );
}

class InspectorCodeViewer extends StatelessWidget {
  const InspectorCodeViewer({
    super.key,
    required this.content,
    required this.copyLabel,
    this.truncated = false,
  });

  final String content;
  final String copyLabel;
  final bool truncated;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final display = content.isEmpty ? '(empty)' : formatCode(content);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (truncated)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      '内容过大，仅展示前 64 KiB',
                      style: TextStyle(color: colors.tertiary, fontSize: 12),
                    ),
                  ),
                )
              else
                const Spacer(),
              IconButton(
                tooltip: copyLabel,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: display));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('已复制')));
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
              ),
            ],
          ),
          const Divider(height: 1),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420, minHeight: 72),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                display,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String formatCode(String content) {
  try {
    return const JsonEncoder.withIndent('  ').convert(jsonDecode(content));
  } catch (_) {
    return content;
  }
}

String formatDuration(NetworkRequestRecord record) {
  final duration = record.duration;
  return duration == null ? '等待中' : '${duration.inMilliseconds} ms';
}

String formatTime(DateTime time, {bool milliseconds = false}) {
  String two(int value) => value.toString().padLeft(2, '0');
  final base = '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  return milliseconds
      ? '$base.${time.millisecond.toString().padLeft(3, '0')}'
      : base;
}

String formatBytes(int value) {
  if (value < 1024) return '$value B';
  if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)} KiB';
  return '${(value / (1024 * 1024)).toStringAsFixed(1)} MiB';
}
