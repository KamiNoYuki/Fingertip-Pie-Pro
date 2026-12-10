// 附加页（关于 / 隐私 / 开源许可）共用视觉件（08 `extra_page.dart`）。
//
// 08 的 `_extraSection` / `_rowsContainer` / `_extraRow` /
// `_showExtraDialog` / `_extraDialogActions` 1:1 移植，用 extra*
// token（`proto_tokens.dart`）取色。

import 'package:flutter/material.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/escape_pop.dart';
import '../../../../shared/widgets/proto_icon.dart';

/// 分组标题（08 `_extraSection`：3px 金色竖条 + 13px w650 标题，
/// 上 26 下 10）。
class ExtraSection extends StatelessWidget {
  const ExtraSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 13,
                decoration: BoxDecoration(
                  color: tokens.extraSectionMark,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 20 / 13,
                  color: tokens.extraInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// 行容器（08 `_rowsContainer`：顶部细线）。
class ExtraRowsContainer extends StatelessWidget {
  const ExtraRowsContainer({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: tokens.extraLine),
        ),
      ),
      child: Column(children: children),
    );
  }
}

/// 附加页行（08 `_extraRow`：36 图标盒 + 14 w600 标题 + 11 副文案 +
/// 可选右侧值 + 箭头；最小高 69，底部细线）。
class ExtraRow extends StatelessWidget {
  const ExtraRow({
    super.key,
    required this.icon,
    required this.title,
    required this.sub,
    this.value,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String sub;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 69),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: tokens.extraLine),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tokens.extraSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: ProtoIcon(icon, size: 18, color: tokens.extraAccent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: tokens.extraInk,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    sub,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 11,
                      height: 1.35,
                      color: tokens.extraMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: 12),
              Text(
                value!,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  color: tokens.extraMuted,
                ),
              ),
            ],
            const SizedBox(width: 12),
            ProtoIcon('arrow', size: 15, color: tokens.extraMuted),
          ],
        ),
      ),
    );
  }
}

/// 页头（08 许可/政策页头：36 图标盒 + 15 w650 标题 + 11 副标题）。
class ExtraPageHeader extends StatelessWidget {
  const ExtraPageHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final String icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: tokens.extraSoft,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: ProtoIcon(icon, size: 18, color: tokens.extraAccent),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: tokens.extraInk,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  color: tokens.extraMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 附加页弹窗容器（08 `_showExtraDialog`：遮罩 extraDialogOverlay，
/// 22 边距、17 圆角、21 内边距、卡片底、大阴影；Esc 关闭）。
/// 注意：必须 `useRootNavigator: false`——默认根 Navigator 会让
/// `Navigator.of(context).pop()` 把本页弹出、弹窗留在屏幕上
///（08 注释，批 2 设置弹窗同理）。
Future<T?> showExtraDialog<T>(BuildContext context, Widget child) {
  final tokens = context.protoTokens;
  return showDialog<T>(
    context: context,
    useRootNavigator: false,
    barrierColor: tokens.extraDialogOverlay,
    barrierDismissible: true,
    builder: (dialogContext) {
      final dialogTokens = dialogContext.protoTokens;
      return Dialog(
        insetPadding: const EdgeInsets.all(22),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: EscapePop(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 344),
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              color: dialogTokens.extraCard,
              borderRadius: BorderRadius.circular(17),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 45,
                  offset: Offset(0, 15),
                ),
              ],
            ),
            child: SingleChildScrollView(child: child),
          ),
        ),
      );
    },
  );
}

/// 附加页弹窗标题（08 `_showMessageDialog`：16 w650）。
Widget extraDialogTitle(BuildContext context, String title) {
  final tokens = context.protoTokens;
  return Text(
    title,
    style: TextStyle(
      fontFamily: ProtoTokens.fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: tokens.extraInk,
    ),
  );
}

/// 附加页弹窗正文（08：13px、行高 1.75、ink 色，上下边距 18/20）。
Widget extraDialogBody(BuildContext context, String body) {
  final tokens = context.protoTokens;
  return Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 20),
    child: Text(
      body,
      style: TextStyle(
        fontFamily: ProtoTokens.fontFamily,
        fontSize: 13,
        height: 1.75,
        color: tokens.extraInk,
      ),
    ),
  );
}

/// 附加页弹窗底部按钮组（08 `_extraDialogActions`：上细线、43 高按钮、
/// 主按钮默认金色 #C77A19）。
Widget extraDialogActions(
  BuildContext context, {
  String? secondaryLabel,
  VoidCallback? onSecondary,
  required String primaryLabel,
  Color primaryColor = const Color(0xFFC77A19),
  Key? primaryKey,
  required VoidCallback onPrimary,
}) {
  final tokens = context.protoTokens;
  return Container(
    padding: const EdgeInsets.only(top: 17),
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: tokens.extraLine),
      ),
    ),
    child: Row(
      children: [
        if (secondaryLabel != null) ...[
          Expanded(
            child: SizedBox(
              height: 43,
              child: TextButton(
                onPressed: onSecondary,
                style: TextButton.styleFrom(
                  side: BorderSide(color: tokens.extraLine),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                child: Text(
                  secondaryLabel,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.extraInk,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: SizedBox(
            height: 43,
            child: TextButton(
              key: primaryKey,
              onPressed: onPrimary,
              style: TextButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: Text(
                primaryLabel,
                style: const TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
