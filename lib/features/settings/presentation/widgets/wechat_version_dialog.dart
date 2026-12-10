// 微信版本弹窗（阶段三批 2 按 08 `settings_page.dart` 的
// `_showVersionDialog` 重建：08 弹窗容器 + 标题行 + 43px 字段 +
// 内联错误 + 底部按钮组）。
//
// 行为不变：版本号只接受「数字和点」；保存失败显示「保存失败，请重试。」；
// 保存进行中不可退出（PopScope）。标题按 08 去「模拟」改为「微信版本」。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/device/wechat_version_preference.dart';
import '../../../../shared/widgets/escape_pop.dart';
import '../providers/settings_provider.dart';
import 'settings_dialog.dart';

class WechatVersionDialog extends ConsumerStatefulWidget {
  const WechatVersionDialog({super.key, required this.initialVersion});
  final String initialVersion;

  @override
  ConsumerState<WechatVersionDialog> createState() =>
      _WechatVersionDialogState();
}

class _WechatVersionDialogState extends ConsumerState<WechatVersionDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialVersion,
  );
  bool _saving = false;
  bool _showError = false;
  String? _saveError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final value = _controller.text.trim();
    if (!WechatVersionPreference.isValid(value)) {
      setState(() => _showError = true);
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setWechatVersion(_controller.text);
      if (!mounted) return;
      ref.invalidate(wechatVersionProvider);
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _saveError = '保存失败，请重试。');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        insetPadding: const EdgeInsets.all(22),
        backgroundColor: Colors.transparent,
        elevation: 0,
        // 原型全局 keydown：modal 打开时 Esc 关闭。
        child: EscapePop(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 344),
            decoration: BoxDecoration(
              color: tokens.settingsModalFill,
              border: Border.all(color: tokens.settingsDialogBorder),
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
            child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                settingsDialogHeader(context, '微信版本'),
                Padding(
                  padding: const EdgeInsets.only(top: 11, bottom: 18),
                  child: Text(
                    '用于活动服务请求中的设备信息。',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 11,
                      height: 1.5,
                      color: tokens.settingsModalMuted,
                    ),
                  ),
                ),
                Text(
                  '微信版本号',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.settingsModalInk,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 43,
                  child: TextField(
                    key: const Key('wechatVersionField'),
                    controller: _controller,
                    enabled: !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    maxLength: 40,
                    onChanged: (_) {
                      if (_showError) setState(() => _showError = false);
                    },
                    onSubmitted: (_) => _save(),
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 14,
                      color: tokens.settingsModalInk,
                    ),
                    decoration: InputDecoration(
                      hintText: '例如 8.0.80',
                      hintStyle: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 14,
                        color: tokens.settingsModalMuted,
                      ),
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: BorderSide(
                          color: tokens.settingsModalLine,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: const BorderSide(
                          color: Color(0xFFD89135),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_showError)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      '请输入由数字和点组成的版本号，例如 8.0.80',
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 11,
                        color: tokens.settingsDestructiveTitle,
                      ),
                    ),
                  ),
                if (_saveError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      _saveError!,
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 11,
                        color: tokens.settingsDestructiveTitle,
                      ),
                    ),
                  ),
                settingsDialogActions(
                  context,
                  secondaryLabel: '取消',
                  onSecondary: _saving
                      ? null
                      : () => Navigator.of(context).pop(),
                  primaryLabel: _saving ? '保存中…' : '保存',
                  primaryColor: tokens.settingsPrimary,
                  primaryKey: const Key('saveWechatVersion'),
                  topMargin: 18,
                  onPrimary: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
