// 外观设置 sheet（阶段三批 2 按 08 `settings_page.dart` 的
// `_showAppearanceSheet` 重建：18px 顶圆角、标题 + 副标题 + 右上关闭、
// 58px 选项行 + 34px 图标底 + 单选圆点）。
//
// 行为不变：点选项保存主题模式后关闭；保存失败给 SnackBar。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/escape_pop.dart';
import '../../../../shared/widgets/foundation/app_toast.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../providers/settings_provider.dart';

class ThemeModeSheet extends ConsumerStatefulWidget {
  const ThemeModeSheet({super.key});
  @override
  ConsumerState<ThemeModeSheet> createState() => _ThemeModeSheetState();
}

class _ThemeModeSheetState extends ConsumerState<ThemeModeSheet> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final settings = ref.watch(settingsProvider);
    final selected = settings.asData?.value ?? ThemeMode.system;
    const options = [
      (ThemeMode.system, 'system', '跟随系统'),
      (ThemeMode.light, 'sun', '浅色模式'),
      (ThemeMode.dark, 'moon', '深色模式'),
    ];
    return EscapePop(
      child: Container(
        decoration: BoxDecoration(
          color: tokens.settingsModalFill,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        padding: EdgeInsets.fromLTRB(
          22,
          21,
          22,
          25 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 原型 `showAppearance`：`.s-dialog-header` = 标题块 + 右上
            // `.s-dialog-close`（30×30、margin -4px -6px 0 0）。
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '外观设置',
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 24 / 16,
                          color: tokens.settingsModalInk,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          // 副标题不沿用原型的「切换整个原型的显示方式」：
                          // 正式项目不是原型，文案按真机 App 写（用户 2026-11-21 定）。
                          '选择适合当前环境的显示方式',
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 11,
                            height: 1.5,
                            color: tokens.settingsModalMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 15),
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
            ),
            Container(
              margin: const EdgeInsets.only(top: 17),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: tokens.settingsModalLine),
                ),
              ),
              child: Column(
                children: options.map((option) {
                  final isSelected = selected == option.$1;
                  return InkWell(
                    onTap: _saving || settings.isLoading
                        ? null
                        : () => _select(option.$1),
                    child: Container(
                      height: 58,
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: tokens.settingsModalLine),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: tokens.settingsModalIconBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: ProtoIcon(
                              option.$2,
                              size: 18,
                              color: tokens.settingsModalAccent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              option.$3,
                              style: TextStyle(
                                fontFamily: ProtoTokens.fontFamily,
                                fontSize: 13,
                                color: tokens.settingsModalInk,
                              ),
                            ),
                          ),
                          Container(
                            width: 17,
                            height: 17,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? tokens.settingsRadioSelected
                                    : tokens.settingsRadioBorder,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: isSelected
                                ? Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: tokens.settingsRadioSelected,
                                    ),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _select(ThemeMode mode) async {
    setState(() => _saving = true);
    try {
      await ref.read(settingsProvider.notifier).setThemeMode(mode);
      if (!mounted) return;
      showAppToast(context, '外观已切换');
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('无法保存外观设置，请重试。')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
