// 底部导航与桌面导航（阶段三批 2 按 08 `bottom_nav.dart` 重建）。
//
// 移动端：高 81，padding 8/34（安全区感知）；项宽 57，图标 22
// （37×24 圆角 14 容器），文字 11；激活态文字金 + 图标底浅金。
// 桌面端：保持原有 NavigationRail 结构（3 个目的地 + 顶部 Logo、
// 宽屏展开）与 _goToBranch，只换原型视觉语言（金色激活、原型图标）。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/route_names.dart';
import '../../app/theme/proto_tokens.dart';
import '../../core/responsive/breakpoints.dart';
import 'foundation/brand_mark.dart';
import 'proto_icon.dart';

class ActivityScrollToTopSignal extends Notifier<int> {
  @override
  int build() => 0;

  void trigger() => state++;
}

/// 点击已激活的「活动」导航栏按钮时递增，通知活动广场列表回到顶部。
final activityScrollToTopSignalProvider =
    NotifierProvider<ActivityScrollToTopSignal, int>(
      ActivityScrollToTopSignal.new,
    );

/// Marks branches whose mobile navigation is provided by the surrounding shell.
class AppNavigationScope extends InheritedWidget {
  const AppNavigationScope({super.key, required super.child});

  static bool isProvidedByShell(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppNavigationScope>() != null;

  @override
  bool updateShouldNotify(AppNavigationScope oldWidget) => false;
}

class AppNavigation extends StatelessWidget {
  const AppNavigation({super.key, required this.selectedIndex});
  final int selectedIndex;

  static const _labels = ['活动', '日程', '我的'];

  /// 原型底部导航图标（index.html `<use href="#icon-…">`，stroke 1.5）。
  static const _icons = ['layers', 'calendar', 'person'];

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 原型 `.bottom{padding:8px 34px max(12px, env(safe-area-inset-bottom))}`：
    // 安全区大于 12 时导航随之增高，内容位置不变；无安全区时与原来一致。
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = safeBottom > 12 ? safeBottom : 12.0;
    return Container(
      constraints: BoxConstraints(minHeight: 81 + (bottomPadding - 12)),
      padding: EdgeInsets.fromLTRB(34, 8, 34, bottomPadding),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < 3; i++)
            _NavItem(
              label: _labels[i],
              icon: _icons[i],
              active: selectedIndex == i,
              onTap: () => _goToBranch(context, i, selectedIndex: selectedIndex),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });
  final String label;
  final String icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final color = active
        ? tokens.navigation.selectedLabel
        : tokens.navigation.label;
    return Semantics(
      button: true,
      selected: active,
      child: SizedBox(
        width: 57,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 37,
                  height: 24,
                  decoration: BoxDecoration(
                    color: active ? tokens.navigation.selectedFill : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: ProtoIcon(
                    icon,
                    size: 22,
                    color: color,
                    strokeWidth: 1.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 11,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DesktopNavigation extends StatelessWidget {
  const DesktopNavigation({super.key, required this.selectedIndex});

  final int selectedIndex;

  static const _labels = ['活动', '日程', '我的'];
  static const _icons = ['layers', 'calendar', 'person'];

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final extended = AppBreakpoints.isExpanded(context);
    return Material(
      color: tokens.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: NavigationRail(
          selectedIndex: selectedIndex,
          extended: extended,
          minExtendedWidth: 208,
          labelType: extended
              ? NavigationRailLabelType.none
              : NavigationRailLabelType.selected,
          onDestinationSelected: (index) =>
              _goToBranch(context, index, selectedIndex: selectedIndex),
          backgroundColor: tokens.surface,
          indicatorColor: tokens.navigation.selectedFill,
          selectedIconTheme: IconThemeData(
            color: tokens.navigation.selectedLabel,
          ),
          unselectedIconTheme: IconThemeData(color: tokens.navigation.label),
          selectedLabelTextStyle: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 11,
            color: tokens.navigation.selectedLabel,
          ),
          unselectedLabelTextStyle: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 11,
            color: tokens.navigation.label,
          ),
          leading: const Padding(
            padding: EdgeInsets.only(bottom: 24),
            child: Tooltip(message: '指尖派Pro', child: BrandMark(size: 28)),
          ),
          destinations: [
            for (var i = 0; i < 3; i++)
              NavigationRailDestination(
                // 不传 color：走 NavigationRail 的 selected/unselected
                // IconTheme，与激活态同步变色。
                icon: ProtoIcon(_icons[i], size: 22, strokeWidth: 1.5),
                label: Text(_labels[i]),
              ),
          ],
        ),
      ),
    );
  }
}

void _goToBranch(
  BuildContext context,
  int index, {
  required int selectedIndex,
}) {
  if (index == 0 && selectedIndex == 0) {
    try {
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(activityScrollToTopSignalProvider.notifier).trigger();
    } on StateError {
      // 孤立组件测试未包裹 ProviderScope 时忽略。
    }
    return;
  }
  ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
  context.go(switch (index) {
    0 => RouteNames.activity,
    1 => RouteNames.schedule,
    _ => RouteNames.profile,
  });
}
