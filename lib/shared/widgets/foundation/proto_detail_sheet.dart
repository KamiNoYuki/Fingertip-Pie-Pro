// 详情底部 sheet（08 `detail_page.dart` 的 `showDetailSheet` /
// `sheetText` / `sheetTitleLine` / `sheetActions` / `sheetHeading` /
// `_sheetTextField` 1:1：根 Navigator，maxHeight 90%，顶圆角 16，
// padding 20/18/20/max(24, safe)，EscapePop 包裹，enableDrag false，
// 遮罩 detailModalOverlay）。
//
// 注意：08 的 `sheetActions` 里按钮传 flex:false（外层已包 Expanded，
// 再包一层会抛错——08 注释，Esc 链测试抓到过）。

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';
import '../escape_pop.dart';
import 'proto_detail_button.dart';

Future<T?> showProtoDetailSheet<T>(BuildContext context, Widget child) {
  final tokens = context.protoTokens;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: tokens.detailModalOverlay,
    builder: (sheetContext) {
      final sheetTokens = sheetContext.protoTokens;
      return EscapePop(
        child: Container(
          constraints: BoxConstraints(
            // 原型 `.dt-sheet{max-height:90%}`。
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.9,
          ),
          decoration: BoxDecoration(
            color: sheetTokens.detailSheetFill,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            math.max(24, MediaQuery.of(sheetContext).padding.bottom),
          ),
          child: SingleChildScrollView(child: child),
        ),
      );
    },
  );
}

/// sheet 内的标题行（原型 `.dt-sheet h2`：16px w650，下边距 10）。
Widget protoSheetHeading(BuildContext context, String title) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: TextStyle(
        fontFamily: ProtoTokens.fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: context.protoTokens.detailSheetHeading,
      ),
    ),
  );
}

/// sheet 内的一行正文（原型 `.dt-sheet p`：12px，行高 1.65）。
Widget protoSheetText(BuildContext context, String text) {
  return Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: ProtoTokens.fontFamily,
        fontSize: 12,
        height: 1.65,
        color: context.protoTokens.detailSheetText,
      ),
    ),
  );
}

/// sheet 内的标题行（原型 `.dt-sheet p` 里首行的 `<strong>` 活动标题 +
/// 第二行说明：首行 w600，第二行普通，12px 行高 1.65）。
Widget protoSheetTitleLine(
  BuildContext context,
  String title,
  String second, {
  Color? titleColor,
}) {
  final tokens = context.protoTokens;
  return Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: 12,
          fontFamily: ProtoTokens.fontFamily,
          height: 1.65,
          color: tokens.detailSheetText,
        ),
        children: [
          TextSpan(
            text: title,
            style: TextStyle(fontWeight: FontWeight.w600, color: titleColor),
          ),
          TextSpan(text: '\n$second'),
        ],
      ),
    ),
  );
}

/// sheet 底部按钮组（原型 `.dt-sheet-actions`：次 + 主，各 Expanded，
// 间距 10，上边距 15；按钮 flex:false，见文件头注释）。
Widget protoSheetActions({
  required BuildContext context,
  required String secondaryLabel,
  required VoidCallback onSecondary,
  required String primaryLabel,
  required VoidCallback onPrimary,
}) {
  return Padding(
    padding: const EdgeInsets.only(top: 15),
    child: Row(
      children: [
        Expanded(
          child: ProtoDetailButton.secondary(
            label: secondaryLabel,
            onPressed: onSecondary,
            flex: false,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ProtoDetailButton.primary(
            label: primaryLabel,
            onPressed: onPrimary,
            flex: false,
          ),
        ),
      ],
    ),
  );
}

/// sheet 输入框（原型 `.dt-sheet input/textarea`：最小高 72，圆角 8，
// 12px；hint 用 sheetText 色）。
class ProtoSheetTextField extends StatelessWidget {
  const ProtoSheetTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLength,
  });

  final TextEditingController controller;
  final String hint;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: TextField(
        controller: controller,
        maxLines: null,
        maxLength: maxLength,
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 12,
          color: tokens.detailSheetInputText,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 12,
            color: tokens.detailSheetText,
          ),
          filled: true,
          fillColor: tokens.detailSheetInputFill,
          contentPadding: const EdgeInsets.all(10),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: tokens.detailSheetInputBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: tokens.detailSheetInputBorder),
          ),
        ),
      ),
    );
  }
}
