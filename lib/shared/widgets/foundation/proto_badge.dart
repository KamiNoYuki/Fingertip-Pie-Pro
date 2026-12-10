// 活动徽章（08 `widgets/activity_badge.dart` 1:1：11px w650，padding 3/7，
// 圆角 12，图标 12；tone 颜色对取自 08 `BadgeToneColors` /
// `BadgeToneDarkColors`，按主题亮度取浅/深色值）。
//
// 图标用 ProtoIcon 的 SVG 图标键，不用 Emoji。

import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';
import '../proto_icon.dart';

/// 徽章 tone → 08 `BadgeTone`。
enum ProtoBadgeTone {
  soon,
  open,
  registered,
  pending,
  ongoing,
  review,
  finished,
  error,
  caution,
}

extension ProtoBadgeToneColors on ProtoBadgeTone {
  Color get text {
    return switch (this) {
      ProtoBadgeTone.soon => const Color(0xFFA45300),
      ProtoBadgeTone.open => const Color(0xFF075B8C),
      ProtoBadgeTone.registered => const Color(0xFF087139),
      ProtoBadgeTone.pending => const Color(0xFF324F6B),
      ProtoBadgeTone.ongoing => const Color(0xFF075D49),
      ProtoBadgeTone.review => const Color(0xFF533174),
      ProtoBadgeTone.finished => const Color(0xFF465058),
      ProtoBadgeTone.error => const Color(0xFFA12020),
      ProtoBadgeTone.caution => const Color(0xFF8B3030),
    };
  }

  Color get fill {
    return switch (this) {
      ProtoBadgeTone.soon => const Color(0xFFFFF0DF),
      ProtoBadgeTone.open => const Color(0xFFE4F2FA),
      ProtoBadgeTone.registered => const Color(0xFFE3F5E8),
      ProtoBadgeTone.pending => const Color(0xFFE8EEF5),
      ProtoBadgeTone.ongoing => const Color(0xFFE1F4EC),
      ProtoBadgeTone.review => const Color(0xFFF1E9FA),
      ProtoBadgeTone.finished => const Color(0xFFEFF0F2),
      ProtoBadgeTone.error => const Color(0xFFFDECED),
      ProtoBadgeTone.caution => const Color(0xFFF9ECEC),
    };
  }

  Color get darkText {
    return switch (this) {
      ProtoBadgeTone.soon => const Color(0xFFFFD096),
      ProtoBadgeTone.open => const Color(0xFFB2DFF6),
      ProtoBadgeTone.registered => const Color(0xFFB3E5BF),
      ProtoBadgeTone.pending => const Color(0xFFCFDAEA),
      ProtoBadgeTone.ongoing => const Color(0xFFB8E5D3),
      ProtoBadgeTone.review => const Color(0xFFE4C9FF),
      ProtoBadgeTone.finished => const Color(0xFFE0DDDA),
      ProtoBadgeTone.error => const Color(0xFFFFC2BC),
      ProtoBadgeTone.caution => const Color(0xFFFFC2BC),
    };
  }

  Color get darkFill {
    return switch (this) {
      ProtoBadgeTone.soon => const Color(0xFF503820),
      ProtoBadgeTone.open => const Color(0xFF233D4A),
      ProtoBadgeTone.registered => const Color(0xFF254334),
      ProtoBadgeTone.pending => const Color(0xFF34404C),
      ProtoBadgeTone.ongoing => const Color(0xFF25433B),
      ProtoBadgeTone.review => const Color(0xFF40354D),
      ProtoBadgeTone.finished => const Color(0xFF3B3B3B),
      ProtoBadgeTone.error => const Color(0xFF4B302F),
      ProtoBadgeTone.caution => const Color(0xFF4B302F),
    };
  }
}

/// 徽章图标 → 08 SVG 图标名。
enum ProtoBadgeIcon {
  clock,
  registering,
  ban,
  check,
  file,
  people,
  hourglass,
  calendar,
  calendarCheck,
  help,
  ellipsis,
  xcircle,
  alert,
}

String protoBadgeIconName(ProtoBadgeIcon icon) {
  return switch (icon) {
    ProtoBadgeIcon.clock => 'clock',
    ProtoBadgeIcon.registering => 'registering',
    ProtoBadgeIcon.ban => 'ban',
    ProtoBadgeIcon.check => 'check',
    ProtoBadgeIcon.file => 'file',
    ProtoBadgeIcon.people => 'people',
    ProtoBadgeIcon.hourglass => 'hourglass',
    ProtoBadgeIcon.calendar => 'calendar',
    ProtoBadgeIcon.calendarCheck => 'calendarCheck',
    ProtoBadgeIcon.help => 'help',
    ProtoBadgeIcon.ellipsis => 'ellipsis',
    ProtoBadgeIcon.xcircle => 'xcircle',
    ProtoBadgeIcon.alert => 'alert',
  };
}

/// 08 `ActivityBadge`：tone 决定文字/背景色对，图标 + 文字横排。
class ProtoActivityBadge extends StatelessWidget {
  const ProtoActivityBadge({
    super.key,
    required this.text,
    required this.tone,
    required this.icon,
    this.fontSize = 11,
  });

  final String text;
  final ProtoBadgeTone tone;
  final ProtoBadgeIcon icon;
  // 徽章字号（默认 11px，原型值；活动卡片按用户 2026-11-20 的
  // 「右侧信息区除分数外缩小 3 号」传 8）。
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark ? tone.darkFill : tone.fill;
    final color = isDark ? tone.darkText : tone.text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ProtoIcon(protoBadgeIconName(icon), size: 12, color: color),
          const SizedBox(width: 4),
          // 窄列 + 大字号时倒计时徽章（11 字）会超出内容列宽：
          // 文字用 Flexible 折行，不截断、不溢出。
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: color,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
