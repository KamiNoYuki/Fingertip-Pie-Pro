// 登录页雾光层（阶段三批 2 自 08 `lib/pages/login_page.dart` 1:1 移植）。
//
// 三团径向渐变色块，统一 22s alternate 动画（无负延迟，三团同步出发；
// 52% 处收拢重叠）；雾层本身带 145° 底色渐变；纯 Flutter 径向渐变
// （CustomPainter 画 farthest-corner 椭圆渐变）+ ImageFiltered blur
// （sigma 19 ≈ CSS blur(38px) 的一半），禁止用图片；每团雾光各自
// AnimationController，AnimatedBuilder 只包雾光层；减弱动效时三团
// 静止在初始相位。

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class _MistKey {
  const _MistKey(this.t, this.dx, this.dy, this.scale);

  /// 关键帧位置（0..1）。
  final double t;

  /// translate3d 相对色块自身尺寸的百分比。
  final double dx;
  final double dy;
  final double scale;
}

class _MistSample {
  const _MistSample(this.dx, this.dy, this.scale);

  final double dx;
  final double dy;
  final double scale;
}

_MistSample _sampleMist(double t, List<_MistKey> keys) {
  for (var i = 0; i < keys.length - 1; i++) {
    final a = keys[i];
    final b = keys[i + 1];
    if (t <= b.t) {
      final local = ((t - a.t) / (b.t - a.t)).clamp(0.0, 1.0);
      final e = Curves.easeInOut.transform(local);
      return _MistSample(
        ui.lerpDouble(a.dx, b.dx, e)!,
        ui.lerpDouble(a.dy, b.dy, e)!,
        ui.lerpDouble(a.scale, b.scale, e)!,
      );
    }
  }
  final last = keys.last;
  return _MistSample(last.dx, last.dy, last.scale);
}

/// 一团雾光：纯 Flutter 径向渐变 + blur（原型 `.login-mist span`），
/// 禁止用图片。色值与原型 `radial-gradient(ellipse, …)` 逐值一致；
/// transparent 止点用同色零透明度，避免向黑插值出现灰边。
class _MistBlob {
  const _MistBlob({
    required this.colors,
    required this.stops,
    required this.left,
    required this.top,
    required this.widthFactor,
    required this.heightFactor,
    required this.durationSeconds,
    required this.keys,
  });

  /// 径向渐变色（首色 → 中间色 → transparent；1、2 号团四段，3 号团三段）。
  final List<Color> colors;

  /// 与 colors 对应的止点。
  final List<double> stops;

  /// 相对登录滚动区的 left/top（原型 left/right/bottom 百分比已换算）。
  final double left;
  final double top;

  /// 相对登录滚动区的宽高（原型 width/height 百分比；三团各不相同）。
  final double widthFactor;
  final double heightFactor;
  final int durationSeconds;
  final List<_MistKey> keys;
}

/// `.login-mist` 自身底色（新版原型新增的 145° 线性渐变）。
const _mistBaseLight = <Color>[
  Color(0xFFE7DFD9),
  Color(0xFFF7E6D5),
  Color(0xFFE4DDD8),
];
const _mistBaseDark = <Color>[
  Color(0xFF292420),
  Color(0xFF332A25),
  Color(0xFF201E1C),
];

const _mistBlobs = <_MistBlob>[
  // 第 1 团：width 160%、height 82%；right -71% → left 11%，top -10%。
  _MistBlob(
    colors: [
      Color(0xEBFFCF5C),
      Color(0xA8FFDB85),
      Color(0x47FFE5B0),
      Color(0x00FFE5B0),
    ],
    stops: [0.0, 0.38, 0.59, 0.76],
    left: 0.11,
    top: -0.10,
    widthFactor: 1.60,
    heightFactor: 0.82,
    durationSeconds: 22,
    keys: [
      _MistKey(0.00, 0.03, -0.05, 1.04),
      _MistKey(0.26, -0.13, 0.05, 0.96),
      _MistKey(0.52, -0.25, 0.24, 0.76),
      _MistKey(0.73, -0.16, 0.16, 0.89),
      _MistKey(1.00, 0.05, 0.30, 1.06),
    ],
  ),
  // 第 2 团：width 155%、height 78%；left -66%，top 27%。
  _MistBlob(
    colors: [
      Color(0xC7FFB591),
      Color(0x94FFCBA9),
      Color(0x38FFDCC7),
      Color(0x00FFDCC7),
    ],
    stops: [0.0, 0.40, 0.62, 0.77],
    left: -0.66,
    top: 0.27,
    widthFactor: 1.55,
    heightFactor: 0.78,
    durationSeconds: 22,
    keys: [
      _MistKey(0.00, -0.03, 0.09, 1.06),
      _MistKey(0.26, 0.12, 0.02, 0.96),
      _MistKey(0.52, 0.26, -0.18, 0.78),
      _MistKey(0.73, 0.15, -0.26, 0.91),
      _MistKey(1.00, -0.05, -0.32, 1.04),
    ],
  ),
  // 第 3 团：width 150%、height 68%；left -36%，bottom -31% → top 63%。
  _MistBlob(
    colors: [Color(0xCCF8E7D2), Color(0x7DF3DCCA), Color(0x00F3DCCA)],
    stops: [0.0, 0.42, 0.75],
    left: -0.36,
    top: 0.63,
    widthFactor: 1.50,
    heightFactor: 0.68,
    durationSeconds: 22,
    keys: [
      _MistKey(0.00, -0.10, 0.04, 1.06),
      _MistKey(0.27, 0.05, -0.24, 0.97),
      _MistKey(0.52, 0.07, -0.58, 0.79),
      _MistKey(0.74, 0.19, -0.37, 0.91),
      _MistKey(1.00, 0.24, 0.03, 1.07),
    ],
  ),
];

/// 椭圆径向渐变：CSS `radial-gradient(ellipse, …)` 默认 farthest-corner，
/// 渐变椭圆半轴为 (w/√2, h/√2)。做法：画布纵向压缩 (h/w) 后画半径
/// w/√2 的圆（带径向渐变 shader），压缩后即为原型椭圆；止点沿每条
/// 射线均匀映射，与 CSS 一致。
class _MistBlobPainter extends CustomPainter {
  const _MistBlobPainter({required this.colors, required this.stops});

  final List<Color> colors;
  final List<double> stops;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / math.sqrt(2);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: colors,
        stops: stops,
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius));
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(1.0, size.height / size.width);
    canvas.drawCircle(Offset.zero, radius, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MistBlobPainter old) =>
      old.colors != colors || old.stops != stops;
}

class LoginFog extends StatefulWidget {
  const LoginFog({super.key});

  @override
  State<LoginFog> createState() => _LoginFogState();
}

class _LoginFogState extends State<LoginFog> with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final AppLifecycleListener _lifecycle;
  late bool _inForeground;
  bool _motionEnabled = false;

  @override
  void initState() {
    super.initState();
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    _inForeground =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _inForeground = state == AppLifecycleState.resumed;
        _syncAnimation();
      },
    );
    _controllers = _mistBlobs
        .map(
          (blob) => AnimationController(
            vsync: this,
            duration: Duration(seconds: blob.durationSeconds),
          ),
        )
        .toList();
    for (final controller in _controllers) {
      controller.addStatusListener((status) {
        if (!_inForeground || !_motionEnabled) return;
        if (status == AnimationStatus.completed) {
          controller.reverse();
        } else if (status == AnimationStatus.dismissed) {
          controller.forward();
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionEnabled =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  void _syncAnimation() {
    for (final controller in _controllers) {
      if (!_inForeground || !_motionEnabled) {
        controller.stop();
      } else if (!controller.isAnimating) {
        if (controller.status == AnimationStatus.reverse ||
            controller.status == AnimationStatus.completed) {
          controller.reverse();
        } else {
          controller.forward();
        }
      }
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        return Stack(
          children: [
            // `.login-mist` 自身底色（新版原型新增的 145° 线性渐变，
            // CSS 145° ≈ 下偏右：begin(-0.57,-0.82) → end(0.57,0.82)）。
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: const Alignment(-0.57, -0.82),
                    end: const Alignment(0.57, 0.82),
                    colors: dark ? _mistBaseDark : _mistBaseLight,
                    stops: dark
                        ? const [0.0, 0.52, 1.0]
                        : const [0.05, 0.47, 1.0],
                  ),
                ),
              ),
            ),
            for (var i = 0; i < _mistBlobs.length; i++)
              _buildBlob(_mistBlobs[i], _controllers[i], width, height, dark),
          ],
        );
      },
    );
  }

  Widget _buildBlob(
    _MistBlob blob,
    AnimationController controller,
    double width,
    double height,
    bool dark,
  ) {
    // 三团尺寸各不相同（原型 `.login-mist span` 各自的 width/height）。
    final blobWidth = blob.widthFactor * width;
    final blobHeight = blob.heightFactor * height;
    return Positioned(
      left: blob.left * width,
      top: blob.top * height,
      width: blobWidth,
      height: blobHeight,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final sample = _sampleMist(controller.value, blob.keys);
          // CSS transform 列表 translate3d() scale()：先缩放
          // 再平移，平移量相对色块自身尺寸、不被缩放影响。
          return Transform.translate(
            offset: Offset(sample.dx * blobWidth, sample.dy * blobHeight),
            child: Transform.scale(
              scale: sample.scale,
              alignment: Alignment.center,
              child: child,
            ),
          );
        },
        child: RepaintBoundary(
          child: Opacity(
            // 新版浅色雾团不再降透明度（旧版 .88）；深色仍 .28。
            opacity: dark ? 0.28 : 1.0,
            // CSS `filter: blur(38px)`：Flutter sigma ≈ 38/2。
            // blur 包在 RepaintBoundary 内只光栅化一次，
            // 外层 Transform 动画只做合成，不逐帧重算模糊。
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 19, sigmaY: 19),
              child: CustomPaint(
                size: Size(blobWidth, blobHeight),
                painter: _MistBlobPainter(
                  colors: blob.colors,
                  stops: blob.stops,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
