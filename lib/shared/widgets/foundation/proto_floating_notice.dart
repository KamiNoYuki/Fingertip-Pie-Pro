// 浮动提示卡片（通用组件）。
//
// 08 原型 `.dt-pre-notice` 同款：help 图标 + 文案 + 右上角关闭按钮，
// 圆角 10、min-height 44、200ms 淡入淡出；点关闭先淡出，动画结束
// 后经 [onHidden] 通知调用方卸载。
//
// 详情页预报名提示与预报名队列页提示原本是两份手写实现（结构、阴影、
// 圆角、淡入淡出完全相同，字号/间距有 0.5~1px 的漂移，token 两套
// 同值）；2026-11-20 用户指出两者实质是同一通用组件，抽成这一个
// 公共组件。两处调用方只保留各自的
// 可见状态机（何时出现、点关闭后的行为），卡片本身全部走这里，
// 取值统一按原型：字号 11/行高 1.5、图标与文案间距 9。
//
// 卡片外不画任何背景：圆角卡片本身是唯一有填充的部分，卡片以外
// 是透明的（露出页面背景）；圆角由 BoxDecoration 裁剪，角外不留色块。
//
// [onClose] 为空时不画关闭按钮（卡片不可关闭）：用于展示持久状态
// 或实时进度（如详情页脚的已配置草稿 summary、提交进度
// progressLabel，用户 2026-11-21 定收进本组件）——这类信息不是
// 「看一次就够的说明」，关掉就丢了且无处找回，故不设关闭入口。
import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';
import '../proto_icon.dart';

class ProtoFloatingNotice extends StatelessWidget {
  const ProtoFloatingNotice({
    super.key,
    required this.text,
    required this.visible,
    this.onClose,
    this.onHidden,
  });

  /// 卡片文案（调用方按状态传入，如预报名提示或队列提示）。
  final String text;

  /// true 淡入显示，false 淡出（淡出结束经 [onHidden] 通知卸载）。
  final bool visible;

  /// 点右上角 ×：调用方把 [visible] 置 false，走淡出流程。
  /// 为空时不画关闭按钮，卡片不可关闭（用于持久状态/实时进度）。
  final VoidCallback? onClose;

  /// 淡出动画结束时调用（淡入结束不调用）；调用方在此把提示标记为已关闭。
  final VoidCallback? onHidden;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final dismissible = onClose != null;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        onEnd: () {
          if (!visible) onHidden?.call();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.detailPreNoticeFill,
                      border: Border.all(color: tokens.detailPreNoticeBorder),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x174A341B),
                          blurRadius: 18,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                heightFactor: 1,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12, 7, dismissible ? 7 : 12, 7),
                  child: Row(
                    children: [
                      IgnorePointer(
                        child: ProtoIcon(
                          'help',
                          size: 17,
                          color: tokens.detailPreNoticeIcon,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: IgnorePointer(
                          child: Text(
                            text,
                            style: TextStyle(
                              fontFamily: ProtoTokens.fontFamily,
                              fontSize: 11,
                              height: 1.5,
                              letterSpacing: 0.01 * 11,
                              color: tokens.detailPreNoticeText,
                            ),
                          ),
                        ),
                      ),
                      if (dismissible)
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: IconButton(
                            onPressed: onClose,
                            icon: const ProtoIcon('close', size: 15),
                            color: tokens.detailPreNoticeClose,
                            padding: EdgeInsets.zero,
                            tooltip: '关闭提示',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
