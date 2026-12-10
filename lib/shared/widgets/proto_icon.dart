// 原型图标（阶段三批 2 自 08 `lib/widgets/proto_icons.dart` 1:1 移植；
// 按 09 完整原型的 SVG path 数据原样复现）。
//
// 数据来源：
// - `index.html` 内 20 个 `<symbol id="icon-…">`（stroke 1.6）；
// - 日程详情弹窗的 6 个内联图标（`icons={clock,pin,calendar,person,classroom,note}`）；
// - `extra-pages.js` 的 `paths`（back/arrow/close/shield/pin/file/info/phone/eye/id/lock）；
// - `settings.js` 的 `paths`（back/chevron/close/sun/phone/shield/info/id/school/logout/moon/system）；
// - 我的页内联 SVG（齿轮、扫码、附近、待签退、签到记录、资料弹窗 10 行图标）；
// - 状态栏信号/WiFi/电池（index.html 内联 SVG）；
// - 日程编辑器触发器 chevron、选项 check、详情页手风琴箭头。
//
// 绘制方式：小型 SVG path 解析器（M/L/H/V/C/S/Q/T/A/Z、circle、rect），
// 全部用 CustomPaint 原生绘制，不新增第三方包，不用 Material Icons 替代。
// 填充/描边、粗细、颜色均按原型：描边默认 1.6（viewBox 单位），
// 圆角端点/圆角连接；`pr-accent` 类元素用强调色描边。

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 原型图标。
///
/// [size] 为正方形边长；状态栏图标可用 [width]/[height] 指定非正方形尺寸。
/// [color] 缺省时取 [IconTheme] 的颜色（与原型 `currentColor` 一致）。
/// [accentColor] 为 `pr-accent` 类元素的描边色（原型 `#e5910a`）。
/// [strokeWidth] 覆盖图标默认描边粗细（viewBox 单位，如底部导航传 1.5）。
class ProtoIcon extends StatelessWidget {
  const ProtoIcon(
    this.name, {
    super.key,
    this.size = 18,
    this.width,
    this.height,
    this.color,
    this.accentColor,
    this.strokeWidth,
  });

  final String name;
  final double size;
  final double? width;
  final double? height;
  final Color? color;
  final Color? accentColor;
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final def = _protoIconDefs[name];
    assert(def != null, '未知原型图标：$name');
    if (def == null) return SizedBox(width: size, height: size);
    final color = this.color ?? IconTheme.of(context).color ?? Colors.black;
    final w = width ?? size;
    final h = height ?? size;
    return SizedBox(
      width: w,
      height: h,
      child: CustomPaint(
        painter: _ProtoIconPainter(
          def,
          color: color,
          accentColor: accentColor ?? const Color(0xFFE5910A),
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 图标数据（原型 SVG inner XML 原样抄录）
// ---------------------------------------------------------------------------

class _IconDef {
  const _IconDef(
    this.svg, {
    this.viewBoxWidth = 24,
    this.viewBoxHeight = 24,
    this.strokeWidth = 1.6,
  });

  final String svg;
  final double viewBoxWidth;
  final double viewBoxHeight;
  final double strokeWidth;
}

const Map<String, _IconDef> _protoIconDefs = {
  // -- profile-scores.js --
  'scoreMedal': _IconDef(
    '<circle cx="12" cy="14.5" r="5.5"/>'
    '<path d="M8.2 10.5 5.5 4h4l2.5 5m3.8 1.5L18.5 4h-4L12 9m0 3.5v4"/>',
  ),
  'scoreWork': _IconDef(
    '<rect x="3.5" y="7" width="17" height="13" rx="2"/>'
    '<path d="M8.5 7V5a1 1 0 0 1 1-1h5a1 1 0 0 1 1 1v2m-12 5c3 2 '
    '5.5 2.5 8.5 2.5s5.5-.5 8.5-2.5M12 13v3"/>',
  ),
  'scoreBook': _IconDef(
    '<path d="M12 6c-3-2.2-6-2.4-9-1v13c3-1.4 6-1.2 9 1 '
    '3-2.2 6-2.4 9-1V5c-3-1.4-6-1.2-9 1Zm0 0v13"/>',
  ),
  'scorePulse': _IconDef(
    '<path d="M20.5 5.8a4.6 4.6 0 0 0-6.6 0L12 7.6l-1.9-1.8a4.6 4.6 '
    '0 0 0-6.6 6.5L12 21l8.5-8.7a4.6 4.6 0 0 0 0-6.5Z"/>'
    '<path d="M5 13h4l1.6-3.2 2.1 5 1.5-1.8H19"/>',
  ),
  // -- index.html <symbol>（stroke 1.6）--
  'search': _IconDef(
    '<circle cx="10.5" cy="10.5" r="7.2"/><path d="m16 16 5 5"/>',
  ),
  'calendar': _IconDef(
    '<rect x="3" y="5" width="18" height="16" rx="2"/>'
    '<path d="M7 3v4M17 3v4M3 10h18"/>',
  ),
  'clock': _IconDef('<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>'),
  'pin': _IconDef(
    '<path d="M20 10c0 5-8 11-8 11S4 15 4 10a8 8 0 1 1 16 0Z"/>'
    '<circle cx="12" cy="10" r="2.5"/>',
  ),
  'people': _IconDef(
    '<circle cx="9" cy="8" r="3"/>'
    '<path d="M2.5 20v-2a6.5 6.5 0 0 1 13 0v2zM16 5.5a3 3 0 0 1 0 5.8'
    'M18 13a5.5 5.5 0 0 1 3.5 5v2H18"/>',
  ),
  'check': _IconDef('<circle cx="12" cy="12" r="9"/><path d="m8 12 3 3 5-6"/>'),
  'edit': _IconDef('<path d="M12 5H5v14h14v-7M10 14l1-4 6-6 3 3-6 6-4 1z"/>'),
  'registering': _IconDef('<path d="M20 12a8 8 0 1 1-5.5-7.6"/>'),
  'calendarCheck': _IconDef(
    '<rect x="3" y="5" width="18" height="16" rx="2"/>'
    '<path d="M7 3v4M17 3v4M3 10h18m-8 4 2 2 3-3"/>',
  ),
  'ban': _IconDef('<circle cx="12" cy="12" r="9"/><path d="M6 6l12 12"/>'),
  'hourglass': _IconDef(
    '<path d="M6 3h12M6 21h12M7 3c0 5 2 6 5 9-3 3-5 4-5 9'
    'm10-18c0 5-2 6-5 9 3 3 5 4 5 9"/>',
  ),
  'help': _IconDef(
    '<circle cx="12" cy="12" r="9"/>'
    '<path d="M9.5 9a2.5 2.5 0 0 1 5 0c0 1.5-2.5 2.2-2.5 4m0 4h.01"/>',
  ),
  'ellipsis': _IconDef(
    '<circle cx="12" cy="12" r="9"/>'
    '<path d="M8 12h.01M12 12h.01M16 12h.01" stroke-width="2.4"/>',
  ),
  'xcircle': _IconDef(
    '<circle cx="12" cy="12" r="9"/><path d="m9 9 6 6m0-6-6 6"/>',
  ),
  'file': _IconDef('<path d="M6 3h8l4 4v14H6zM14 3v5h5M9 12h6M9 16h6"/>'),
  'alert': _IconDef('<path d="M12 3 2 20h20L12 3zm0 6v5m0 3h.01"/>'),
  'filter': _IconDef('<path d="M3 4h18l-7 8v6l-4 2v-8L3 4z"/>'),
  'sort': _IconDef('<path d="M7 20V4m-3 3 3-3 3 3M17 4v16m-3-3 3 3 3-3"/>'),
  // 原型 symbol icon-down：viewBox 0 0 12 12，实心填充三角。
  'down': _IconDef(
    '<path d="M2 4h8L6 8z" fill="currentColor"/>',
    viewBoxWidth: 12,
    viewBoxHeight: 12,
  ),
  'layers': _IconDef(
    '<path d="m2 8 10-5 10 5-10 5L2 8zm0 4 10 5 10-5M2 16l10 5 10-5"/>',
  ),
  'person': _IconDef(
    '<circle cx="12" cy="7.5" r="4"/>'
    '<path d="M4 21v-2a8 8 0 0 1 16 0v2z"/>',
  ),
  // -- 日程详情弹窗内联图标（stroke 1.6）--
  'schClock': _IconDef(
    '<circle cx="12" cy="12" r="8.25"/><path d="M12 7.5v4.8l3.2 1.9"/>',
  ),
  'schPin': _IconDef(
    '<path d="M19 10.3c0 4.9-7 9.7-7 9.7s-7-4.8-7-9.7a7 7 0 1 1 14 0Z"/>'
    '<circle cx="12" cy="10.2" r="2.2"/>',
  ),
  'schCalendar': _IconDef(
    '<rect x="4" y="6" width="16" height="14" rx="2"/>'
    '<path d="M8 4v4M16 4v4M4 10h16"/>',
  ),
  'schPerson': _IconDef(
    '<circle cx="12" cy="8" r="3"/>'
    '<path d="M5.5 19c.4-3.3 2.7-5 6.5-5s6.1 1.7 6.5 5"/>',
  ),
  'classroom': _IconDef(
    '<rect x="4" y="5" width="16" height="12" rx="2"/>'
    '<path d="M8 21h8M12 17v4M7.5 9h9M7.5 12h5"/>',
  ),
  'note': _IconDef(
    '<rect x="5" y="4" width="14" height="16" rx="2"/>'
    '<path d="M8 9h8M8 13h8M8 17h5"/>',
  ),
  // -- extra-pages.js paths（stroke 1.6）--
  'back': _IconDef('<path d="m15 5-7 7 7 7"/>'),
  'arrow': _IconDef('<path d="m9 5 7 7-7 7"/>'),
  // settings.js paths.chevron 与 extra-pages.js 的 arrow 是同一条 path，
  // 设置页行尾用 chevron 这个名字，单独立一个别名。
  'chevron': _IconDef('<path d="m9 5 7 7-7 7"/>'),
  'close': _IconDef('<path d="M6 6l12 12M18 6 6 18"/>'),
  'shield': _IconDef(
    '<path d="M12 3 4.5 6v5.2c0 4.8 3 7.9 7.5 9.8 4.5-1.9 7.5-5 7.5-9.8V6z"/>'
    '<path d="m9 12 2 2 4-4"/>',
  ),
  'pinExtra': _IconDef(
    '<path d="M19 10c0 5-7 10-7 10s-7-5-7-10a7 7 0 1 1 14 0Z"/>'
    '<circle cx="12" cy="10" r="2"/>',
  ),
  'fileExtra': _IconDef(
    '<path d="M6 3.5h8l4 4V20H6zM14 3.5V8h4M9 12h6M9 15h6"/>',
  ),
  'info': _IconDef(
    '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  ),
  'phone': _IconDef(
    '<rect x="5" y="2.5" width="14" height="19" rx="2"/><path d="M10 18h4"/>',
  ),
  // eye 的三段 s 必须逐段写出命令字母：_SvgPathParser 的 S 分支只在
  // while 循环结束后才置 _lastCommand='S'，同一 s 命令内的隐式续段
  // 不反射上一控制点，右上弧会画歪（cp1 (12,7) 而非 (17.9,7)，
  // 左右眼角不对称）。数值与原型 extra-pages.js 第 6 行 eye 完全一致，
  // 只补写两个 s；不要把 s 合并回隐式写法。
  'eye': _IconDef(
    '<path d="M2.5 12s3.6-5 9.5-5s9.5 5 9.5 5s-3.6 5-9.5 5S2.5 12 2.5 12Z"/>'
    '<circle cx="12" cy="12" r="2.5"/>',
  ),
  // 新版原型（10-完整原型在线版-新）extra-pages.js 第 6 行 eyeOff：
  // 与 eye 的数值逐字符一致——眼睛部分不再是 eye + 斜杠，而是原型
  // 自带的斜杠 + 两段弧线 + 下半眼睛（`M3 3l18 18` 开头）。解析器
  // 支持 A（相对 a 也支持，见 _SvgPathParser）；`s3.6 5 9.5 5` 前
  // 一条是 A，_lastCommand=='A'，S 反射取当前点，符合 SVG 规范。
  'eyeOff': _IconDef(
    '<path d="M3 3l18 18M10.6 7.1A11.4 11.4 0 0 1 12 7c5.9 0 9.5 5 9.5 5'
    'a14 14 0 0 1-3.2 3.1M6.2 8.2A15 15 0 0 0 2.5 12s3.6 5 9.5 5c1.3 0 '
    '2.5-.2 3.5-.6M10.2 10.2a2.5 2.5 0 0 0 3.6 3.6"/>',
  ),
  'id': _IconDef(
    '<rect x="3" y="5" width="18" height="14" rx="2"/>'
    '<circle cx="8.5" cy="10" r="1.6"/>'
    '<path d="M6 15c.2-1.5 1.2-2.2 2.5-2.2s2.3.7 2.5 2.2M14 10h4M14 14h4"/>',
  ),
  'lock': _IconDef(
    '<rect x="5" y="10" width="14" height="10" rx="2"/>'
    '<path d="M8 10V7a4 4 0 0 1 8 0v3M12 14v2"/>',
  ),
  // -- settings.js paths（stroke 1.6）--
  'sun': _IconDef(
    '<circle cx="12" cy="12" r="4"/>'
    '<path d="M12 2v2M12 20v2M4.93 4.93l1.42 1.42M17.65 17.65l1.42 1.42'
    'M2 12h2M20 12h2M4.93 19.07l1.42-1.42M17.65 6.35l1.42-1.42"/>',
  ),
  'phoneSettings': _IconDef(
    '<rect x="5" y="2.5" width="14" height="19" rx="2"/>'
    '<path d="M9 5h6M10 18.5h4"/>',
  ),
  'shieldSettings': _IconDef(
    '<path d="M12 3 4.5 6v5.2c0 4.8 3 7.9 7.5 9.8 4.5-1.9 7.5-5 7.5-9.8V6z"/>'
    '<path d="M12 10v4"/><circle cx="12" cy="9" r="1"/>',
  ),
  'idSettings': _IconDef(
    '<rect x="3" y="5" width="18" height="14" rx="2"/>'
    '<circle cx="8.5" cy="10.2" r="1.8"/>'
    '<path d="M5.8 15c.3-1.7 1.3-2.5 2.7-2.5s2.4.8 2.7 2.5M14 10h4M14 14h4"/>',
  ),
  'school': _IconDef(
    '<path d="m3 9 9-5 9 5-9 5-9-5Zm3 2.2V16c3 2.6 9 2.6 12 0v-4.8M21 9v6"/>',
  ),
  'logout': _IconDef(
    '<path d="M10 4H6a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h4M13 8l4 4-4 4M17 12H8"/>',
  ),
  'moon': _IconDef('<path d="M20 14.2A8 8 0 0 1 9.8 4a8 8 0 1 0 10.2 10.2Z"/>'),
  'system': _IconDef(
    '<rect x="3" y="4" width="18" height="13" rx="2"/>'
    '<path d="M8 21h8M12 17v4"/>',
  ),
  // -- 我的页内联 SVG（stroke 1.5）--
  'gear': _IconDef(
    '<path d="M9.8 3.1h4.4l.5 2.1c.5.2 1 .4 1.4.6l1.9-1.1 3.1 3.1L20 9.7'
    'c.3.5.5.9.6 1.4l2.1.6v4.4l-2.1.5c-.1.5-.3 1-.6 1.4l1.1 1.9-3.1 3.1'
    '-1.9-1.1c-.4.3-.9.5-1.4.6l-.5 2.1H9.8l-.5-2.1c-.5-.1-1-.3-1.4-.6'
    'L6 23l-3.1-3.1L4 18c-.3-.4-.5-.9-.6-1.4l-2.1-.5v-4.4l2.1-.6'
    'c.1-.5.3-.9.6-1.4L2.9 7.8 6 4.7l1.9 1.1c.4-.2.9-.4 1.4-.6z"'
    // 原型里 transform 只写在 <path> 上，兄弟 <circle> 不受影响。
    // 圆圈 cy=12.6：原型 cy=12，但齿经 translate(1 0) scale(.91) 后视觉
    // 中心在 y=12.60（实测换算见任务汇报），原型圆圈偏上 0.60；按用户
    // 要求下移 0.6 至齿中心。只动 cy，不动齿 path、transform、r、cx。
    ' transform="translate(1 0) scale(.91)"/>'
    '<circle cx="12" cy="12.6" r="3.2"/>',
    strokeWidth: 1.5,
  ),
  'scan': _IconDef(
    '<path d="M8 3H5a2 2 0 0 0-2 2v3M16 3h3a2 2 0 0 1 2 2v3'
    'M8 21H5a2 2 0 0 1-2-2v-3M16 21h3a2 2 0 0 0 2-2v-3"/>'
    '<path class="pr-accent" d="M3 12h18"/>',
    strokeWidth: 1.5,
  ),
  'nearby': _IconDef(
    '<path d="M18 9.5c0 4.4-6 8.5-6 8.5S6 13.9 6 9.5a6 6 0 1 1 12 0Z"/>'
    '<circle class="pr-accent" cx="12" cy="9.5" r="2"/>'
    '<path class="pr-accent" d="M5 17.4c-1.2.4-2 1-2 1.6 0 1.1 4 2 9 2'
    's9-.9 9-2c0-.6-.8-1.2-2-1.6"/>',
    strokeWidth: 1.5,
  ),
  'pending': _IconDef(
    '<circle cx="12" cy="12" r="9"/>'
    '<path class="pr-accent" d="M12 6.5V12l3.5 2"/>',
    strokeWidth: 1.5,
  ),
  'history': _IconDef(
    '<rect x="4" y="3" width="16" height="18" rx="2"/>'
    '<path class="pr-accent" d="M8 8h8M8 12h8M8 16h5"/>',
    strokeWidth: 1.5,
  ),
  'college': _IconDef(
    '<path d="m3 9 9-5 9 5-9 5-9-5Zm2 2v6m5-6v6m4-6v6m5-6v6M3 19h18"/>',
    strokeWidth: 1.5,
  ),
  'major': _IconDef(
    '<path d="m3 8 9-5 9 5-9 5-9-5Zm0 4 9 5 9-5M3 16l9 5 9-5"/>',
    strokeWidth: 1.5,
  ),
  'book': _IconDef(
    '<path d="M12 6c-2.5-2-5.5-2.5-9-1v13c3.5-1.5 6.5-1 9 1'
    'm0-13c2.5-2 5.5-2.5 9-1v13c-3.5-1.5-6.5-1-9 1M12 6v13"/>',
    strokeWidth: 1.5,
  ),
  'people2': _IconDef(
    '<circle cx="9" cy="8" r="3"/>'
    '<path d="M3 20v-2a6 6 0 0 1 12 0v2M16 5.5a3 3 0 0 1 0 5.9'
    'M17 14a5 5 0 0 1 4 5v1"/>',
    strokeWidth: 1.5,
  ),
  'tag': _IconDef(
    '<path d="M19 12.5 12 20l-9-9V4h7l9 8.5Z"/>'
    '<circle cx="7.5" cy="8.5" r="1"/>',
    strokeWidth: 1.5,
  ),
  'user': _IconDef(
    '<circle cx="12" cy="8" r="3.5"/><path d="M5 20v-1a7 7 0 0 1 14 0v1"/>',
    strokeWidth: 1.5,
  ),
  'idCard': _IconDef(
    '<rect x="3" y="5" width="18" height="14" rx="2"/>'
    '<circle cx="8.5" cy="10" r="1.5"/>'
    '<path d="M6 15c.3-1.4 1.2-2 2.5-2s2.2.6 2.5 2m3-5h4m-4 4h4"/>',
    strokeWidth: 1.5,
  ),
  'phoneMobile': _IconDef(
    '<rect x="6" y="3" width="12" height="18" rx="2"/><path d="M10 18h4"/>',
    strokeWidth: 1.5,
  ),
  'mail': _IconDef(
    '<rect x="3" y="5" width="18" height="14" rx="2"/>'
    '<path d="m4 7 8 6 8-6"/>',
    strokeWidth: 1.5,
  ),
  // -- profile-features.js paths（stroke 1.6，原样抄录）--
  // 我的活动/扫码/定位/待签退/签到记录 5 个新页面用；与 09 原型
  // index.html 的 symbol 不重名（radar/camera/star/activity/refresh
  // 在 09 里不存在），直接用原型 JS 里的名字。
  'radar': _IconDef(
    '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/>'
    '<circle cx="12" cy="12" r="1"/><path d="m12 12 5-6"/>',
  ),
  'camera': _IconDef(
    '<path d="M4 8h3l2-3h6l2 3h3v11H4z"/>'
    '<circle cx="12" cy="13" r="3"/>',
  ),
  'star': _IconDef(
    '<path d="m12 3 2.8 5.7 6.3.9-4.55 4.45 1.08 6.28L12 17.4'
    'l-5.63 2.93 1.08-6.28L2.9 9.6l6.3-.9z"/>',
  ),
  // 评价星星选中态：原型 `.pf-stars button[aria-pressed=true] svg`
  // 用 fill:#d39237；描边版 star 填不进色，单列填充版。
  'starFilled': _IconDef(
    '<path d="m12 3 2.8 5.7 6.3.9-4.55 4.45 1.08 6.28L12 17.4'
    'l-5.63 2.93 1.08-6.28L2.9 9.6l6.3-.9z" fill="currentColor"/>',
  ),
  'activity': _IconDef(
    '<path d="M4 20V5a2 2 0 0 1 2-2h9l5 5v12H4Z"/>'
    '<path d="M14 3v5h6M8 12h8M8 16h6"/>',
  ),
  'refresh': _IconDef(
    '<path d="M20 7v5h-5M4 17v-5h5"/>'
    '<path d="M5 9a7.5 7.5 0 0 1 12.8-2L20 12M4 12l2.2 5A7.5 7.5 0 0 0 19 15"/>',
  ),
  // -- 日程编辑器 / 详情页手风琴 --
  'plus': _IconDef('<path d="M12 4v16M4 12h16"/>', strokeWidth: 1.8),
  'chevronDown': _IconDef('<path d="m6 9 6 6 6-6"/>'),
  // 原型“加载更多”按钮的 chevron：m5 9 7 7 7-7，stroke 2（与 chevronDown 不同）。
  'moreChevron': _IconDef('<path d="m5 9 7 7 7-7"/>', strokeWidth: 2),
  'checkBold': _IconDef('<path d="m5 12 4.5 4.5L19 7"/>', strokeWidth: 2.4),
  'dtArrow': _IconDef('<path d="m7 10 5 5 5-5"/>', strokeWidth: 1.7),
  // -- 状态栏（index.html 内联 SVG）--
  'signal': _IconDef(
    '<path d="M1 10h3v3H1zm5-3h3v6H6zm5-3h3v9h-3zm5-3h3v12h-3z" '
    'fill="currentColor"/>',
    viewBoxWidth: 20,
    viewBoxHeight: 14,
    strokeWidth: 0,
  ),
  'wifi': _IconDef(
    '<path d="M1 4c5-4 13-4 18 0M4 7c4-3 8-3 12 0M7 10c2-2 4-2 6 0"/>'
    '<circle cx="10" cy="12" r="1" fill="currentColor"/>',
    viewBoxWidth: 20,
    viewBoxHeight: 14,
    strokeWidth: 2,
  ),
  'battery': _IconDef(
    '<rect x="1" y="2" width="17" height="10" rx="2"/>'
    '<path d="M20 5v4"/>'
    '<rect x="3" y="4" width="12" height="6" rx="1" '
    'fill="currentColor" stroke="none"/>',
    viewBoxWidth: 21,
    viewBoxHeight: 14,
    strokeWidth: 1.5,
  ),
};

/// 已注册的原型图标名（测试与核对用）。
List<String> get protoIconNames => _protoIconDefs.keys.toList();

// ---------------------------------------------------------------------------
// SVG 解析与绘制
// ---------------------------------------------------------------------------

class _SvgElement {
  _SvgElement({
    required this.path,
    required this.fill,
    required this.accent,
    this.strokeWidth,
  });

  final Path path;
  final bool fill;
  final bool accent;
  final double? strokeWidth;
}

class _ParsedIcon {
  _ParsedIcon(this.elements);
  final List<_SvgElement> elements;
}

final Map<String, _ParsedIcon> _parsedCache = {};

_ParsedIcon _parseIcon(_IconDef def) {
  final elements = <_SvgElement>[];
  final elementRe = RegExp(r'<(path|circle|rect)\s+([^>]*?)\s*/?>');
  final attrRe = RegExp(r'([\w-]+)="([^"]*)"');
  for (final match in elementRe.allMatches(def.svg)) {
    final tag = match.group(1)!;
    final attrs = <String, String>{};
    for (final attr in attrRe.allMatches(match.group(2)!)) {
      attrs[attr.group(1)!] = attr.group(2)!;
    }
    final fill = attrs['fill'] == 'currentColor' || attrs['stroke'] == 'none';
    final accent = (attrs['class'] ?? '').contains('pr-accent');
    final strokeWidth = attrs['stroke-width'] == null
        ? null
        : double.tryParse(attrs['stroke-width']!);
    Path path;
    if (tag == 'path') {
      path = _SvgPathParser(attrs['d'] ?? '').parse();
    } else if (tag == 'circle') {
      final cx = double.parse(attrs['cx'] ?? '0');
      final cy = double.parse(attrs['cy'] ?? '0');
      final r = double.parse(attrs['r'] ?? '0');
      path = Path()
        ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    } else {
      final x = double.parse(attrs['x'] ?? '0');
      final y = double.parse(attrs['y'] ?? '0');
      final w = double.parse(attrs['width'] ?? '0');
      final h = double.parse(attrs['height'] ?? '0');
      final rx = double.tryParse(attrs['rx'] ?? '') ?? 0;
      path = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(rx),
          ),
        );
    }
    // 元素自身的 transform（仅支持 translate/scale 组合）：原型齿轮的
    // transform 只写在 `<path>` 上，兄弟 `<circle>` 不受影响。
    final transform = attrs['transform'];
    if (transform != null) {
      path = path.transform(_parseTransform(transform).storage);
    }
    elements.add(
      _SvgElement(
        path: path,
        fill: fill,
        accent: accent,
        strokeWidth: strokeWidth,
      ),
    );
  }
  return _ParsedIcon(elements);
}

/// 仅支持 `translate(tx ty) scale(s)` 组合（齿轮图标用）。
/// 变换列表从左到右相乘：M = T × S（先缩放、后平移）。
Matrix4 _parseTransform(String transform) {
  final translateRe = RegExp(r'translate\(\s*([-\d.]+)\s+([-\d.]+)\s*\)');
  final scaleRe = RegExp(r'scale\(\s*([-\d.]+)\s*\)');
  final translate = translateRe.firstMatch(transform);
  final scale = scaleRe.firstMatch(transform);
  final tx = translate == null ? 0.0 : double.parse(translate.group(1)!);
  final ty = translate == null ? 0.0 : double.parse(translate.group(2)!);
  final s = scale == null ? 1.0 : double.parse(scale.group(1)!);
  // 列主序：[s,0,0,0, 0,s,0,0, 0,0,1,0, tx,ty,0,1]。
  return Matrix4.fromList(<double>[
    s,
    0,
    0,
    0,
    0,
    s,
    0,
    0,
    0,
    0,
    1,
    0,
    tx,
    ty,
    0,
    1,
  ]);
}

class _ProtoIconPainter extends CustomPainter {
  _ProtoIconPainter(
    this.def, {
    required this.color,
    required this.accentColor,
    this.strokeWidth,
  });

  final _IconDef def;
  final Color color;
  final Color accentColor;
  final double? strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final parsed = _parsedCache.putIfAbsent(def.svg, () => _parseIcon(def));
    canvas.save();
    canvas.scale(
      size.width / def.viewBoxWidth,
      size.height / def.viewBoxHeight,
    );
    for (final element in parsed.elements) {
      if (element.fill) {
        canvas.drawPath(
          element.path,
          Paint()
            ..style = PaintingStyle.fill
            ..color = element.accent ? accentColor : color,
        );
      } else {
        canvas.drawPath(
          element.path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth =
                element.strokeWidth ?? strokeWidth ?? def.strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = element.accent ? accentColor : color,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ProtoIconPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.def != def;
  }
}

// ---------------------------------------------------------------------------
// SVG path 解析器（M/L/H/V/C/S/Q/T/A/Z，大小写区分相对/绝对坐标）
// ---------------------------------------------------------------------------

class _SvgPathParser {
  _SvgPathParser(this.d);

  final String d;
  final List<Object> _tokens = [];
  int _index = 0;

  double _x = 0;
  double _y = 0;
  double _startX = 0;
  double _startY = 0;
  double? _lastCubicX;
  double? _lastCubicY;
  double? _lastQuadX;
  double? _lastQuadY;
  String _lastCommand = '';

  Path parse() {
    _tokenize();
    final path = Path();
    while (_index < _tokens.length) {
      final token = _tokens[_index];
      if (token is! String) {
        throw FormatException('SVG path 缺少命令：$d（位置 $_index）');
      }
      _index++;
      final command = token;
      final relative = command.toLowerCase() == command;
      switch (command.toUpperCase()) {
        case 'M':
          _moveTo(path, relative);
          // M 之后的多余坐标对按 L 处理。
          while (_peekNumber()) {
            _lineTo(path, relative);
          }
        case 'L':
          while (_peekNumber()) {
            _lineTo(path, relative);
          }
        case 'H':
          while (_peekNumber()) {
            final x = _nextNumber();
            _x = relative ? _x + x : x;
            path.lineTo(_x, _y);
          }
          _lastCommand = 'L';
        case 'V':
          while (_peekNumber()) {
            final y = _nextNumber();
            _y = relative ? _y + y : y;
            path.lineTo(_x, _y);
          }
          _lastCommand = 'L';
        case 'C':
          while (_peekNumber()) {
            final x1 = _nextNumber();
            final y1 = _nextNumber();
            final x2 = _nextNumber();
            final y2 = _nextNumber();
            final x = _nextNumber();
            final y = _nextNumber();
            final ax1 = relative ? _x + x1 : x1;
            final ay1 = relative ? _y + y1 : y1;
            final ax2 = relative ? _x + x2 : x2;
            final ay2 = relative ? _y + y2 : y2;
            final ax = relative ? _x + x : x;
            final ay = relative ? _y + y : y;
            path.cubicTo(ax1, ay1, ax2, ay2, ax, ay);
            _lastCubicX = ax2;
            _lastCubicY = ay2;
            _lastQuadX = null;
            _lastQuadY = null;
            _x = ax;
            _y = ay;
          }
          _lastCommand = 'C';
        case 'S':
          while (_peekNumber()) {
            final x2 = _nextNumber();
            final y2 = _nextNumber();
            final x = _nextNumber();
            final y = _nextNumber();
            final ax1 = _lastCommand == 'C' || _lastCommand == 'S'
                ? 2 * _x - (_lastCubicX ?? _x)
                : _x;
            final ay1 = _lastCommand == 'C' || _lastCommand == 'S'
                ? 2 * _y - (_lastCubicY ?? _y)
                : _y;
            final ax2 = relative ? _x + x2 : x2;
            final ay2 = relative ? _y + y2 : y2;
            final ax = relative ? _x + x : x;
            final ay = relative ? _y + y : y;
            path.cubicTo(ax1, ay1, ax2, ay2, ax, ay);
            _lastCubicX = ax2;
            _lastCubicY = ay2;
            _lastQuadX = null;
            _lastQuadY = null;
            _x = ax;
            _y = ay;
            // _lastCommand 必须在循环内更新：同一 s 命令的隐式续段要
            // 反射上一段的控制点，写在循环外会导致第 2 段起反射失效
            //（eye 右上弧画歪的根因；见 eye 定义处的注释）。
            _lastCommand = 'S';
          }
        case 'Q':
          while (_peekNumber()) {
            final x1 = _nextNumber();
            final y1 = _nextNumber();
            final x = _nextNumber();
            final y = _nextNumber();
            final ax1 = relative ? _x + x1 : x1;
            final ay1 = relative ? _y + y1 : y1;
            final ax = relative ? _x + x : x;
            final ay = relative ? _y + y : y;
            path.quadraticBezierTo(ax1, ay1, ax, ay);
            _lastQuadX = ax1;
            _lastQuadY = ay1;
            _lastCubicX = null;
            _lastCubicY = null;
            _x = ax;
            _y = ay;
          }
          _lastCommand = 'Q';
        case 'T':
          while (_peekNumber()) {
            final x = _nextNumber();
            final y = _nextNumber();
            final ax1 = _lastCommand == 'Q' || _lastCommand == 'T'
                ? 2 * _x - (_lastQuadX ?? _x)
                : _x;
            final ay1 = _lastCommand == 'Q' || _lastCommand == 'T'
                ? 2 * _y - (_lastQuadY ?? _y)
                : _y;
            final ax = relative ? _x + x : x;
            final ay = relative ? _y + y : y;
            path.quadraticBezierTo(ax1, ay1, ax, ay);
            _lastQuadX = ax1;
            _lastQuadY = ay1;
            _lastCubicX = null;
            _lastCubicY = null;
            _x = ax;
            _y = ay;
            // 与 'S' 分支同理：_lastCommand 必须在循环内更新，隐式
            // 续段的反射才生效。
            _lastCommand = 'T';
          }
        case 'A':
          while (_peekNumber()) {
            final rx = _nextNumber();
            final ry = _nextNumber();
            final rotation = _nextNumber();
            final largeArc = _nextNumber() != 0;
            final sweep = _nextNumber() != 0;
            final x = _nextNumber();
            final y = _nextNumber();
            final ax = relative ? _x + x : x;
            final ay = relative ? _y + y : y;
            _arcTo(path, rx, ry, rotation, largeArc, sweep, ax, ay);
            _lastCubicX = null;
            _lastCubicY = null;
            _lastQuadX = null;
            _lastQuadY = null;
            _x = ax;
            _y = ay;
          }
          _lastCommand = 'A';
        case 'Z':
          path.close();
          _x = _startX;
          _y = _startY;
          _lastCubicX = null;
          _lastCubicY = null;
          _lastQuadX = null;
          _lastQuadY = null;
          _lastCommand = 'Z';
        default:
          throw FormatException('SVG path 不支持的命令 $command：$d');
      }
    }
    return path;
  }

  void _moveTo(Path path, bool relative) {
    final x = _nextNumber();
    final y = _nextNumber();
    _x = relative ? _x + x : x;
    _y = relative ? _y + y : y;
    path.moveTo(_x, _y);
    _startX = _x;
    _startY = _y;
    _lastCommand = 'M';
  }

  void _lineTo(Path path, bool relative) {
    final x = _nextNumber();
    final y = _nextNumber();
    _x = relative ? _x + x : x;
    _y = relative ? _y + y : y;
    path.lineTo(_x, _y);
    _lastCommand = 'L';
  }

  bool _peekNumber() {
    return _index < _tokens.length && _tokens[_index] is double;
  }

  double _nextNumber() {
    if (!(_index < _tokens.length && _tokens[_index] is double)) {
      throw FormatException('SVG path 参数不足：$d（位置 $_index）');
    }
    return _tokens[_index++] as double;
  }

  void _tokenize() {
    final tokenRe = RegExp(
      r'([A-Za-z])|(-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)',
    );
    for (final match in tokenRe.allMatches(d)) {
      if (match.group(1) != null) {
        _tokens.add(match.group(1)!);
      } else {
        _tokens.add(double.parse(match.group(2)!));
      }
    }
  }

  /// SVG 弧线（端点参数化 → 圆心参数化，见 SVG 规范 F.6.5）。
  /// 原型图标的旋转角均为 0；非零旋转角用折线近似。
  void _arcTo(
    Path path,
    double rx,
    double ry,
    double rotation,
    bool largeArc,
    bool sweep,
    double x,
    double y,
  ) {
    if (rx == 0 || ry == 0) {
      path.lineTo(x, y);
      return;
    }
    rx = rx.abs();
    ry = ry.abs();
    final phi = rotation * math.pi / 180;
    final cosPhi = math.cos(phi);
    final sinPhi = math.sin(phi);
    final dx = (_x - x) / 2;
    final dy = (_y - y) / 2;
    final x1p = cosPhi * dx + sinPhi * dy;
    final y1p = -sinPhi * dx + cosPhi * dy;
    final lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry);
    if (lambda > 1) {
      final s = math.sqrt(lambda);
      rx *= s;
      ry *= s;
    }
    final num = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p;
    final den = rx * rx * y1p * y1p + ry * ry * x1p * x1p;
    var co = den == 0 ? 0.0 : math.sqrt(math.max(0, num / den));
    if (largeArc == sweep) co = -co;
    final cxp = co * rx * y1p / ry;
    final cyp = -co * ry * x1p / rx;
    final cx = cosPhi * cxp - sinPhi * cyp + (_x + x) / 2;
    final cy = sinPhi * cxp + cosPhi * cyp + (_y + y) / 2;

    double angle(double ux, double uy, double vx, double vy) {
      final dot = ux * vx + uy * vy;
      final len = math.sqrt(ux * ux + uy * uy) * math.sqrt(vx * vx + vy * vy);
      var a = math.acos((dot / len).clamp(-1, 1));
      if (ux * vy - uy * vx < 0) a = -a;
      return a;
    }

    final ux = (x1p - cxp) / rx;
    final uy = (y1p - cyp) / ry;
    final vx = (-x1p - cxp) / rx;
    final vy = (-y1p - cyp) / ry;
    final theta1 = angle(1, 0, ux, uy);
    var dTheta = angle(ux, uy, vx, vy);
    if (!sweep && dTheta > 0) dTheta -= 2 * math.pi;
    if (sweep && dTheta < 0) dTheta += 2 * math.pi;

    if (rotation == 0) {
      path.arcTo(
        Rect.fromCenter(center: Offset(cx, cy), width: 2 * rx, height: 2 * ry),
        theta1,
        dTheta,
        false,
      );
      return;
    }
    // 非零旋转角：按参数方程采样折线近似。
    const steps = 32;
    for (var i = 1; i <= steps; i++) {
      final t = theta1 + dTheta * i / steps;
      final ex = cx + rx * math.cos(t) * cosPhi - ry * math.sin(t) * sinPhi;
      final ey = cy + rx * math.cos(t) * sinPhi + ry * math.sin(t) * cosPhi;
      path.lineTo(ex, ey);
    }
  }
}
