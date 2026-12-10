// Esc 关闭弹窗/页面（移植自 08-原型重构预览 `lib/widgets/escape_pop.dart`，1:1）。
//
// 原型 Esc 按打开顺序的逆序关闭：详情 sheet → 详情页 → 队列页；
// 日程弹窗 Esc 关闭（菜单开时先关菜单，由各弹窗自己的 Focus 处理）。
// 各层各包一个 EscapePop，焦点所在的顶层先响应。
//
// 焦点管理：光靠 `autofocus` 不够——实测详情 sheet 打开后焦点仍留在
// 详情页的 EscapePop 上，Esc 会误关详情、把 sheet 孤零零留在队列页上；
// sheet 关后焦点也不会自动回到详情/队列。所以 EscapePop 是有状态的：
// 挂载后与焦点变化、依赖变化时都检查一次——若自己是当前顶层路由且焦点
// 不在自己子树里，就主动要焦点；嵌套 Navigator 里的页面（详情/队列）
// 还要等根 Navigator 上没有 sheet/对话框才抢，避免从 sheet 手里抢走焦点。

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EscapePop extends StatefulWidget {
  const EscapePop({super.key, required this.child});
  final Widget child;

  @override
  State<EscapePop> createState() => _EscapePopState();
}

class _EscapePopState extends State<EscapePop> {
  // 调试用：区分是哪个 EscapePop 持有焦点（sheet/详情/队列/对话框）。
  late final FocusNode _node = FocusNode(
    debugLabel: 'EscapePop-${widget.child.runtimeType}',
  );

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_scheduleRefocus);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refocus());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleRefocus();
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_scheduleRefocus);
    _node.dispose();
    super.dispose();
  }

  void _scheduleRefocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _refocus());
  }

  void _refocus() {
    if (!mounted || _node.hasFocus) return;
    // 不在路由里（极少数直接嵌页面的用法）时只靠 autofocus。
    final route = ModalRoute.of(context);
    if (route?.isCurrent != true) return;
    final nested = Navigator.maybeOf(context);
    final root = Navigator.maybeOf(context, rootNavigator: true);
    // 嵌套 Navigator 里的页面：根 Navigator 上有 sheet/对话框时不抢。
    if (nested != null &&
        root != null &&
        !identical(nested, root) &&
        root.canPop()) {
      return;
    }
    final primary = FocusManager.instance.primaryFocus;
    // 焦点已在本层子树里（输入框、按钮），不抢。
    if (primary != null &&
        (primary == _node || primary.ancestors.contains(_node))) {
      return;
    }
    _node.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _node,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: widget.child,
    );
  }
}
