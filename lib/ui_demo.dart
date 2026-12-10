import 'package:flutter/material.dart';

import 'app/theme/app_colors.dart';
import 'app/theme/app_spacing.dart';
import 'app/theme/app_theme.dart';
import 'shared/widgets/foundation/foundation.dart';

void main() => runApp(const UiDemoApp());

/// 独立展示入口，不连接业务数据，也不改变应用的主题设置。
class UiDemoApp extends StatefulWidget {
  const UiDemoApp({super.key});

  @override
  State<UiDemoApp> createState() => _UiDemoAppState();
}

class _UiDemoAppState extends State<UiDemoApp> {
  var dark = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '指尖派 Pro · 组件展示',
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: _GalleryPage(
      dark: dark,
      onThemeChanged: () => setState(() => dark = !dark),
    ),
  );
}

class _GalleryPage extends StatefulWidget {
  const _GalleryPage({required this.dark, required this.onThemeChanged});
  final bool dark;
  final VoidCallback onThemeChanged;

  @override
  State<_GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<_GalleryPage> {
  bool selected = true;
  bool switchValue = true;
  bool checked = false;

  void _notice(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('组件展示'),
        actions: [
          IconButton(
            tooltip: widget.dark ? '切换浅色主题' : '切换深色主题',
            onPressed: widget.onThemeChanged,
            icon: Icon(
              widget.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final padding = constraints.maxWidth >= 900
                ? AppSpacing.pageDesktop
                : AppSpacing.pageCompact;
            return SingleChildScrollView(
              padding: EdgeInsets.all(padding),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        '指尖派 Pro',
                        style: AppTextStyle.label,
                        color: colors.primary,
                      ),
                      const SizedBox(height: AppSpacing.space2),
                      const AppText(
                        '校园工具组件展示',
                        style: AppTextStyle.headlineLarge,
                      ),
                      const SizedBox(height: AppSpacing.space2),
                      AppText(
                        '切换明暗主题，查看组件、状态与交互。示例内容仅用于展示。',
                        style: AppTextStyle.bodySmall,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: AppSpacing.section),
                      _Section(
                        title: '色彩与文字',
                        subtitle: '主题色、语义色与常用文字层级',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.space3,
                              runSpacing: AppSpacing.space3,
                              children: [
                                _Swatch('主色', colors.primary),
                                _Swatch('辅助色', colors.secondary),
                                _Swatch('成功', colors.registered),
                                _Swatch('提醒', colors.registrationStartingSoon),
                                _Swatch('错误', colors.error),
                                _Swatch('表面', colors.surfaceRaised),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.space5),
                            const AppText(
                              '探索校园里的精彩活动',
                              style: AppTextStyle.headlineLarge,
                            ),
                            const SizedBox(height: AppSpacing.space2),
                            const AppText(
                              '活动卡片与章节标题',
                              style: AppTextStyle.title,
                            ),
                            const SizedBox(height: AppSpacing.space2),
                            const AppText(
                              '在这里查看时间、地点和报名信息。',
                              style: AppTextStyle.body,
                            ),
                            const SizedBox(height: AppSpacing.space1),
                            const AppText(
                              '辅助说明 · 状态标签',
                              style: AppTextStyle.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      _Section(
                        title: '按钮',
                        subtitle: '操作类型与禁用、加载状态',
                        child: Wrap(
                          spacing: AppSpacing.space2,
                          runSpacing: AppSpacing.space2,
                          children: [
                            AppButton(
                              label: '主要操作',
                              onPressed: () => _notice('已点击主要操作'),
                            ),
                            AppButton(
                              label: '次要操作',
                              variant: AppButtonVariant.secondary,
                              onPressed: () => _notice('已点击次要操作'),
                            ),
                            AppButton(
                              label: '描边按钮',
                              variant: AppButtonVariant.outlined,
                              onPressed: () => _notice('已点击描边按钮'),
                            ),
                            AppButton(
                              label: '文字按钮',
                              variant: AppButtonVariant.text,
                              onPressed: () => _notice('已点击文字按钮'),
                            ),
                            AppButton(
                              label: '危险操作',
                              variant: AppButtonVariant.danger,
                              onPressed: () => _notice('危险操作示例'),
                            ),
                            const AppButton(label: '不可用'),
                            const AppButton(label: '加载中', isLoading: true),
                          ],
                        ),
                      ),
                      _Section(
                        title: '标签与徽标',
                        subtitle: '分类、状态与可选择标签',
                        child: Wrap(
                          spacing: AppSpacing.space2,
                          runSpacing: AppSpacing.space2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const AppChip(
                              label: '校园活动',
                              variant: AppChipVariant.category,
                              icon: Icons.local_activity_outlined,
                            ),
                            const AppChip(
                              label: '报名中',
                              variant: AppChipVariant.status,
                            ),
                            AppChip(
                              label: '可选择',
                              selected: selected,
                              onSelected: (value) =>
                                  setState(() => selected = value),
                            ),
                            AppChip(
                              label: '不可选择',
                              enabled: false,
                              onSelected: (_) {},
                            ),
                            const AppBadge(label: '进行中'),
                            const AppBadge(
                              label: '3',
                              variant: AppBadgeVariant.number,
                            ),
                            const AppBadge(
                              label: '即将开始',
                              variant: AppBadgeVariant.hint,
                              icon: Icons.schedule,
                            ),
                          ],
                        ),
                      ),
                      _Section(
                        title: '输入与选择',
                        subtitle: '表单、开关和复选框',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const TextField(
                              decoration: InputDecoration(
                                labelText: '搜索活动',
                                hintText: '输入活动名称',
                                prefixIcon: Icon(Icons.search),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.space3),
                            const TextField(
                              enabled: false,
                              decoration: InputDecoration(
                                labelText: '不可编辑',
                                hintText: '禁用状态',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.space3),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpacing.space2,
                              children: [
                                Switch(
                                  value: switchValue,
                                  onChanged: (value) =>
                                      setState(() => switchValue = value),
                                ),
                                const Text('活动提醒'),
                                Checkbox(
                                  value: checked,
                                  onChanged: (value) =>
                                      setState(() => checked = value ?? false),
                                ),
                                const Text('已阅读说明'),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _Section(
                        title: '卡片与列表',
                        subtitle: '使用真实公共组件组合内容',
                        child: Column(
                          children: [
                            AppCard(
                              variant: AppCardVariant.outlined,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const AppBadge(label: '校园活动'),
                                  const SizedBox(height: AppSpacing.space3),
                                  const AppText(
                                    '周末校园分享会',
                                    style: AppTextStyle.title,
                                  ),
                                  const SizedBox(height: AppSpacing.space2),
                                  AppText(
                                    '周六 14:00 · 学生活动中心',
                                    style: AppTextStyle.bodySmall,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.space3),
                            AppCard(
                              padding: EdgeInsets.zero,
                              child: Column(
                                children: [
                                  AppListItem(
                                    title: '活动提醒',
                                    subtitle: '管理你的消息提醒',
                                    icon: Icons.notifications_outlined,
                                    onTap: () => _notice('列表项已点击'),
                                  ),
                                  const Divider(height: 1),
                                  const AppListItem(
                                    title: '暂不可用',
                                    subtitle: '禁用状态示例',
                                    icon: Icons.lock_outline,
                                    enabled: false,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Section(
                        title: '反馈与弹层',
                        subtitle: '点击体验提示、对话框和底部面板',
                        child: Wrap(
                          spacing: AppSpacing.space2,
                          runSpacing: AppSpacing.space2,
                          children: [
                            AppButton(
                              label: '显示提示',
                              variant: AppButtonVariant.secondary,
                              onPressed: () => _notice('操作已完成'),
                            ),
                            AppButton(
                              label: '打开对话框',
                              variant: AppButtonVariant.outlined,
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('确认操作'),
                                  content: const Text('这是对话框的展示示例。'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('取消'),
                                    ),
                                    AppDialogAction(
                                      child: FilledButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('确认'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            AppButton(
                              label: '打开底部面板',
                              variant: AppButtonVariant.outlined,
                              onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                builder: (context) => SafeArea(
                                  child: Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.space6,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '选择操作',
                                          style: theme.textTheme.titleLarge,
                                        ),
                                        const SizedBox(
                                          height: AppSpacing.space3,
                                        ),
                                        AppListItem(
                                          title: '完成',
                                          icon: Icons.check_circle_outline,
                                          onTap: () => Navigator.pop(context),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Section(
                        title: '加载、空与错误',
                        subtitle: '展示内容等待、无数据和重试状态',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Wrap(
                              spacing: AppSpacing.space4,
                              runSpacing: AppSpacing.space3,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                AppLoading(variant: AppLoadingVariant.inline),
                                AppSkeleton(variant: AppSkeletonVariant.text),
                                AppSkeleton(
                                  variant: AppSkeletonVariant.rectangular,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.space3),
                            const AppSkeleton(variant: AppSkeletonVariant.card),
                            AppEmptyState(
                              icon: Icons.event_available_outlined,
                              title: '暂无活动',
                              description: '有新的校园活动时会显示在这里。',
                              actionLabel: '查看活动',
                              onAction: () => _notice('空状态操作示例'),
                            ),
                            AppErrorState(
                              message: '请检查网络连接后重试。',
                              onRetry: () => _notice('重试示例'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.space6),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title;
  final String subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.space6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: AppSpacing.space3),
        AppCard(
          child: SizedBox(width: double.infinity, child: child),
        ),
      ],
    ),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.label, this.color);
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 56,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.space1),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}
