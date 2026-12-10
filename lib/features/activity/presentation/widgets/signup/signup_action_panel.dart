// 桌面端右侧操作面板（08 签到面板的视觉语言：panelFill 底 +
// panelBorder 边，圆角 10，padding 13；标题 14px w600「报名操作」；
// 状态提示不放本面板（用户 2026-11-20 22:49：
// 提示改为悬浮在内容区底部、卡片之外透明），见详情页 `_buildContent`
// 的 floatingNotice。
import 'package:flutter/material.dart';

import '../../../../../app/theme/proto_tokens.dart';
import '../../../domain/activity_business_state.dart';
import '../signup_button.dart';

class SignupActionPanel extends StatelessWidget {
  const SignupActionPanel({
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: tokens.detailPanelFill,
            border: Border.all(color: tokens.detailPanelBorder),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '报名操作',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: tokens.detailTitle,
                ),
              ),
              const SizedBox(height: 10),
              action ??
                  SignupButton(
                    state: state,
                    loading: loading,
                    onPressed: onPressed,
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
