// 移动端底部操作栏（08 `_buildStickyFooter` 的底部栏部分：
// padding 20/9/20/max(17, safe)，stickyFill 底 + 顶边 + 上方阴影；
// 状态提示不放本栏（用户 2026-11-20 22:49：
// 提示改为悬浮在内容区底部、卡片之外透明），见详情页 `_buildContent`
// 的 floatingNotice。
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../app/theme/proto_tokens.dart';
import '../../../domain/activity_business_state.dart';
import '../signup_button.dart';

class SignupActionBar extends StatelessWidget {
  const SignupActionBar({
    super.key,
    required this.state,
    this.onPressed,
    this.loading = false,
    this.action,
  });

  final ActivityBusinessState state;
  final VoidCallback? onPressed;
  final bool loading;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final bar = Container(
      padding: EdgeInsets.fromLTRB(
        20,
        9,
        20,
        math.max(17, MediaQuery.of(context).padding.bottom),
      ),
      decoration: BoxDecoration(
        color: tokens.detailStickyFill,
        border: Border(
          top: BorderSide(color: tokens.detailStickyBorder),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x093D2F1C),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          action ??
              SignupButton(
                state: state,
                loading: loading,
                onPressed: onPressed,
              ),
        ],
      ),
    );
    return bar;
  }
}
