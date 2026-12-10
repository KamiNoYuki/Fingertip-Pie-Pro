// 空态/失败态插画（移植自 08-原型重构预览 `lib/widgets/state_artwork.dart`，1:1）。
//
// 原型 `stateArtwork(kind)` 的 64×44 线描 SVG（viewBox 70×46），手绘复现，
// 不引入图片素材：
//   - 圆圈 (8,33) r3.5，描边 1.4；
//   - 波浪虚线（empty/error 两款路径），描边 1.35、dash 4 4、圆端；
//   - error 多一个 ×（m37 29 8 8 m0-8 -8 8），描边 1.5；
//   - 右上金色四角星，填充。
// 原型 `vector-effect:non-scaling-stroke`：几何按 meet 缩放、描边与
// dash 不缩放——实现上先对路径几何做矩阵变换，再用原型字号描边。
//
// 颜色取自 `ProtoTokens`（当前值与 08 固定色一致；08 无深色变体，
// 深色下描边与深底对比极低的问题见 `阶段三/token-映射表.md` §1）。

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';

class StateArtwork extends StatelessWidget {
  const StateArtwork({super.key, required this.isError});
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return SizedBox(
      width: 64,
      height: 44,
      child: CustomPaint(
        painter: _StateArtworkPainter(
          isError: isError,
          stroke: tokens.stateStroke,
          wave: tokens.stateWave,
          star: tokens.stateStar,
        ),
      ),
    );
  }
}

class _StateArtworkPainter extends CustomPainter {
  _StateArtworkPainter({
    required this.isError,
    required this.stroke,
    required this.wave,
    required this.star,
  });

  final bool isError;
  final Color stroke;
  final Color wave;
  final Color star;

  static const _viewW = 70.0;
  static const _viewH = 46.0;

  @override
  void paint(Canvas canvas, Size size) {
    // preserveAspectRatio="xMidYMid meet"：取 min 缩放、居中。
    final scale = math.min(size.width / _viewW, size.height / _viewH);
    final dx = (size.width - _viewW * scale) / 2;
    final dy = (size.height - _viewH * scale) / 2;
    final matrix = Matrix4.translationValues(dx, dy, 0)
      ..scaleByDouble(scale, scale, 1, 1);

    // 圆圈：圆心与半径跟几何缩放，描边宽不缩放。
    canvas.drawCircle(
      Offset(8 * scale + dx, 33 * scale + dy),
      3.5 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = stroke,
    );

    // 波浪虚线：先变换几何，再按设备像素切 4/4 虚线。
    final wavePath = isError ? _errorWave() : _emptyWave();
    final dashed = _dashPath(wavePath.transform(matrix.storage), 4, 4);
    canvas.drawPath(
      dashed,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..strokeCap = StrokeCap.round
        ..color = wave,
    );

    if (isError) {
      // ×：m37 29 l8 8 m0-8 l-8 8。
      final cross = Path()
        ..moveTo(37, 29)
        ..lineTo(45, 37)
        ..moveTo(45, 29)
        ..lineTo(37, 37);
      canvas.drawPath(
        cross.transform(matrix.storage),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round
          ..color = stroke,
      );
    }

    // 金色四角星（填充跟几何缩放）。
    final starPath = Path()
      ..moveTo(59, 4)
      ..cubicTo(59.7, 10.3, 60.7, 11.3, 67, 12)
      ..cubicTo(60.7, 12.7, 59.7, 13.7, 59, 20)
      ..cubicTo(58.3, 13.7, 57.3, 12.7, 51, 12)
      ..cubicTo(57.3, 11.3, 58.3, 10.3, 59, 4)
      ..close();
    canvas.drawPath(
      starPath.transform(matrix.storage),
      Paint()
        ..style = PaintingStyle.fill
        ..color = star,
    );
  }

  static Path _emptyWave() {
    // M12 31c8-8 13-9 20-6 9 4 15 0 25-8
    return Path()
      ..moveTo(12, 31)
      ..cubicTo(20, 23, 25, 22, 32, 25)
      ..cubicTo(41, 29, 47, 25, 57, 17);
  }

  static Path _errorWave() {
    // M12 31c5-5 10-8 15-8 3 0 5 1 7 2 M48 28c4-3 7-6 9-10
    return Path()
      ..moveTo(12, 31)
      ..cubicTo(17, 26, 22, 23, 27, 23)
      ..cubicTo(30, 23, 32, 24, 34, 25)
      ..moveTo(48, 28)
      ..cubicTo(52, 25, 55, 22, 57, 18);
  }

  /// 把路径按 dash/gap 切成虚线（SVG stroke-dasharray 的等效实现）。
  static Path _dashPath(Path source, double dash, double gap) {
    final out = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      var draw = true;
      while (distance < metric.length) {
        final len = draw ? dash : gap;
        final end = math.min(distance + len, metric.length);
        if (draw) {
          out.addPath(metric.extractPath(distance, end), Offset.zero);
        }
        distance = end;
        draw = !draw;
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(_StateArtworkPainter oldDelegate) =>
      oldDelegate.isError != isError ||
      oldDelegate.stroke != stroke ||
      oldDelegate.wave != wave ||
      oldDelegate.star != star;
}
