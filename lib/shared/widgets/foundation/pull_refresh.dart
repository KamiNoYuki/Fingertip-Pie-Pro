// 下拉刷新沿用 08-原型重构预览的圆环、提示文字与状态样式。
//
// 列表在顶部时，提示区带阻力拉伸，最大高度为 96dp。向上回拖时
// 随指针位移收拢，松手后从当前高度弹回。高度达到 60dp 时，
// 松手触发刷新，刷新期间显示“正在刷新”，完成后回位。
// 圆环是原型 `.pull-ring`：20×20、r=9 的圆，进度用
// strokeDashoffset = 56.55 × (1 − 距离/60) 表现（56.55 = 2π×9）。
// 触屏与鼠标用同一阈值与样式；空闲时提示区高度为 0、完全隐藏。
//
// 实现：直接跟踪指针位移（原型同款做法），不用 OverscrollNotification
// 累计——Flutter 的 Scrollable 默认只接受触屏类拖动（mouse 不在
// ScrollBehavior.dragDevices 里），鼠标拖动根本不会产生越界通知，
// 因此触屏和鼠标都按指针位移更新。纵向列表在下拉手势期间
// 保持在顶部，回拖的位移用于收拢提示区。
// 不要用 Flutter 自带 RefreshIndicator（金色圆圈样式与原型不符）。

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/proto_tokens.dart';

const double _kTriggerHeight = 60;
const double _kMaxHintHeight = 96;
const double _kRefreshingHeight = 48;
// 临界阻尼让提示回弹至目标高度，不越过刷新位或空闲位。
const _kHintSpring = SpringDescription(mass: 1, stiffness: 625, damping: 50);
const _kHintSpringTolerance = Tolerance(distance: 0.5, velocity: 10);

class AppPullRefresh extends StatefulWidget {
  const AppPullRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  /// 可滚动 child（ListView / CustomScrollView）。
  final Widget child;

  /// 提示区高度达到刷新阈值且松手时触发，Future 完成后提示收起。
  final Future<void> Function() onRefresh;

  @override
  State<AppPullRefresh> createState() => _AppPullRefreshState();
}

class _AppPullRefreshState extends State<AppPullRefresh>
    with TickerProviderStateMixin {
  bool _active = false;
  bool _refreshing = false;
  bool _atTop = true;
  int? _pointerId;
  double _startDy = 0;
  double _startDx = 0;
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  late final _hintHeight = AnimationController(
    vsync: this,
    upperBound: _kMaxHintHeight,
  );

  @override
  void dispose() {
    _spin.dispose();
    _hintHeight.dispose();
    super.dispose();
  }

  /// 只跟踪列表是否在顶部（depth 0 的外层可滚动组件）。
  bool _handleNotification(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || metrics.axis != Axis.vertical) return false;
    final atTop = metrics.pixels <= metrics.minScrollExtent + 1;
    if (atTop != _atTop) {
      _atTop = atTop;
      if (!atTop && _active) _cancelPull();
    }
    return false;
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_refreshing || _pointerId != null || !_atTop) return;
    // 鼠标只认左键按下；触屏/触控笔直接认。
    if (event.kind == PointerDeviceKind.mouse &&
        (event.buttons & kPrimaryMouseButton) == 0) {
      return;
    }
    _pointerId = event.pointer;
    _startDy = event.position.dy;
    _startDx = event.position.dx;
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_pointerId != event.pointer) return;
    // 鼠标松开后不再跟踪（原型 pointermove 里 `!(e.buttons&1)` 即丢弃）。
    if (event.kind == PointerDeviceKind.mouse &&
        (event.buttons & kPrimaryMouseButton) == 0) {
      _cancelPull();
      return;
    }
    if (_active) {
      _moveHint(event.delta.dy);
      return;
    }
    final dy = event.position.dy - _startDy;
    final dx = event.position.dx - _startDx;
    // 原型：横向滑动大于纵向（且 >12px）时取消；<4px 未激活。
    if (dy <= 0 || dx.abs() > math.max(12, dy)) {
      _cancelPull();
      return;
    }
    if (dy < 4) return;
    _active = true;
    _moveHint(dy);
  }

  void _moveHint(double delta) {
    final height = _hintHeight.value;
    // 向下越接近最大高度，每一段拖动带来的拉伸越少。
    // 向上直接收回位移，长距离下拉也可以立即开始收拢。
    final movement = delta > 0
        ? (_kMaxHintHeight - height) * (1 - math.exp(-delta / _kMaxHintHeight))
        : delta;
    _hintHeight.value = height + movement;
  }

  TickerFuture _springHintTo(double height) {
    if (_hintHeight.value == height ||
        MediaQuery.disableAnimationsOf(context)) {
      _hintHeight.value = height;
      return TickerFuture.complete();
    }
    return _hintHeight.animateWith(
      ScrollSpringSimulation(
        _kHintSpring,
        _hintHeight.value,
        height,
        0,
        tolerance: _kHintSpringTolerance,
      ),
    );
  }

  void _onPointerUp(PointerUpEvent event) {
    if (_pointerId != event.pointer) return;
    // 让 Scrollable 先结束同一个手势，避免回拖速度带动列表惯性滚动。
    scheduleMicrotask(() {
      if (!mounted || _pointerId != event.pointer) return;
      if (_active && _hintHeight.value >= _kTriggerHeight) {
        _pointerId = null;
        _active = false;
        _startRefresh();
      } else {
        _cancelPull();
      }
    });
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (_pointerId == event.pointer) _cancelPull();
  }

  void _cancelPull() {
    _pointerId = null;
    if (!_active) return;
    _active = false;
    _springHintTo(0);
  }

  Future<void> _startRefresh() async {
    setState(() => _refreshing = true);
    _spin.repeat();
    _springHintTo(_kRefreshingHeight);
    try {
      await widget.onRefresh();
    } finally {
      // 刷新未完成时离页，State 已 dispose：_spin 随之 dispose，
      // 再调 stop()/reset() 会抛错（_ticker 已空）。mounted 为 false
      // 时直接跳过（无界面可更新）。
      if (mounted) {
        _spin.stop();
        _spin.reset();
        _springHintTo(0).whenCompleteOrCancel(() {
          if (mounted) setState(() => _refreshing = false);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final scrollBehavior = ScrollConfiguration.of(context);
    final scrollable = NotificationListener<ScrollNotification>(
      onNotification: _handleNotification,
      child: ScrollConfiguration(
        behavior: scrollBehavior.copyWith(
          physics: _PullRefreshScrollPhysics(
            isPulling: () => _active,
            parent: scrollBehavior.getScrollPhysics(context),
          ),
        ),
        child: widget.child,
      ),
    );
    final indicator = AnimatedBuilder(
      animation: _hintHeight,
      builder: (context, child) {
        final height = _hintHeight.value;
        if (height <= 0) return const SizedBox.shrink();
        final progress = _refreshing
            ? 1.0
            : (height / _kTriggerHeight).clamp(0.0, 1.0);
        final ready = progress >= 1;
        final label = _refreshing
            ? '正在刷新'
            : ready
            ? '松开刷新'
            : '下拉刷新';
        final content = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PullRing(progress: progress, spinning: _refreshing, spin: _spin),
            const SizedBox(width: AppSpacing.space2),
            Text(
              label,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                color: ready ? tokens.pullReady : tokens.pullText,
              ),
            ),
          ],
        );
        return SizedBox(
          height: height,
          child: ClipRect(
            child: OverflowBox(
              minWidth: 0,
              minHeight: 0,
              maxHeight: double.infinity,
              child: content,
            ),
          ),
        );
      },
    );
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: Column(
        children: [
          indicator,
          Expanded(child: scrollable),
        ],
      ),
    );
  }
}

class _PullRefreshScrollPhysics extends ScrollPhysics {
  const _PullRefreshScrollPhysics({required this.isPulling, super.parent});

  final bool Function() isPulling;

  @override
  _PullRefreshScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _PullRefreshScrollPhysics(
        isPulling: isPulling,
        parent: buildParent(ancestor),
      );

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (position.axis == Axis.vertical && isPulling()) return 0;
    return super.applyPhysicsToUserOffset(position, offset);
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.axis == Axis.vertical && isPulling()) return null;
    return super.createBallisticSimulation(position, velocity);
  }
}

/// 原型 `.pull-ring`：20×20、r=9 的圆环，进度弧从顶部起顺时针画。
class _PullRing extends StatelessWidget {
  const _PullRing({
    required this.progress,
    required this.spinning,
    required this.spin,
  });

  final double progress;
  final bool spinning;
  final Animation<double> spin;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    Widget ring = CustomPaint(
      size: const Size(20, 20),
      painter: _PullRingPainter(
        progress: progress,
        track: tokens.pullTrack,
        color: tokens.pullProgress,
      ),
    );
    if (spinning) {
      ring = RotationTransition(turns: spin, child: ring);
    }
    return SizedBox(width: 20, height: 20, child: ring);
  }
}

class _PullRingPainter extends CustomPainter {
  const _PullRingPainter({
    required this.progress,
    required this.track,
    required this.color,
  });

  final double progress;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 原型 viewBox 24、圆心 (12,12)、r=9、stroke-width 2；
    // 画布 20×20 时按 20/24 缩放，线宽 2×20/24 ≈ 1.67。
    final scale = size.width / 24;
    final center = Offset(12 * scale, 12 * scale);
    final radius = 9 * scale;
    final width = 2 * scale;
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = track;
    canvas.drawCircle(center, radius, trackPaint);
    if (progress <= 0) return;
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;
    // 原型圆环 rotate(-90deg)：弧从顶部起，与 dashoffset 表现一致。
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PullRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.track != track ||
        oldDelegate.color != color;
  }
}
