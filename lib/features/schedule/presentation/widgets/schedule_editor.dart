// 新增/编辑日程弹窗（08 `widgets/schedule_editor.dart` 1:1）。
//
// 字段与校验与原型一致：标题必填 ≤40 字、地点 ≤60 字选填、
// 备注 ≤200 字选填、教学周复选 + 单周/双周/全选/清空预设、
// 错误文案“请填写日程标题”/“请至少选择一个教学周”。
// 星期/节次用原型同款下拉菜单（悬浮 Overlay 层）。
//
// 与 08 的不同（正式规则优先）：教学周范围是正式动态 lastWeek
// （C12，预设同样只覆盖 1..lastWeek）；保存走真实 provider——
// 冲突（S29）与写操作不确定（S28）的 provider 文案原样显示在
// 错误行；保存中禁用输入与按钮（08 无网络态，正式须有）。
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../data/models/schedule_models.dart';
import '../../domain/schedule_calendar.dart';
import '../providers/schedule_provider.dart';

Future<bool?> showScheduleEditor(
  BuildContext context, {
  required int week,
  required int lastWeek,
  required int day,
  required int slot,
  UserSchedule? initial,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: context.protoTokens.scheduleOverlay,
    barrierDismissible: false,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: context.protoTokens.scheduleDialogFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: context.protoTokens.scheduleEditorBorder,
        ),
      ),
      child: ScheduleEditor(
        week: week,
        lastWeek: lastWeek,
        day: day,
        slot: slot,
        initial: initial,
      ),
    ),
  );
}

class ScheduleEditor extends ConsumerStatefulWidget {
  const ScheduleEditor({
    super.key,
    required this.week,
    required this.lastWeek,
    required this.day,
    required this.slot,
    this.initial,
  });
  final int week, lastWeek, day, slot;
  final UserSchedule? initial;
  @override
  ConsumerState<ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends ConsumerState<ScheduleEditor> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _detailsCtrl;
  late int _day;
  late int _slot;
  late Set<int> _weeks;
  String? _error;
  bool _saving = false;
  bool _dayMenuOpen = false;
  bool _slotMenuOpen = false;
  // 悬浮菜单的锚点（触发器 RenderBox）与 OverlayEntry；菜单关闭、
  // 对话框关闭（dispose）与滚动时都要移除 entry。
  final _dayTriggerKey = GlobalKey();
  final _slotTriggerKey = GlobalKey();
  OverlayEntry? _menuEntry;
  // S7 键盘导航：当前打开的菜单（星期/节次）与键盘高亮的选项（1-based，
  // 打开时落在已选项上）；菜单面板的焦点与滚动控制器。
  bool _menuIsDay = false;
  int? _menuHighlight;
  final _menuFocus = FocusNode();
  final _menuScroll = ScrollController();
  final _dayTriggerFocus = FocusNode();
  final _slotTriggerFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final entry = widget.initial;
    _titleCtrl = TextEditingController(text: entry?.title ?? '');
    _locationCtrl = TextEditingController(text: entry?.location ?? '');
    _detailsCtrl = TextEditingController(text: entry?.details ?? '');
    _day = entry?.x ?? widget.day;
    _slot = entry?.y ?? widget.slot;
    _weeks = entry != null
        ? entry.z.toSet()
        : {widget.week};
  }

  @override
  void dispose() {
    _menuEntry?.remove();
    _menuEntry = null;
    _menuFocus.dispose();
    _menuScroll.dispose();
    _dayTriggerFocus.dispose();
    _slotTriggerFocus.dispose();
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = '请填写日程标题');
      return;
    }
    if (_weeks.isEmpty) {
      setState(() => _error = '请至少选择一个教学周');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(scheduleProvider.notifier)
          .save(
            UserSchedule(
              id: widget.initial?.id ?? 0,
              title: title,
              location: _locationCtrl.text.trim(),
              details: _detailsCtrl.text.trim(),
              x: _day,
              y: _slot,
              z: _weeks.toList()..sort(),
            ),
            creating: widget.initial == null,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiException
              ? error.message
              : '保存失败，请稍后重试。',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _applyPreset(String preset) {
    setState(() {
      final last = widget.lastWeek;
      _weeks = switch (preset) {
        'odd' => {for (var w = 1; w <= last; w += 2) w},
        'even' => {for (var w = 2; w <= last; w += 2) w},
        'all' => {for (var w = 1; w <= last; w++) w},
        _ => <int>{},
      };
      // 08：预设点按后错误文案保留至下次提交，不清除。
    });
  }

  // -- 悬浮下拉菜单（08 `.ed-select-menu`：absolute、top calc(100% + 5px)、
  // z-index 22、阴影 0 8px 24px #342b1b1c；下方空间不足时向上展开）--------
  void _toggleMenu({required bool isDay}) {
    final isOpen = isDay ? _dayMenuOpen : _slotMenuOpen;
    if (isOpen) {
      _hideMenu();
      return;
    }
    _hideMenu(); // 先关另一路。
    final key = isDay ? _dayTriggerKey : _slotTriggerKey;
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !mounted) return;
    final triggerTopLeft = box.localToGlobal(Offset.zero);
    final triggerBottom = triggerTopLeft.dy + box.size.height;
    final labels = isDay
        ? ScheduleCalendar.weekdays
        : List.generate(6, (i) => ScheduleCalendar.periods(i + 1));
    // 08 `openEditorPicker`：下方空间 < min(所需高度, 130) 且上方更大时
    // 向上展开；maxHeight = max(44, min(182, 可用空间))。
    final screenHeight = MediaQuery.sizeOf(context).height;
    final below = screenHeight - (triggerBottom + 5);
    final above = triggerTopLeft.dy - 5;
    final required = labels.length * 40 + 8; // 选项 40px + 菜单内边距。
    final opensUp = below < math.min(required, 130) && above > below;
    final maxH = math.max(44, math.min(182, (opensUp ? above : below).floor()));
    setState(() {
      if (isDay) {
        _dayMenuOpen = true;
      } else {
        _slotMenuOpen = true;
      }
      // S7：打开时键盘高亮落在已选项上（08“聚焦已选项”）。
      _menuIsDay = isDay;
      _menuHighlight = isDay ? _day : _slot;
    });
    final entry = OverlayEntry(
      builder: (overlayContext) => Stack(
        children: [
          // 全屏透明 barrier：点外关闭菜单。
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _hideMenu,
              child: Container(color: Colors.transparent),
            ),
          ),
          Positioned(
            left: triggerTopLeft.dx,
            width: box.size.width,
            top: opensUp ? null : triggerBottom + 5,
            bottom: opensUp ? screenHeight - triggerTopLeft.dy + 5 : null,
            child: _buildMenuPanel(
              isDay: isDay,
              labels: labels,
              maxHeight: maxH.toDouble(),
            ),
          ),
        ],
      ),
    );
    _menuEntry = entry;
    Overlay.of(context).insert(entry);
    // 菜单面板的 autofocus 在 OverlayEntry 里不可靠（焦点仍留在
    // 编辑器根 Focus 上）：插入后显式要焦点。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (_dayMenuOpen || _slotMenuOpen)) {
        _menuFocus.requestFocus();
        // S7：打开时也把已选项滚进可视区（08“聚焦已选项”）。
        _scrollMenuToHighlight();
      }
    });
  }

  /// 把当前高亮项滚进菜单可视区（选项 40px、菜单内边距 4px）。
  void _scrollMenuToHighlight() {
    final highlight = _menuHighlight;
    if (highlight == null || !_menuScroll.hasClients) return;
    final position = _menuScroll.position;
    final top = 4.0 + (highlight - 1) * 40;
    final bottom = top + 40;
    final view = position.viewportDimension;
    if (top < position.pixels) {
      _menuScroll.jumpTo((top - 4).clamp(0, position.maxScrollExtent));
    } else if (bottom > position.pixels + view) {
      _menuScroll.jumpTo(
        (bottom - view + 4).clamp(0, position.maxScrollExtent),
      );
    }
  }

  void _hideMenu() {
    _menuEntry?.remove();
    _menuEntry = null;
    if (_dayMenuOpen || _slotMenuOpen) {
      // 键盘打开的菜单关闭后，焦点回到触发器。
      final returnFocus = _menuFocus.hasFocus;
      final wasDay = _menuIsDay;
      setState(() {
        _dayMenuOpen = false;
        _slotMenuOpen = false;
        _menuHighlight = null;
      });
      if (returnFocus) {
        (wasDay ? _dayTriggerFocus : _slotTriggerFocus).requestFocus();
      }
    }
  }

  /// 选中菜单第 [index] 项（1-based）并关闭菜单。
  void _selectMenuValue(int index) {
    setState(() {
      if (_menuIsDay) {
        _day = index;
      } else {
        _slot = index;
      }
    });
    _hideMenu();
  }

  /// 菜单面板内的键盘导航（S7）：ArrowUp/Down 移动高亮，
  /// Home/End 跳到首/末项，Enter 选中，Esc 关闭。
  KeyEventResult _onMenuKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final highlight = _menuHighlight;
    if (highlight == null) return KeyEventResult.ignored;
    final count = _menuIsDay ? ScheduleCalendar.weekdays.length : 6;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _hideMenu();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter) {
      _selectMenuValue(highlight);
      return KeyEventResult.handled;
    }
    int? next;
    if (key == LogicalKeyboardKey.arrowDown) {
      next = highlight < count ? highlight + 1 : count;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      next = highlight > 1 ? highlight - 1 : 1;
    } else if (key == LogicalKeyboardKey.home) {
      next = 1;
    } else if (key == LogicalKeyboardKey.end) {
      next = count;
    }
    if (next == null || next == highlight) return KeyEventResult.ignored;
    setState(() => _menuHighlight = next);
    // 高亮项滚进可视区。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollMenuToHighlight();
    });
    return KeyEventResult.handled;
  }

  /// 触发器上的键盘操作（S7）：ArrowUp/Down 打开菜单并聚焦已选项；
  /// Enter/Space 与点按等效（08 触发器是 button）。
  KeyEventResult _onTriggerKey(
    FocusNode node,
    KeyEvent event, {
    required bool isDay,
  }) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final open = isDay ? _dayMenuOpen : _slotMenuOpen;
    if (!open &&
        (key == LogicalKeyboardKey.arrowDown ||
            key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.space)) {
      _toggleMenu(isDay: isDay);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildMenuPanel({
    required bool isDay,
    required List<String> labels,
    required double maxHeight,
  }) {
    final tokens = context.protoTokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final value = isDay ? _day : _slot;
    return Focus(
      focusNode: _menuFocus,
      autofocus: true,
      onKeyEvent: _onMenuKey,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1D1D1D) : Colors.white,
          border: Border.all(color: tokens.scheduleMenuBorder),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: dark
                  ? const Color(0x1C000000)
                  : const Color(0x1C342B1B),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ListView(
            controller: _menuScroll,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              for (var i = 1; i <= labels.length; i++)
                _PickerOption(
                  label: labels[i - 1],
                  sub: isDay ? null : ScheduleCalendar.times[i - 1],
                  selected: value == i,
                  // 键盘高亮项与已选项同底色（08“聚焦已选项”的视觉）。
                  highlighted: _menuHighlight == i,
                  onTap: () => _selectMenuValue(i),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    return PopScope(
      canPop: !_saving,
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape) {
            if (_dayMenuOpen || _slotMenuOpen) {
              _hideMenu();
            } else if (!_saving) {
              Navigator.of(context).pop();
            }
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: maxHeight > 780 ? 780 : maxHeight,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              Expanded(
                // 滚动时关掉悬浮菜单（Overlay 不跟内容滚动；08 菜单是
                // 绝对定位、随字段一起滚动，关掉是最接近的标准行为）。
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is ScrollStartNotification &&
                        (_dayMenuOpen || _slotMenuOpen)) {
                      _hideMenu();
                    }
                    return false;
                  },
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 15, 18, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTitleField(),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 82,
                              child: _buildPicker(
                                label: '星期',
                                isDay: true,
                                open: _dayMenuOpen,
                                triggerKey: _dayTriggerKey,
                                onToggle: () => _toggleMenu(isDay: true),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              flex: 118,
                              child: _buildPicker(
                                label: '节次',
                                isDay: false,
                                open: _slotMenuOpen,
                                triggerKey: _slotTriggerKey,
                                onToggle: () => _toggleMenu(isDay: false),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          label: '地点',
                          meta: '选填',
                          controller: _locationCtrl,
                          hint: '填写地点',
                          maxLength: 60,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          label: '备注',
                          meta: '选填',
                          controller: _detailsCtrl,
                          hint: '补充说明',
                          maxLength: 200,
                          // 08 `.is-editor textarea{min-height:48px;height:48px}`。
                          fixedHeight: 48,
                        ),
                        const SizedBox(height: 14),
                        _buildWeeks(),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  fontFamily: ProtoTokens.fontFamily,
                                  fontSize: 12,
                                  color: tokens.scheduleEditorError,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final tokens = context.protoTokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 13),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF4C4C48)
                : const Color(0xFFEFEFED),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: tokens.scheduleEditorMarker,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            widget.initial == null ? '添加日程' : '编辑日程',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: tokens.scheduleEditorHeading,
              height: 1.3,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 44,
            height: 44,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed:
                  _saving ? null : () => Navigator.of(context).pop(),
              tooltip: '关闭',
              style: IconButton.styleFrom(
                backgroundColor: tokens.scheduleEditorCloseFill,
              ),
              icon: ProtoIcon(
                'close',
                size: 16,
                color: tokens.scheduleEditorCloseText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String label, {String? tag, Color? tagColor}) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: tokens.scheduleEditorLabel,
              height: 1.35,
            ),
          ),
          const Spacer(),
          if (tag != null)
            Text(
              tag,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 10,
                fontWeight: tag == '必填' ? FontWeight.w600 : FontWeight.w500,
                color: tagColor,
                height: 1.35,
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    final tokens = context.protoTokens;
    final border = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(9)),
      borderSide: BorderSide(color: tokens.scheduleEditorFieldBorder),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: ProtoTokens.fontFamily,
        fontSize: 16,
        color: tokens.scheduleEditorPlaceholder,
      ),
      filled: true,
      fillColor: tokens.scheduleEditorFieldFill,
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(9)),
        borderSide: BorderSide(color: tokens.scheduleEditorFocusBorder),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      counterText: '',
    );
  }

  Widget _buildTitleField() {
    final tokens = context.protoTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel(
          '日程标题',
          tag: '必填',
          tagColor: tokens.scheduleEditorRequired,
        ),
        // 08 单行字段 min-height 44；聚焦 `box-shadow:0 0 0 2px #f8e5c1`。
        _FocusRing(
          ringColor: tokens.scheduleEditorFocusRing,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            // 08 `showDialog` 聚焦第一个输入框（标题）。
            child: TextField(
              key: const Key('scheduleTitleField'),
              controller: _titleCtrl,
              enabled: !_saving,
              autofocus: true,
              maxLength: 40,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 16,
                color: tokens.scheduleEditorInputText,
                height: 1.35,
              ),
              decoration: _fieldDecoration('例如：班级会议'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required String meta,
    required TextEditingController controller,
    required String hint,
    required int maxLength,
    int? minLines,
    int? maxLines,
    // 固定高度（如备注 48px）：此时用 expands 填充，不用 min/maxLines。
    double? fixedHeight,
  }) {
    final tokens = context.protoTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fieldLabel(
          label,
          tag: meta,
          tagColor: tokens.scheduleEditorMeta,
        ),
        // 08 单行字段 min-height 44；聚焦 `box-shadow:0 0 0 2px #f8e5c1`。
        _FocusRing(
          ringColor: tokens.scheduleEditorFocusRing,
          child: fixedHeight != null
              ? SizedBox(
                  height: fixedHeight,
                  child: _editorTextField(
                    controller: controller,
                    hint: hint,
                    maxLength: maxLength,
                    expands: true,
                  ),
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: _editorTextField(
                    controller: controller,
                    hint: hint,
                    maxLength: maxLength,
                    minLines: minLines,
                    maxLines: maxLines ?? 1,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _editorTextField({
    required TextEditingController controller,
    required String hint,
    required int maxLength,
    int? minLines,
    int? maxLines,
    bool expands = false,
  }) {
    final tokens = context.protoTokens;
    return TextField(
      controller: controller,
      enabled: !_saving,
      maxLength: maxLength,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      minLines: minLines,
      maxLines: maxLines,
      expands: expands,
      textAlignVertical: expands
          ? TextAlignVertical.top
          : TextAlignVertical.center,
      style: TextStyle(
        fontFamily: ProtoTokens.fontFamily,
        fontSize: 16,
        color: tokens.scheduleEditorInputText,
        height: 1.35,
      ),
      decoration: _fieldDecoration(hint),
    );
  }

  Widget _buildPicker({
    required String label,
    required bool isDay,
    required bool open,
    required GlobalKey triggerKey,
    required VoidCallback onToggle,
  }) {
    final tokens = context.protoTokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final value = isDay ? _day : _slot;
    final labels = isDay
        ? ScheduleCalendar.weekdays
        : List.generate(6, (i) => ScheduleCalendar.periods(i + 1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: tokens.scheduleEditorLabel,
              height: 1.35,
            ),
          ),
        ),
        // 08 展开态：边框 #d5a253、白底 + `box-shadow:0 0 0 2px #f8ead4`
        //（聚焦圈只在浅色有规则，深色不画）。
        // S7：触发器可获焦，ArrowUp/Down 打开菜单、Enter/Space 等效点按。
        Focus(
          focusNode: isDay ? _dayTriggerFocus : _slotTriggerFocus,
          onKeyEvent: (node, event) => _onTriggerKey(node, event, isDay: isDay),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: open && !dark
                  ? const [
                      BoxShadow(
                        color: Color(0xFFF8EAD4),
                        blurRadius: 0,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Material(
              key: triggerKey,
              color: open
                  ? (dark ? const Color(0xFF1D1D1D) : Colors.white)
                  : tokens.scheduleEditorFieldFill,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _saving ? null : onToggle,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: open
                          ? (dark
                                ? const Color(0xFF7B6442)
                                : const Color(0xFFD5A253))
                          : tokens.scheduleEditorFieldBorder,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Text(
                              labels[value - 1],
                              style: TextStyle(
                                fontFamily: ProtoTokens.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: tokens.scheduleEditorInputText,
                              ),
                            ),
                            if (!isDay) ...[
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  ScheduleCalendar.times[value - 1],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: ProtoTokens.fontFamily,
                                    fontSize: 10,
                                    color: dark
                                        ? const Color(0xFFDADCDC)
                                        : const Color(0xFF5C6260),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Transform.rotate(
                        angle: open ? 3.14159 : 0,
                        child: ProtoIcon(
                          'chevronDown',
                          size: 14,
                          color: dark
                              ? const Color(0xFFCBCDCC)
                              : const Color(0xFF777C79),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // 菜单不在这里内联展开，改走 Overlay 悬浮层（见 _toggleMenu），
        // 不挤压下方布局。
      ],
    );
  }

  Widget _buildWeeks() {
    final tokens = context.protoTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              '教学周',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: tokens.scheduleEditorLabel,
                height: 1.35,
              ),
            ),
            const SizedBox(width: 4),
            for (final (preset, label) in [
              ('odd', '单周'),
              ('even', '双周'),
              ('all', '全选'),
            ])
              TextButton(
                onPressed: _saving ? null : () => _applyPreset(preset),
                style: TextButton.styleFrom(
                  minimumSize: const Size(28, 44),
                  // 左右内边距 2 → 8（08 用户验收；原型最终值是 2px）。
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: tokens.scheduleEditorPreset,
                  ),
                ),
              ),
            const Spacer(),
            Text(
              '已选 ${_weeks.length} 周',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: tokens.scheduleEditorCount,
              ),
            ),
            const SizedBox(width: 5),
            TextButton(
              onPressed: _saving ? null : () => _applyPreset('clear'),
              style: TextButton.styleFrom(
                minimumSize: const Size(28, 44),
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                '清空',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: tokens.scheduleEditorClear,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 1.5,
          children: [
            for (var w = 1; w <= widget.lastWeek; w++)
              _WeekChip(
                week: w,
                selected: _weeks.contains(w),
                onTap: _saving
                    ? null
                    : () => setState(() {
                        if (_weeks.contains(w)) {
                          _weeks.remove(w);
                        } else {
                          _weeks.add(w);
                        }
                        // 08：周 chip 点按后错误文案保留至下次提交，不清除。
                      }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFooter() {
    final tokens = context.protoTokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: dark ? const Color(0xFF4D4D47) : const Color(0xFFEDEDEA),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 10,
            child: SizedBox(
              height: 44,
              child: OutlinedButton(
                onPressed:
                    _saving ? null : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  backgroundColor: dark
                      ? const Color(0xFF1D1D1D)
                      : Colors.white,
                  foregroundColor: tokens.scheduleEditorCancelText,
                  side: BorderSide(color: tokens.scheduleEditorCancelBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontFamily: ProtoTokens.fontFamily,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('取消'),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            flex: 16,
            child: SizedBox(
              height: 44,
              child: OutlinedButton(
                key: const Key('scheduleSaveButton'),
                onPressed: _saving ? null : _save,
                style: OutlinedButton.styleFrom(
                  backgroundColor: tokens.scheduleEditorSave,
                  foregroundColor: Colors.white,
                  side: BorderSide(color: tokens.scheduleEditorSaveBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontFamily: ProtoTokens.fontFamily,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(_saving ? '保存中…' : '保存日程'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.label,
    required this.sub,
    required this.selected,
    required this.highlighted,
    required this.onTap,
  });
  final String label;
  final String? sub;
  final bool selected;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Material(
      color: selected || highlighted
          ? tokens.scheduleMenuSelectedFill
          : Colors.transparent,
      borderRadius: BorderRadius.circular(7),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: selected
                      ? tokens.scheduleMenuSelectedText
                      : tokens.scheduleMenuOption,
                ),
              ),
              if (sub != null) ...[
                const SizedBox(width: 5),
                // 菜单面板窄（跟触发器同宽）：测试字体/大字号下时间串会超宽，
                // 收进 Flexible 省略而不是溢出；1.0 倍 Noto 下本来就放得下。
                Flexible(
                  child: Text(
                    sub!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 10,
                      color: tokens.scheduleMenuSmall,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              if (selected)
                ProtoIcon(
                  'checkBold',
                  size: 13,
                  color: tokens.scheduleMenuCheck,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekChip extends StatelessWidget {
  const _WeekChip({
    required this.week,
    required this.selected,
    required this.onTap,
  });
  final int week;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? tokens.scheduleEditorWeekCheckedFill
          : (dark ? const Color(0xFF1D1D1D) : Colors.white),
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: selected
                  ? tokens.scheduleEditorWeekCheckedBorder
                  : tokens.scheduleEditorWeekBorder,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected)
                ProtoIcon(
                  'checkBold',
                  size: 12,
                  color: tokens.scheduleEditorWeekCheckedText,
                ),
              if (selected) const SizedBox(width: 2),
              Text(
                '$week',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? tokens.scheduleEditorWeekCheckedText
                      : tokens.scheduleEditorWeekText,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 输入聚焦外圈：08 `input:focus{box-shadow:0 0 0 2px #f8e5c1}`。
/// 08 无深色聚焦圈规则，深色不画。
class _FocusRing extends StatefulWidget {
  const _FocusRing({required this.child, required this.ringColor});
  final Widget child;
  final Color ringColor;

  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing> {
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final show = _focused && !dark;
    return Focus(
      onFocusChange: (value) => setState(() => _focused = value),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          boxShadow: show
              ? [
                  BoxShadow(
                    color: widget.ringColor,
                    blurRadius: 0,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: widget.child,
      ),
    );
  }
}
