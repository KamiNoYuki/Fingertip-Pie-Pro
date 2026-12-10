// 品牌标（2026-11-25 配合 M2 暖白纸感 + 琥珀金吉祥物图标统一改版）：
// 提炼自原版吉祥物博士帽与流金帽穗的极简矢量标志，复用于活动广场顶栏（23px）、
// 关于页品牌卡（28px）与桌面端侧边导航栏顶部（28px），在浅色/深色主题与小尺寸下
// 保持清晰一致。

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/proto_tokens.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 27, this.color});
  final double size;

  /// 设为非空时以单色渲染整个标志。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final tokens = Theme.of(context).extension<ProtoTokens>();
    final tasselColor = tokens?.plazaBrandMarkA ?? const Color(0xFFF7A000);
    final crownColor = brightness == Brightness.dark
        ? AppPalette.brandAccent
        : AppPalette.brandPrimary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(
          color: color,
          capTopLight: const Color(0xFFFFC63E),
          capTopDeep: const Color(0xFFDD8514),
          crownColor: crownColor,
          tasselColor: tasselColor,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({
    this.color,
    required this.capTopLight,
    required this.capTopDeep,
    required this.crownColor,
    required this.tasselColor,
  });

  final Color? color;
  final Color capTopLight;
  final Color capTopDeep;
  final Color crownColor;
  final Color tasselColor;

  @override
  void paint(Canvas canvas, Size size) {
    // ViewBox [10, 10]..[90, 90] mapped to size x size.
    final scale = size.width / 80.0;
    canvas.save();
    canvas.scale(scale, scale);
    canvas.translate(-10.0, -10.0);

    // 1. Cap crown band (underneath the mortarboard diamond)
    final crownPath = Path()
      ..moveTo(30, 56)
      ..lineTo(30, 68)
      ..quadraticBezierTo(50, 79, 70, 68)
      ..lineTo(70, 56)
      ..lineTo(50, 66)
      ..close();
    final crownPaint = Paint()
      ..color = color != null ? color!.withValues(alpha: 0.85) : crownColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(crownPath, crownPaint);

    // 2. Mortarboard diamond top with rounded corners
    final capPath = Path()
      ..moveTo(15, 44)
      ..lineTo(50, 24)
      ..lineTo(85, 44)
      ..lineTo(50, 62)
      ..close();
    final capShader = color == null
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [capTopLight, capTopDeep],
          ).createShader(const Rect.fromLTWH(15, 24, 70, 38))
        : null;
    final capFillPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final capStrokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    if (color != null) {
      capFillPaint.color = color!;
      capStrokePaint.color = color!;
    } else {
      capFillPaint.shader = capShader;
      capStrokePaint.shader = capShader;
    }
    canvas.drawPath(capPath, capStrokePaint);
    canvas.drawPath(capPath, capFillPaint);

    // 3. Hanging golden tassel cord and drop on the left side (matching M2 mascot)
    final tasselPaint = Paint()
      ..color = color ?? tasselColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawLine(const Offset(21, 48), const Offset(21, 67), tasselPaint);

    final tasselDropPaint = Paint()
      ..color = color ?? tasselColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(const Offset(21, 70.5), 4.6, tasselDropPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.capTopLight != capTopLight ||
      oldDelegate.capTopDeep != capTopDeep ||
      oldDelegate.crownColor != crownColor ||
      oldDelegate.tasselColor != tasselColor;
}
