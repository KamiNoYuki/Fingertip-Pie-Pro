// 设置弹窗容器（08 `settings_page.dart` 的 `.s-overlay` + `.s-dialog`）。
//
// 设置页的弹窗（微信版本、退出登录确认）共用这一套容器：22px 边距、
// 17px 圆角、21px 内边距、modal 底色 + 细边框 + 大阴影；Esc 关闭
// （EscapePop）。各弹窗的内容（标题行、按钮组）也在这里共用。

import 'package:flutter/material.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/escape_pop.dart';
import '../../../../shared/widgets/proto_icon.dart';

/// 设置弹窗容器（原型 `.s-overlay` + `.s-dialog`；在设置视图内）。
Future<T?> showSettingsDialog<T>(BuildContext context, Widget child) {
  final tokens = context.protoTokens;
  return showDialog<T>(
    context: context,
    useRootNavigator: false,
    barrierColor: tokens.settingsOverlayBg,
    barrierDismissible: true,
    builder: (dialogContext) {
      final dialogTokens = dialogContext.protoTokens;
      return Dialog(
        insetPadding: const EdgeInsets.all(22),
        backgroundColor: Colors.transparent,
        elevation: 0,
        // 原型全局 keydown：modal 打开时 Esc 关闭。
        child: EscapePop(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 344),
            decoration: BoxDecoration(
              color: dialogTokens.settingsModalFill,
              border: Border.all(color: dialogTokens.settingsDialogBorder),
              borderRadius: BorderRadius.circular(17),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x24461F10),
                  blurRadius: 50,
                  offset: Offset(0, 15),
                ),
              ],
            ),
            padding: const EdgeInsets.all(21),
            child: SingleChildScrollView(child: child),
          ),
        ),
      );
    },
  );
}

/// 弹窗标题行（原型 `.s-dialog-header`：标题 + 右上关闭）。
Widget settingsDialogHeader(BuildContext context, String title) {
  final tokens = context.protoTokens;
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 24 / 16,
            letterSpacing: 0.01 * 16,
            color: tokens.settingsModalInk,
          ),
        ),
      ),
      // 原型 `.s-dialog-close{margin:-4px -6px 0 0}`。
      Transform.translate(
        offset: const Offset(6, -4),
        child: SizedBox(
          width: 30,
          height: 30,
          child: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const ProtoIcon('close', size: 18),
            color: tokens.settingsModalMuted,
            padding: EdgeInsets.zero,
            tooltip: '关闭',
          ),
        ),
      ),
    ],
  );
}

/// 弹窗底部按钮组（原型 `.s-dialog-actions`；`topMargin` 仅微信版本弹窗
/// 的 18px 规则，其余弹窗无此 margin）。
Widget settingsDialogActions(
  BuildContext context, {
  String? secondaryLabel,
  VoidCallback? onSecondary,
  required String primaryLabel,
  required Color primaryColor,
  double topMargin = 0,
  Key? primaryKey,
  required VoidCallback onPrimary,
}) {
  final tokens = context.protoTokens;
  return Container(
    margin: EdgeInsets.only(top: topMargin),
    padding: const EdgeInsets.only(top: 17),
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: tokens.settingsModalLine),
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
                  side: BorderSide(color: tokens.settingsModalLine),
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
                    color: tokens.settingsModalInk,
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
                style: TextStyle(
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
