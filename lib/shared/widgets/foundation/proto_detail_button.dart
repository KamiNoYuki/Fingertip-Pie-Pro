// 详情操作按钮（08 `detail_page.dart` 的 `DetailButton` 1:1：
// 高 44，圆角 9，13px w600；主按钮 detailPrimary 白字，
// 次按钮 stickyFill 底 + secondaryText 字 + secondaryBorder 边，
// 禁用 detailBtnDisabledFill/Text/Border；flex 为 true 时包 Expanded）。
//
// 正式项目的 SignupButton 在此基础上加 loading 圈（08 无等价物，
// 业务态保留）；预报名按钮的收窄（U6）由 SignupButton 的 flex
// 参数控制，不由本组件决定。

import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';

class ProtoDetailButton extends StatelessWidget {
  const ProtoDetailButton._({
    super.key,
    required this.label,
    required this.onPressed,
    required this.isPrimary,
    this.flex = true,
    this.isLoading = false,
    this.focusNode,
  });

  factory ProtoDetailButton.primary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    bool flex = true,
    bool isLoading = false,
    FocusNode? focusNode,
  }) => ProtoDetailButton._(
    key: key,
    label: label,
    onPressed: onPressed,
    isPrimary: true,
    flex: flex,
    isLoading: isLoading,
    focusNode: focusNode,
  );

  factory ProtoDetailButton.secondary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    bool flex = true,
    bool isLoading = false,
    FocusNode? focusNode,
  }) => ProtoDetailButton._(
    key: key,
    label: label,
    onPressed: onPressed,
    isPrimary: false,
    flex: flex,
    isLoading: isLoading,
    focusNode: focusNode,
  );

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool flex;

  /// 提交中：按钮禁用，文案换成 20px 转圈（与 AppButton 的 isLoading
  /// 行为一致：转圈用启用态前景色，底色走禁用色）。
  final bool isLoading;

  /// 焦点节点（正式项目在报名动作切换时把焦点从预报名按钮
  /// 移回主按钮；08 的 DetailButton 没有，属无障碍行为保留）。
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 提交中时禁用（与 AppButton 一致：onPressed != null && !isLoading）。
    final effectiveOnPressed = isLoading ? null : onPressed;
    final enabled = effectiveOnPressed != null;
    final foreground = isPrimary ? Colors.white : tokens.detailSecondaryText;
    final button = SizedBox(
      height: 44,
      child: TextButton(
        focusNode: focusNode,
        onPressed: effectiveOnPressed,
        style: TextButton.styleFrom(
          backgroundColor: enabled
              ? (isPrimary ? tokens.detailPrimary : tokens.detailStickyFill)
              : tokens.detailBtnDisabledFill,
          foregroundColor: enabled
              ? foreground
              : tokens.detailBtnDisabledText,
          side: enabled && !isPrimary
              ? BorderSide(color: tokens.detailSecondaryBorder)
              : enabled
              ? null
              : BorderSide(color: tokens.detailBtnDisabledBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
    return flex ? Expanded(child: button) : button;
  }
}

/// 签到面板小按钮（08 `detail_page.dart` 的 `_SmallButton`：
// 高 38，圆角 8，12px w600，smallBtnFill 底白字；浅色无边框，
// 深色带 smallBtnBorder 边。08 无禁用态；正式项目里被禁用的
// 签到入口用禁用色（detailSmallBtnDisabled*）渲染同一尺寸按钮，
// 不可点——业务态保留，视觉按详情禁用按钮对齐）。
class ProtoSmallButton extends StatelessWidget {
  const ProtoSmallButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final enabled = onPressed != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 38,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: enabled
              ? tokens.detailSmallBtnFill
              : tokens.detailSmallBtnDisabledFill,
          foregroundColor: enabled
              ? Colors.white
              : tokens.detailSmallBtnDisabledText,
          side: enabled && isDark
              ? BorderSide(color: tokens.detailSmallBtnBorder)
              : !enabled && isDark
              ? BorderSide(color: tokens.detailSmallBtnDisabledBorder)
              : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 13),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
