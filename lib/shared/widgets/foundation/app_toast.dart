// 原型 Toast（08 `pages/app_shell.dart` + `domain/preview_state.dart` 1:1）。
//
// 原型行为：深色圆角条，底部居中，位于底部导航（81px）之上（bottom: 92），
// 2.4 秒自动消失；新 Toast 到达时替换旧的并重置计时。
// 有操作按钮的消息仍走 SnackBar（草案 G2 注记），Toast 只用于纯提示。

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';

/// Toast 自动消失时长（原型 2400ms）。
const Duration kAppToastDuration = Duration(milliseconds: 2400);

/// Toast 距底部的距离（原型 `.toast{bottom:92px}`，底部导航 81px 之上）。
const double kAppToastBottom = 92;

/// Toast 视觉（原型 `.toast`）：深色圆角条，白字 12px。
///
/// 计时器由本 widget 的 State 持有（initState 启动、dispose 取消）：
/// 树被 dispose 时计时器随之取消，不会在测试结束时留下待触发的 Timer。
class AppToast extends StatefulWidget {
  const AppToast({super.key, required this.message, this.onDismissed});

  final String message;

  /// 计时到自动消失时调用（由 [showAppToast] 传 [hideAppToast]）。
  final VoidCallback? onDismissed;

  @override
  State<AppToast> createState() => _AppToastState();
}

class _AppToastState extends State<AppToast> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(kAppToastDuration, () => widget.onDismissed?.call());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Semantics(
      liveRegion: true,
      label: widget.message,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: tokens.toastFill,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            widget.message,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              color: tokens.toastText,
            ),
          ),
        ),
      ),
    );
  }
}

OverlayEntry? _currentEntry;

/// 显示一条原型 Toast。同一时刻只显示一条；重复调用替换文案并重置计时。
/// 须在 MaterialApp 内调用（无 Overlay 时静默不显示）。
void showAppToast(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  hideAppToast();
  _currentEntry = OverlayEntry(
    builder: (context) => Positioned(
      left: 0,
      right: 0,
      bottom: kAppToastBottom,
      child: IgnorePointer(
        child: Center(
          child: AppToast(message: message, onDismissed: hideAppToast),
        ),
      ),
    ),
  );
  overlay.insert(_currentEntry!);
}

/// 立即收起当前 Toast（无 Toast 时为空操作）。
void hideAppToast() {
  _currentEntry?.remove();
  _currentEntry = null;
}

/// 仅供测试：清掉残留的 Toast 与计时器。
@visibleForTesting
void debugResetAppToast() => hideAppToast();
