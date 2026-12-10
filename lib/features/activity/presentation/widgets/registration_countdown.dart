import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';

enum RegistrationCountdownPhase { beforeRegistration, registering, endingSoon }

class RegistrationCountdown extends StatelessWidget {
  const RegistrationCountdown({
    super.key,
    required this.target,
    required this.phase,
    this.foregroundColor,
    this.backgroundColor,
    this.compact = false,
    this.plain = false,
    this.now = DateTime.now,
  });

  final DateTime target;
  final RegistrationCountdownPhase phase;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final bool compact;

  /// 08 详情倒计时行：无徽章底色，clock 14 + 11px w600 文本
  ///（「X后开放报名」/「距报名结束剩余 X」/「报名即将截止 X」）。
  final bool plain;
  final DateTime Function() now;

  static const _second = Duration.microsecondsPerSecond;
  static const _secondsDisplayLimit = 10 * Duration.secondsPerMinute;

  static int _wholeSeconds(Duration remaining) =>
      (remaining.inMicroseconds + _second - 1) ~/ _second;

  static String formatDuration(Duration duration) {
    final seconds = _wholeSeconds(duration).clamp(0, 1 << 31);
    if (seconds >= Duration.secondsPerDay) {
      final days = seconds ~/ Duration.secondsPerDay;
      final hours =
          (seconds % Duration.secondsPerDay) ~/ Duration.secondsPerHour;
      return '$days天$hours小时';
    }
    if (seconds >= Duration.secondsPerHour) {
      final hours = seconds ~/ Duration.secondsPerHour;
      final minutes =
          (seconds % Duration.secondsPerHour) ~/ Duration.secondsPerMinute;
      return '$hours小时$minutes分钟';
    }
    if (seconds > _secondsDisplayLimit) {
      return '${seconds ~/ Duration.secondsPerMinute}分钟';
    }
    final minutes = seconds ~/ Duration.secondsPerMinute;
    return '$minutes分${(seconds % Duration.secondsPerMinute).toString().padLeft(2, '0')}秒';
  }

  /// Time until the formatted label changes, including the final expiry.
  static Duration untilNextLabel(Duration remaining) {
    final seconds = _wholeSeconds(remaining);
    final int next;
    if (seconds >= Duration.secondsPerDay) {
      next = seconds - seconds % Duration.secondsPerHour - 1;
    } else if (seconds > _secondsDisplayLimit) {
      next = (seconds - seconds % Duration.secondsPerMinute - 1).clamp(
        _secondsDisplayLimit,
        seconds,
      );
    } else {
      next = seconds - 1;
    }
    return remaining - Duration(seconds: next);
  }

  @override
  Widget build(BuildContext context) =>
      RegistrationCountdownClock.withRemaining(
        context,
        target: target,
        now: now,
        compactOpening:
            compact && phase == RegistrationCountdownPhase.beforeRegistration,
        builder: _buildRemaining,
      );

  Widget _buildRemaining(BuildContext context, Duration remaining) {
    if (remaining <= Duration.zero) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    final prefix = switch (phase) {
      RegistrationCountdownPhase.beforeRegistration => '距报名开启剩余',
      RegistrationCountdownPhase.registering => '距报名结束剩余',
      RegistrationCountdownPhase.endingSoon => '报名即将截止',
    };
    final foreground = foregroundColor ?? colors.registrationStartingSoon;
    if (plain) {
      final text = switch (phase) {
        RegistrationCountdownPhase.beforeRegistration =>
          '${formatDuration(remaining)}后开放报名',
        RegistrationCountdownPhase.registering =>
          '距报名结束剩余 ${formatDuration(remaining)}',
        RegistrationCountdownPhase.endingSoon =>
          '报名即将截止 ${formatDuration(remaining)}',
      };
      return Row(
        children: [
          ProtoIcon('clock', size: 14, color: foreground),
          const SizedBox(width: 6),
          // The duration text can be long (e.g. a 2099 opening) and the
          // row is single-line: scale it down instead of overflowing when
          // the text scale is large. At normal widths nothing scales.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                text,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (compact) {
      final opening = phase == RegistrationCountdownPhase.beforeRegistration;
      final suffix = opening ? '后可报名' : '后截止';
      return AppText(
        '${opening ? _formatOpeningDuration(remaining) : formatDuration(remaining)}$suffix',
        style: AppTextStyle.bodySmall,
        color: foreground,
      );
    }
    return AppBadge(
      label: '$prefix ${formatDuration(remaining)}',
      variant: AppBadgeVariant.hint,
      icon: Icons.schedule_rounded,
      foregroundColor: foreground,
      backgroundColor: backgroundColor ?? foreground.withValues(alpha: .12),
    );
  }

  static ({Duration duration, String label}) _openingUnit(Duration remaining) {
    if (remaining >= const Duration(days: 1)) {
      return (duration: const Duration(days: 1), label: '天');
    }
    if (remaining >= const Duration(hours: 1)) {
      return (duration: const Duration(hours: 1), label: '小时');
    }
    if (remaining >= const Duration(minutes: 1)) {
      return (duration: const Duration(minutes: 1), label: '分');
    }
    return (duration: const Duration(seconds: 1), label: '秒');
  }

  static String _formatOpeningDuration(Duration remaining) {
    final unit = _openingUnit(remaining);
    final count = remaining.inMicroseconds ~/ unit.duration.inMicroseconds;
    return '${count == 0 ? 1 : count}${unit.label}';
  }
}

/// Supplies one absolute countdown to all consumers for the same target.
class RegistrationCountdownClock extends StatefulWidget {
  const RegistrationCountdownClock({
    super.key,
    required this.target,
    required this.now,
    required this.child,
    this.compactOpening = false,
    this.onElapsed,
  });

  final DateTime? target;
  final DateTime Function() now;
  final Widget child;
  final bool compactOpening;
  final VoidCallback? onElapsed;

  static Widget withRemaining(
    BuildContext context, {
    required DateTime? target,
    required DateTime Function() now,
    required Widget Function(BuildContext, Duration) builder,
    bool compactOpening = false,
  }) {
    final inherited = context
        .getInheritedWidgetOfExactType<_CountdownReading>();
    if (inherited != null) {
      if (target == null) return builder(context, Duration.zero);
      if (inherited.target?.isAtSameMomentAs(target) == true &&
          inherited.compactOpening == compactOpening) {
        context.dependOnInheritedWidgetOfExactType<_CountdownReading>();
        return builder(context, inherited.remaining);
      }
    }
    return RegistrationCountdownClock(
      target: target,
      now: now,
      compactOpening: compactOpening,
      child: Builder(
        builder: (context) => builder(
          context,
          context
              .dependOnInheritedWidgetOfExactType<_CountdownReading>()!
              .remaining,
        ),
      ),
    );
  }

  @override
  State<RegistrationCountdownClock> createState() =>
      _RegistrationCountdownClockState();
}

class _RegistrationCountdownClockState extends State<RegistrationCountdownClock>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _timer?.cancel();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final target = widget.target;
    final remaining = target?.difference(widget.now()) ?? Duration.zero;
    if (target != null &&
        remaining > Duration.zero &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        TickerMode.valuesOf(context).enabled) {
      final interval = widget.compactOpening
          ? Duration(
              microseconds:
                  remaining.inMicroseconds %
                      RegistrationCountdown._openingUnit(remaining)
                          .duration
                          .inMicroseconds +
                  1,
            )
          : RegistrationCountdown.untilNextLabel(remaining);
      _timer = Timer(remaining < interval ? remaining : interval, () {
        final onElapsed = widget.onElapsed;
        if (onElapsed != null && !widget.now().isBefore(target)) onElapsed();
        setState(() {});
      });
    }
    return _CountdownReading(
      target: target,
      compactOpening: widget.compactOpening,
      remaining: remaining,
      child: widget.child,
    );
  }
}

class _CountdownReading extends InheritedWidget {
  const _CountdownReading({
    required this.target,
    required this.compactOpening,
    required this.remaining,
    required super.child,
  });

  final DateTime? target;
  final bool compactOpening;
  final Duration remaining;

  @override
  bool updateShouldNotify(_CountdownReading oldWidget) =>
      target != oldWidget.target ||
      compactOpening != oldWidget.compactOpening ||
      remaining != oldWidget.remaining;
}
