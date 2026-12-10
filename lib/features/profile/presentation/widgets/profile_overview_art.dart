// “我的活动”总览卡的装饰画（08 `widgets/profile_overview_art.dart` 1:1 移植）。
//
// viewBox 400×164：左下杏色纸折 + 右下两条重叠缎带 + 细金线。
// 用 CustomPainter 按 SVG path 原样绘制，渐变取 SVG 的 linearGradient。
// 深色下整体透明度 0.18（08 `dark.css:390`）。

import 'package:flutter/material.dart';

class ProfileOverviewArt extends StatelessWidget {
  const ProfileOverviewArt({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Opacity(
      opacity: dark ? 0.18 : 1.0,
      child: const CustomPaint(
        painter: _OverviewArtPainter(),
        child: SizedBox.expand(),
      ),
    );
  }
}

class _OverviewArtPainter extends CustomPainter {
  const _OverviewArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 400, size.height / 164);

    final fineLine = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x00F1C692), Color(0xB8EDA951)],
      ).createShader(const Rect.fromLTRB(0, 0, 400, 0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    // 左上细金线 M151 44 L286 0。
    canvas.drawLine(const Offset(151, 44), const Offset(286, 0), fineLine);
    // 左下纸折面 M0 132 L151 164 H0 Z。
    canvas.drawPath(
      Path()
        ..moveTo(0, 132)
        ..lineTo(151, 164)
        ..lineTo(0, 164)
        ..close(),
      Paint()..color = const Color(0xA3FBE6D5),
    );
    // 左下折线 M0 132 L151 164。
    canvas.drawLine(const Offset(0, 132), const Offset(151, 164), fineLine);

    // 右下缎带底 M329 164 L400 125 L400 164 Z。
    canvas.drawPath(
      Path()
        ..moveTo(329, 164)
        ..lineTo(400, 125)
        ..lineTo(400, 164)
        ..close(),
      Paint()..color = const Color(0x9EFFE5CA),
    );
    // 上缎带 M400 119 L400 153 L369 138 Q365 136 369 134 Z。
    final foldA = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xB2FFF3E6), Color(0xB2FFCB84)],
      ).createShader(const Rect.fromLTRB(365, 119, 400, 153))
      ..style = PaintingStyle.fill;
    canvas.drawPath(
      Path()
        ..moveTo(400, 119)
        ..lineTo(400, 153)
        ..lineTo(369, 138)
        ..quadraticBezierTo(365, 136, 369, 134)
        ..close(),
      foldA,
    );
    // 下缎带 M400 138 L400 164 L370 164 Q364 163 368 160 Z。
    canvas.drawPath(
      Path()
        ..moveTo(400, 138)
        ..lineTo(400, 164)
        ..lineTo(370, 164)
        ..quadraticBezierTo(364, 163, 368, 160)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0x8AFFDFB7), Color(0x8AFFD391)],
        ).createShader(const Rect.fromLTRB(364, 138, 400, 164)),
    );
    // 缎带描边两笔。
    canvas.drawPath(
      Path()
        ..moveTo(369, 134)
        ..quadraticBezierTo(365, 136, 369, 138)
        ..lineTo(400, 153),
      Paint()
        ..color = const Color(0x8FEFAD57)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65,
    );
    canvas.drawLine(
      const Offset(368, 160),
      const Offset(400, 139),
      Paint()
        ..color = const Color(0xBFFFF8ED)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
