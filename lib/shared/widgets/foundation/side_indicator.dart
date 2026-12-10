// 板块三点指示器。
// 长按 200ms 打开板块选择器。
// - 点按（没长按）：显示提示 2.4 秒；
// - 长按（鼠标只认左键）：打开选择器；按住期间移动超过 12px
//   取消长按；打开时轻震动；
// - 打开后上下滑动（每 29.4px 一档）或方向键切换预览项，
//   预览只高亮不提交；松开确认：只有预览项变了才提交（调用方负责
//   回到列表顶、重载、Toast「已切换至X」），没变只关选择器；
// - 选择器锚在按住位置（left clamp 40..宽-78，top clamp 75..高-75，
//   以 .app 为参照）；键盘打开时锚在 (10, 高/2)；
// - Esc 关闭不提交；Enter/空格在打开时提交。
// 指示器贴左边缘垂直居中，浮于页面左侧。

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/proto_tokens.dart';

const List<String> _shortPlateNames = ['完满', '就创', '名师'];

/// 板块名（与广场 `plateNames` 一致：完满活动/就创活动/名师课堂）。
const List<String> sidePlateNames = ['完满活动', '就创活动', '名师课堂'];

/// 长按打开选择器的阈值。
const Duration kSideIndicatorHoldDuration = Duration(milliseconds: 200);

/// 原型 `.side-*` 尺寸（08 `PlazaMetrics`）。
const double _sideHitWidth = 44;
const double _sideHitHeight = 76;
const double _sideTrackHeight = 53;
const double _sideDotSize = 6;
const double _pickerWidth = 68;
const double _pickerOptionHeight = 35;

/// 原型 `--spring` 曲线 cubic-bezier(.18,1.35,.32,1)。
const Cubic _spring = Cubic(0.18, 1.35, 0.32, 1);

class SideIndicatorOverlay extends StatefulWidget {
  const SideIndicatorOverlay({
    super.key,
    required this.plate,
    required this.pageWidth,
    required this.pageHeight,
    required this.onCommit,
    this.trackWidth = 20,
  });

  /// 当前板块（0/1/2）。
  final int plate;

  /// 广场页宽高（.app 宽高 = 页宽高 + 状态栏 45 + 底部导航 81）。
  final double pageWidth;
  final double pageHeight;

  /// 指示器容器宽度（与列表左内边距一致，使三点居中于屏幕左边缘与列表左边缘之间）。
  final double trackWidth;

  /// 提交回调：只有预览项变了才调；调用方负责回到列表顶、重载、Toast。
  final ValueChanged<int> onCommit;

  @override
  State<SideIndicatorOverlay> createState() => _SideIndicatorOverlayState();
}

class _SideIndicatorOverlayState extends State<SideIndicatorOverlay> {
  final _focusNode = FocusNode();
  Timer? _holdTimer;
  Timer? _hintTimer;

  bool _holding = false;
  bool _pickerOpen = false;
  bool _hintVisible = false;
  int _previewPlate = 0;
  int _startIndex = 0;
  int? _pointerId;
  double _startX = 0;
  double _startY = 0;
  bool _cancelled = false;
  double _pickerLeft = 40;
  double _pickerTopCenter = 0;

  /// 指示器在页内的垂直中心（原型 top:50% 以 .app 计，页顶在 .app 内 45px 下）。
  double get _centerY => widget.pageHeight / 2 + 18;

  @override
  void dispose() {
    _holdTimer?.cancel();
    _hintTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  bool _inHitArea(Offset local) {
    return local.dx >= 0 &&
        local.dx <= _sideHitWidth &&
        local.dy >= _centerY - _sideHitHeight / 2 &&
        local.dy <= _centerY + _sideHitHeight / 2;
  }

  Offset _toLocal(Offset global) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return global;
    return box.globalToLocal(global);
  }

  void _onPointerDown(PointerDownEvent event) {
    if (event.kind == ui.PointerDeviceKind.mouse && event.buttons != 0x01) {
      return;
    }
    if (_pointerId != null) return;
    final local = _toLocal(event.position);
    if (!_inHitArea(local)) return;
    _pointerId = event.pointer;
    _startX = local.dx;
    _startY = local.dy;
    _startIndex = widget.plate;
    _cancelled = false;
    _hintVisible = false;
    _hintTimer?.cancel();
    _focusNode.requestFocus();
    setState(() => _holding = true);
    _holdTimer?.cancel();
    _holdTimer = Timer(kSideIndicatorHoldDuration, () {
      if (_pointerId != null && !_cancelled && mounted) {
        _openPicker(_startX, _startY);
      }
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointerId) return;
    final local = _toLocal(event.position);
    final dx = local.dx - _startX;
    final dy = local.dy - _startY;
    if (!_pickerOpen) {
      if (math.sqrt(dx * dx + dy * dy) > 12) {
        _cancelled = true;
        _holdTimer?.cancel();
        if (_holding) setState(() => _holding = false);
      }
      return;
    }
    final next = (_startIndex + (dy / 29.4).round()).clamp(0, 2);
    if (next != _previewPlate) {
      setState(() => _previewPlate = next);
      HapticFeedback.lightImpact();
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointerId) return;
    final wasOpen = _pickerOpen;
    final wasCancelled = _cancelled;
    _pointerId = null;
    _closePicker(commit: true);
    if (!wasOpen && !wasCancelled) _showHint();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointerId) return;
    _pointerId = null;
    _closePicker(commit: false);
  }

  void _openPicker(double anchorX, double anchorY) {
    // 原型 openPicker：left = clamp(anchorX+32, 40, 宽-78)，
    // top = clamp(anchorY, 75, 高-75)，均以 .app（页高 + 126）计。
    final appHeight = widget.pageHeight + 126;
    final left = (anchorX + 32).clamp(40.0, widget.pageWidth - 78);
    final topCenter = (anchorY + 45).clamp(75.0, appHeight - 75) - 45;
    setState(() {
      _pickerLeft = left;
      _pickerTopCenter = topCenter;
      _previewPlate = widget.plate;
      _startIndex = widget.plate;
      _holding = false;
      _pickerOpen = true;
      _hintVisible = false;
    });
    HapticFeedback.lightImpact();
  }

  void _closePicker({required bool commit}) {
    _holdTimer?.cancel();
    final changed = commit && _pickerOpen && _previewPlate != widget.plate;
    final preview = _previewPlate;
    setState(() {
      _holding = false;
      _pickerOpen = false;
      _previewPlate = widget.plate;
    });
    if (changed) widget.onCommit(preview);
  }

  void _showHint() {
    _hintTimer?.cancel();
    setState(() => _hintVisible = true);
    _hintTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _hintVisible = false);
    });
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.space &&
        key != LogicalKeyboardKey.arrowUp &&
        key != LogicalKeyboardKey.arrowDown &&
        key != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.escape) {
      _closePicker(commit: false);
      return KeyEventResult.handled;
    }
    if (!_pickerOpen) {
      // 原型：未打开时 Enter/空格/方向键都打开选择器（锚在 10, 高/2）。
      _openPicker(10, _centerY);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown) {
      final next =
          (_previewPlate + (key == LogicalKeyboardKey.arrowDown ? 1 : -1))
              .clamp(0, 2);
      if (next != _previewPlate) setState(() => _previewPlate = next);
      return KeyEventResult.handled;
    }
    _closePicker(commit: true);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: _centerY - _sideHitHeight / 2,
            child: _buildHitArea(),
          ),
          Positioned(
            left: _pickerLeft,
            // 面板高 117，居中在锚点上（顶 -58.5、底 +58.5；原型
            // `.picker{top:50%;transform:translate(0,-50%)}`）。
            top: _pickerTopCenter - 58.5,
            child: Offstage(offstage: !_pickerOpen, child: _buildPicker()),
          ),
          Positioned(
            left: _pickerLeft + 2,
            // 提示在 +78，离面板底 19.5px（原型
            // `.picker-caption{top:calc(50% + 78px)}`）。文案不加空格
            //（用户 2026-11-21 定，继续用「上下滑动·松开切换」）。
            top: _pickerTopCenter + 78,
            child: Offstage(
              offstage: !_pickerOpen,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: tokens.plazaPickerCaptionFill,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '上下滑动·松开切换',
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ),
            ),
          ),
          if (_hintVisible)
            Positioned(
              left: 31,
              top: _centerY - 11,
              child: Container(
                key: const Key('plateHint'),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: tokens.toastFill,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Text(
                  '长按后上下滑动切换活动板块',
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHitArea() {
    final tokens = context.protoTokens;
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _onKeyEvent,
      child: Semantics(
        label: '切换活动板块。长按后上下滑动，松开确认。当前${sidePlateNames[widget.plate]}',
        button: true,
        expanded: _pickerOpen,
        child: Container(
          // 透明色让整个 44×76 点击区都能命中测试：没有它时只有
          // 21 宽的轨道能接住指针，轨道外的空白点不进 Listener。
          key: const Key('sideHit'),
          width: _sideHitWidth,
          height: _sideHitHeight,
          color: Colors.transparent,
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: widget.trackWidth,
              height: _sideTrackHeight,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(12),
                ),
                border: _holding
                    ? Border.all(
                        color: tokens.plazaSideTrackHoldingBorder,
                        width: 2,
                      )
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: i == 2 ? 0 : 6),
                      child: AnimatedScale(
                        scale: widget.plate == i ? 1.06 : 1.0,
                        duration: const Duration(milliseconds: 250),
                        curve: _spring,
                        child: Container(
                          width: _sideDotSize,
                          height: _sideDotSize,
                          decoration: BoxDecoration(
                            color: widget.plate == i
                                ? tokens.gold
                                : tokens.plazaSideDot,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPicker() {
    final tokens = context.protoTokens;
    return AnimatedScale(
      scale: _pickerOpen ? 1.0 : 0.65,
      alignment: Alignment.centerLeft,
      duration: const Duration(milliseconds: 290),
      curve: _spring,
      child: AnimatedOpacity(
        opacity: _pickerOpen ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 160),
        child: Container(
          key: const Key('platePicker'),
          width: _pickerWidth,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.plazaPickerGradientTop,
                tokens.plazaPickerGradientBottom,
              ],
            ),
            border: Border.all(color: tokens.plazaPickerBorder),
            boxShadow: [
              BoxShadow(
                color: tokens.plazaPickerShadow,
                blurRadius: 23,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: tokens.plazaPickerShadow2,
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [for (var i = 0; i < 3; i++) _buildOption(i)],
          ),
        ),
      ),
    );
  }

  Widget _buildOption(int index) {
    final tokens = context.protoTokens;
    final preview = _previewPlate == index;
    // 选项选中/取消选中用 150ms 线性渐隐：之前是 250ms 回弹曲线
    // （_spring 带 1.35 overshoot），快速滑动时多组动画
    // 叠加显滞后（用户实机反馈）。
    return AnimatedScale(
      scale: preview ? 1.04 : 0.89,
      duration: const Duration(milliseconds: 150),
      curve: Curves.linear,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.linear,
        height: _pickerOptionHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: preview
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tokens.plazaPickerPreviewGradient1,
                    tokens.plazaPickerPreviewGradient2,
                    tokens.plazaPickerPreviewGradient3,
                  ],
                  stops: const [0.0, 0.65, 1.0],
                )
              : null,
          boxShadow: preview
              ? [
                  BoxShadow(
                    color: tokens.plazaPickerPreviewShadow,
                    blurRadius: 9,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          _shortPlateNames[index],
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: preview ? 15 : 13,
            fontWeight: preview ? FontWeight.w800 : FontWeight.w400,
            color: preview
                ? tokens.plazaPickerPreviewText
                : tokens.plazaPickerOptionText,
          ),
        ),
      ),
    );
  }
}
