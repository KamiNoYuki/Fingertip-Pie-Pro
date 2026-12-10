// 个人中心业务页共享组件（08 `profile-features` 的 `Pf*` 1:1：
// `pf_section_head.dart` / `profile_activity_card.dart`（PfTag）/
// `pf_footer_note.dart` / `pf_empty_state.dart` / `pf_round_icon.dart` /
// `pf_more_button.dart` / `pf_sheet.dart`（PfSmallPrimaryButton、
// PfInfoBox、PfSheetSub、PfSheetCaption）/ `history_page.dart`
// （_BatchButton）/ `cover_image.dart`（封面比例 232/322）。
//
// 颜色全部取 `ProtoTokens` 的 `pf*` / `queue*` 组；
// 业务数据一律由调用方传入真实值，不造演示数据。

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';
import '../../../core/image/app_network_image.dart';
import '../proto_icon.dart';
import 'side_indicator.dart';

/// 标签 tone（08 `PfTagTone`：plain / warm / live / positive / muted）。
enum ProtoPfTagTone { plain, warm, live, positive, muted }

extension _ProtoPfTagToneColors on ProtoPfTagTone {
  Color fill(ProtoTokens tokens) => switch (this) {
    ProtoPfTagTone.plain => tokens.pfTagFill,
    ProtoPfTagTone.warm => tokens.pfTagWarmFill,
    ProtoPfTagTone.live => tokens.pfTagLiveFill,
    ProtoPfTagTone.positive => tokens.pfTagPositiveFill,
    ProtoPfTagTone.muted => tokens.pfTagMutedFill,
  };

  Color textColor(ProtoTokens tokens) => switch (this) {
    ProtoPfTagTone.plain => tokens.pfTagText,
    ProtoPfTagTone.warm => tokens.pfTagWarmText,
    ProtoPfTagTone.live => tokens.pfTagLiveText,
    ProtoPfTagTone.positive => tokens.pfTagPositiveText,
    ProtoPfTagTone.muted => tokens.pfTagMutedText,
  };
}

/// 标签 pill（08 `PfTag`：minHeight 20、横 7 纵 2、圆角 6、10px w550）。
class ProtoPfTag extends StatelessWidget {
  const ProtoPfTag({
    super.key,
    required this.label,
    this.tone = ProtoPfTagTone.plain,
  });

  final String label;
  final ProtoPfTagTone tone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      constraints: const BoxConstraints(minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: tone.fill(tokens),
        borderRadius: BorderRadius.circular(6),
      ),
      // 注意：不要加 alignment——带 alignment 的 Container 会在 Wrap 里
      // 撑满整行宽，标签会变成通栏色条（08 注释）；无 alignment 时
      // Container 按内容定宽。
      child: Text(
        label,
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: tone.textColor(tokens),
        ),
      ),
    );
  }
}

/// 分组头（08 `PfSectionHead`：13px w650 标题 + 10px muted “N 项”，
// 首组 margin-top 0，组间 22，上 10 下边距）。
class ProtoPfSectionHead extends StatelessWidget {
  const ProtoPfSectionHead({
    super.key,
    required this.title,
    required this.count,
    this.first = false,
  });

  final String title;
  final int count;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : 22, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.pfText,
            ),
          ),
          Text(
            '$count 项',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 10,
              color: tokens.pfMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// 底部提示行（08 `PfFooterNote`：居中、10px muted，图标默认 info，
// 扫码页用 shield；上下边距 13）。
class ProtoPfFooterNote extends StatelessWidget {
  const ProtoPfFooterNote(this.text, {super.key, this.icon = 'info'});

  final String text;
  final String icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ProtoIcon(icon, size: 14, color: tokens.pfMuted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 10,
                height: 1.5,
                color: tokens.pfMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 圆形 soft 底图标（08 `PfRoundIcon`：36px 或 44px，soft 底，
// accent 色图标；44px 时圆角 13，其余 10）。
class ProtoPfRoundIcon extends StatelessWidget {
  const ProtoPfRoundIcon(this.icon, {super.key, this.size = 36, this.iconSize = 18});

  final String icon;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.pfSoft,
        borderRadius: BorderRadius.circular(size == 44 ? 13 : 10),
      ),
      alignment: Alignment.center,
      child: ProtoIcon(icon, size: iconSize, color: tokens.pfAccent),
    );
  }
}

/// 小金按钮（08 `PfSmallPrimaryButton`：高 39、圆角 8、12px；
// 禁用时走 primaryDisabledFill/Text）。
class ProtoPfSmallPrimaryButton extends StatelessWidget {
  const ProtoPfSmallPrimaryButton({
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
    return SizedBox(
      height: 39,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: enabled
              ? tokens.pfPrimary
              : tokens.pfPrimaryDisabledFill,
          foregroundColor: enabled ? Colors.white : tokens.pfPrimaryDisabledText,
          disabledBackgroundColor: tokens.pfPrimaryDisabledFill,
          disabledForegroundColor: tokens.pfPrimaryDisabledText,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 15),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// 空态（08 `PfEmptyState`：居中；图标 58×58、圆角 19、soft 底、
// emptyIcon 色、26px；粗标题 14px；说明 11px muted 行高 1.6；
// 操作按钮为小金按钮；padding 56/12/40）。
class ProtoPfEmptyState extends StatelessWidget {
  const ProtoPfEmptyState({
    super.key,
    required this.icon,
    required this.heading,
    this.description,
    this.actionLabel,
    this.onAction,
  });

  final String icon;
  final String heading;
  final String? description;

  /// 操作按钮文案；为空时不显示按钮。
  final String? actionLabel;

  /// 为 null 时按钮呈禁用态（入口明确不可用，如非 Android 的定位签到）。
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 56, 12, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: tokens.pfSoft,
              borderRadius: BorderRadius.circular(19),
            ),
            alignment: Alignment.center,
            child: ProtoIcon(icon, size: 26, color: tokens.pfEmptyIcon),
          ),
          const SizedBox(height: 14),
          Text(
            heading,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: tokens.pfText,
            ),
          ),
          if (description != null && description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                height: 1.6,
                color: tokens.pfMuted,
              ),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            ProtoPfSmallPrimaryButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}

/// “加载更多”通栏按钮（08 `PfMoreButton`：最小高 42、accent、11px）。
class ProtoPfMoreButton extends StatelessWidget {
  const ProtoPfMoreButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return SizedBox(
      width: double.infinity,
      height: 42,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: tokens.pfAccent,
          textStyle: const TextStyle(
            fontSize: 11,
            fontFamily: ProtoTokens.fontFamily,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

/// 弹窗副标题（08 `PfSheetSub`：12px muted，margin 7/0/14）。
class ProtoPfSheetSub extends StatelessWidget {
  const ProtoPfSheetSub(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.only(top: 7, bottom: 14),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 12,
          height: 1.55,
          color: tokens.pfMuted,
        ),
      ),
    );
  }
}

/// 弹窗信息条（08 `PfInfoBox`：soft 底、11px、行高 1.6；error 变体为
// 红底红字；上下边距 10，内边距 11，圆角 9）。
class ProtoPfInfoBox extends StatelessWidget {
  const ProtoPfInfoBox({
    super.key,
    required this.icon,
    required this.text,
    this.error = false,
  });

  final String icon;
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: error ? tokens.pfErrorBg : tokens.pfSoft,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProtoIcon(
            icon,
            size: 16,
            color: error ? tokens.pfErrorText : tokens.pfInfoText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                height: 1.6,
                color: error ? tokens.pfErrorText : tokens.pfInfoText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 弹窗底部说明（08 `PfSheetCaption`：10px muted 行高 1.6，无边距）。
class ProtoPfSheetCaption extends StatelessWidget {
  const ProtoPfSheetCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Text(
      text,
      style: TextStyle(
        fontFamily: ProtoTokens.fontFamily,
        fontSize: 10,
        height: 1.6,
        color: tokens.pfMuted,
      ),
    );
  }
}

/// 批次按钮（08 `.pf-history-actions button`：高 43、historyBtnBg 底、
// 左文案 11 muted、右数值 13 accent（“/ 总数”部分 10 muted）、右箭头 13）。
class ProtoPfBatchButton extends StatelessWidget {
  const ProtoPfBatchButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;

  /// 签到取 “x / y”，签退取 “x”。
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return SizedBox(
      height: 43,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: tokens.pfHistoryBtnBg,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                color: tokens.pfMuted,
              ),
            ),
            const SizedBox(width: 8),
            // 大字号 + 窄屏时数值会把 Row 撑爆：数值占剩余空间、
            // 靠右对齐、超长省略（正常尺寸下与原来一致）。
            Expanded(
              child: RichText(
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.pfAccent,
                  ),
                  children: [
                    TextSpan(text: value.split(' / ').first),
                    if (value.contains(' / '))
                      TextSpan(
                        text: ' / ${value.split(' / ').last}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: tokens.pfMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            ProtoIcon('arrow', size: 13, color: tokens.pfArrow),
          ],
        ),
      ),
    );
  }
}

/// 根据接口枚举值 `plate` 映射活动板块名称。
String? activityPlateName(int? plate) => switch (plate) {
  1 => sidePlateNames[0],
  2 => sidePlateNames[1],
  3 => sidePlateNames[2],
  5 => '体育体测',
  _ => null,
};

/// 封面左上角斜角板块缎带（与活动广场封面左上角样式一致：
/// 默认 1.0 倍为 93×17、top 10、left -25、旋转 -43°、板块全名 9px；
/// 可通过 [scale] 相对封面左上角等比缩放）。
class ProtoPlateRibbon extends StatelessWidget {
  const ProtoPlateRibbon({
    super.key,
    required this.label,
    this.scale = 1.0,
  });

  final String label;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final fontSize = 9 * scale;
    final borderWidth = 1.0 * scale;
    return Positioned(
      left: -25 * scale,
      top: 10 * scale,
      child: Transform.rotate(
        angle: -43 * math.pi / 180,
        child: Container(
          width: 93 * scale,
          height: 17 * scale,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tokens.plazaRibbonFill,
            border: Border(
              top: BorderSide(
                color: tokens.plazaRibbonBorder,
                width: borderWidth,
              ),
              bottom: BorderSide(
                color: tokens.plazaRibbonBorder,
                width: borderWidth,
              ),
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: tokens.plazaRibbonText,
                letterSpacing: 0.02 * fontSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 活动封面（08 `CoverImage` 比例 232/322，圆角 8；用真实 coverUrl，
// 无图/加载失败时走原型底色 + 票根图标占位，不用 08 的演示精灵图）。
class ProtoPfCover extends StatelessWidget {
  const ProtoPfCover({
    super.key,
    required this.coverUrl,
    required this.width,
    this.height,
    this.radius = 8,
    this.plateName,
    this.plateRibbonScale = 1.0,
    required this.placeholderFill,
    required this.placeholderIconColor,
  });

  final String? coverUrl;
  final double width;
  final double? height;
  final double radius;
  final String? plateName;
  final double plateRibbonScale;

  /// 无图占位底色（队列取 queueCoverBg，待签退取 pfSoft）。
  final Color placeholderFill;

  /// 无图占位图标色。
  final Color placeholderIconColor;

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width * pixelRatio).round();
    final image = AppNetworkImage(
      imageUrl: coverUrl,
      fit: BoxFit.cover,
      memCacheWidth: cacheWidth,
      maxWidthDiskCache: cacheWidth,
      fallbackIcon: Icons.local_activity_outlined,
      placeholderBuilder: (_) => ColoredBox(
        color: placeholderFill,
        child: Center(
          child: Icon(
            Icons.local_activity_outlined,
            color: placeholderIconColor,
          ),
        ),
      ),
    );
    final ribbonLabel = plateName?.trim();
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ribbonLabel == null || ribbonLabel.isEmpty
            ? image
            : Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.hardEdge,
                children: [
                  image,
                  ProtoPlateRibbon(
                    label: ribbonLabel,
                    scale: plateRibbonScale,
                  ),
                ],
              ),
      ),
    );
  }
}
