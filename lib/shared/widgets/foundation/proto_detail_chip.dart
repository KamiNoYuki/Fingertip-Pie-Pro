// 08 详情小 chip（`.dt-chip`：10px，minHeight 21，padding 7/3，圆角 6，
// 无图标）。活动详情和签到面板共用。
import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';

enum ProtoDetailChipTone { primary, gold, blue, green }

class ProtoDetailChip extends StatelessWidget {
  const ProtoDetailChip({super.key, required this.label, this.tone});

  final String label;
  final ProtoDetailChipTone? tone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final colors = Theme.of(context).colorScheme;
    final (fill, color) = switch (tone) {
      ProtoDetailChipTone.primary => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      ProtoDetailChipTone.gold => (
        tokens.detailChipGoldFill,
        tokens.detailChipGoldText,
      ),
      ProtoDetailChipTone.blue => (
        tokens.detailChipBlueFill,
        tokens.detailChipBlueText,
      ),
      ProtoDetailChipTone.green => (
        tokens.detailChipGreenFill,
        tokens.detailChipGreenText,
      ),
      null => (tokens.detailChipFill, tokens.detailChipText),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 21),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 10,
          height: 1.5,
          color: color,
        ),
      ),
    );
  }
}
