// 日程度量：08 `design/tokens.dart` 的 sch* 度量值。
//
// 周表：44px 时间列 + 7 列；表头 45px；6 行随内容伸展；横 gap 3、纵 gap 4。
// 弹窗圆角 16（08 `profileDialogRadius`）；周按钮高 36；新增按钮 38。

import 'dart:ui';

abstract final class ScheduleMetrics {
  static const gridTimeWidth = 44.0;
  static const gridHeaderHeight = 45.0;
  static const gridMinRowHeight = 44.0;
  static const gridGap = 3.0;
  static const gridRowGap = 4.0;
  static const periodDividerHeight = 0.5;
  static const periodDividerDashLength = 4.0;
  static const periodDividerDashGap = 2.0;
  static const periodDividerColor = Color(0x5CA48B6E);
  static const addSize = 38.0;
  static const weekButtonHeight = 36.0;
  static const dialogRadius = 16.0;
  static const tileRadius = 6.0;
  static const agendaRadius = 8.0;
  static const personalTileAccentWidth = 2.0;
  static const entryAccentWidth = 3.0;
}
