// 更新弹窗（U4，按原型样式还原；
// 11 版 HTML 里没有这个弹窗，不要再去 11 版里找）。
//
// 四态：发现新版本 / 已是最新版本 / 检查失败 / 正在检查更新。
// 容器按原型度量：遮罩 rgba(30,25,20,.46)、20 边距、18 圆角、
// 内边距 24/22/17、最大宽 342、阴影 0 16px 48px #2b201b2b。
// 图标按原型结构：70px 圆环（1px 边框 + 渐变底）+ 45px 圆角 15 正方形核心
// （渐变/纯色底 + 金色投影）+ 24px 描边字形（update-dialog.js 内联 SVG 路径，
// Material Icons 同名图标形状不同：upload 是箭头+下划线，原型是箭头+托盘；
// 星星是三臂芒不是五角星；感叹号是描边圆+竖线+点，不是实心圆里的文字 !），
// 更新态右上角 22px 三臂芒星星，超出圆环右沿 8px。
// 按钮按原型：间距 9px、min-height 44、圆角 9、13px w600；主按钮 #c77a19
// 实底白字（深色同色）；次按钮白底 + 浅灰边 #eee6db + 深色字 #302c28。
// 不复用 ProtoDetailButton——它的次按钮是金边棕字，是详情页 08 1:1 的样式，
// 与本弹窗原型不同。
//
// 正式实现里不出现任何原型演示文案：眉标只写 `NEW UPDATE`（原型
// 「NEW UPDATE · 版本示例」里的「· 版本示例」是演示标记，已去掉）；
// 没有更新内容时不写示例条目凑数（有 updateLog 用 updateLog，没有就用
// updateTitle，两者都没有就不画「本次更新」一节）；底部模拟状态切换行不要；
// 灰色小字 footnote（「版本号与更新内容仅为原型示例」等）不要。
// 原型里的下载中/下载失败/下载完成/安装体验四态是站内模拟下载流程
// （不产生真实下载），正式实现走真实下载跳转，不照搬。
//
// 强制更新（用户 2026-11-20 决定，决策 #46）：force 为 true 时
// 隐藏右上角 × 与「稍后再说」，遮罩点不掉、Esc/返回键也不关，
// 只留「立即更新」。普通更新保留原型的三种关闭方式
// （×、「稍后再说」、点遮罩）。

import 'package:flutter/material.dart';

import '../../../app/theme/proto_tokens.dart';
import '../../../core/services/external_link_service.dart';
import 'app_button.dart';
import '../../../core/services/update_check_service.dart';
import '../escape_pop.dart';

/// 原型 `update-dialog.css` 里的精确色值（只被本弹窗用，不进 ProtoTokens；
/// CSS 只在深色覆写了一部分：未覆写的值两边相同，覆写了的按亮度取）。
const _vuGold = Color(0xFFC77A19); // 主按钮底/边、加载圈顶色（深色同色）
const _vuEyebrow = Color(0xFFB27A37); // 眉标（深色同色）
const _vuDot = Color(0xFFDBA052); // 更新条目圆点（深色同色）
const _vuCloseIcon = Color(0xFF8C8174); // × 字形（深色同色）
const _vuSparkle = Color(0xFFCC903D); // 星星点缀（深色同色）
const _vuCheckCore = Color(0xFF669278); // 已是最新图标底（深色同色）
const _vuAlertCore = Color(0xFFC39152); // 失败图标底（深色同色）
const _vuLoaderTrack = Color(0xFFEEDFCC); // 加载圈底环（深色同色）

/// 原型 update-dialog.js 里内联 SVG 路径（24×24 viewBox，stroke 1.7，
/// round caps/joins）的描边画法。`size` 是 CSS 里的渲染尺寸
/// （核心字形 24、星星 22、× 17），描边随 viewBox 等比缩放。
class _VuStrokeIcon extends StatelessWidget {
  const _VuStrokeIcon(this.kind, {this.size = 24, this.color = Colors.white});

  final _VuGlyph kind;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _VuGlyphPainter(kind, color)),
    );
  }
}

enum _VuGlyph { update, download, check, alert, sparkle, close }

class _VuGlyphPainter extends CustomPainter {
  _VuGlyphPainter(this.kind, this.color);

  final _VuGlyph kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final scale = size.width / 24;
    canvas.scale(scale);
    final path = Path();
    switch (kind) {
      case _VuGlyph.update:
        // M12 17V5 + 箭头 (8,9)-(12,5)-(16,9)
        path.moveTo(12, 17);
        path.lineTo(12, 5);
        path.moveTo(8, 9);
        path.lineTo(12, 5);
        path.lineTo(16, 9);
        // 托盘 M5 15v3a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-3
        path.moveTo(5, 15);
        path.lineTo(5, 18);
        path.arcToPoint(
          const Offset(7, 20),
          radius: const Radius.circular(2),
          clockwise: false,
        );
        path.lineTo(17, 20);
        path.arcToPoint(
          const Offset(19, 18),
          radius: const Radius.circular(2),
          clockwise: false,
        );
        path.lineTo(19, 15);
      case _VuGlyph.download:
        // M12 4v11 + 箭头 (8,11)-(12,15)-(16,11)
        path.moveTo(12, 4);
        path.lineTo(12, 15);
        path.moveTo(8, 11);
        path.lineTo(12, 15);
        path.lineTo(16, 11);
        // 托盘 M5 17v2a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-2
        path.moveTo(5, 17);
        path.lineTo(5, 19);
        path.arcToPoint(
          const Offset(6, 20),
          radius: const Radius.circular(1),
          clockwise: false,
        );
        path.lineTo(18, 20);
        path.arcToPoint(
          const Offset(19, 19),
          radius: const Radius.circular(1),
          clockwise: false,
        );
        path.lineTo(19, 17);
      case _VuGlyph.check:
        // M5 12.5l4.5 4.5L19 7
        path.moveTo(5, 12.5);
        path.lineTo(9.5, 17);
        path.lineTo(19, 7);
      case _VuGlyph.alert:
        // 描边圆 + 竖线 + 点：<circle cx="12" cy="12" r="9"/><path d="M12 8v5M12 16h.01"/>
        path.addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9));
        path.moveTo(12, 8);
        path.lineTo(12, 13);
        path.moveTo(12, 16);
        path.lineTo(12.01, 16);
      case _VuGlyph.sparkle:
        // 三处小十字芒：上 (12,3)-(12,7)+(10,5)-(14,5)；
        // 左 (5,12)-(5,14)+(4,13)-(6,13)；右 (18,12)-(18,14)+(17,13)-(19,13)
        path.moveTo(12, 3);
        path.lineTo(12, 7);
        path.moveTo(10, 5);
        path.lineTo(14, 5);
        path.moveTo(5, 12);
        path.lineTo(5, 14);
        path.moveTo(4, 13);
        path.lineTo(6, 13);
        path.moveTo(18, 12);
        path.lineTo(18, 14);
        path.moveTo(17, 13);
        path.lineTo(19, 13);
      case _VuGlyph.close:
        // M6 6l12 12M18 6 6 18
        path.moveTo(6, 6);
        path.lineTo(18, 18);
        path.moveTo(18, 6);
        path.lineTo(6, 18);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_VuGlyphPainter old) =>
      old.kind != kind || old.color != color;
}

/// 更新弹窗本体（纯展示；关闭/跳转等行为由调用方经回调传入）。
/// 右上角 × 不在这里画——原型里 × 是绝对定位在弹窗右上 15/15 的
/// 34px 圆形软底按钮，不占布局高度，由 [_UpdateDialogShell] 的 Stack 定位。
class UpdateCheckDialog extends StatelessWidget {
  const UpdateCheckDialog({
    super.key,
    required this.result,
    required this.currentVersion,
    this.onLater,
    this.onUpdate,
    this.onOk,
    this.onCancel,
    this.onRetry,
    this.recoveryMessage,
  }) : _checking = false;

  /// 正在检查态（过渡态）：只有 ×，无按钮、无版本信息。
  const UpdateCheckDialog.checking({super.key})
    : result = null,
      currentVersion = '',
      onLater = null,
      onUpdate = null,
      onOk = null,
      onCancel = null,
      onRetry = null,
      recoveryMessage = null,
      _checking = true;

  final UpdateCheckResult? result;
  final String currentVersion;

  /// 「稍后再说」（普通更新）。
  final VoidCallback? onLater;

  /// 「立即更新」（有下载地址时才启用）。
  final VoidCallback? onUpdate;

  /// 已是最新态的「知道了」。
  final VoidCallback? onOk;

  /// 检查失败态的「取消」。
  final VoidCallback? onCancel;

  /// 检查失败态的「重新检查」。
  final VoidCallback? onRetry;
  final String? recoveryMessage;

  final bool _checking;

  bool get _forced =>
      result?.status == UpdateCheckStatus.updateAvailable &&
      (result?.force ?? false);

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      // 正在检查态（原型 .vu-result：转圈在上，标题副标题在下；
      // .vu-result 自带上下 22/18 内边距；转圈 32px、3px 环、
      // 底环 #eedfcc、顶色 #c77a19）。
      return const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 22),
          Center(
            child: SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: _vuGold,
                backgroundColor: _vuLoaderTrack,
              ),
            ),
          ),
          SizedBox(height: 18),
          _Title(title: '正在检查更新', subtitle: '请稍候，正在查询版本信息'),
          SizedBox(height: 18),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResultBody(dialog: this),
        if (_forced && (recoveryMessage != null || onRetry != null)) ...[
          const SizedBox(height: 8),
          if (recoveryMessage case final message?)
            Semantics(
              liveRegion: true,
              child: Text(message, textAlign: TextAlign.center),
            ),
          TextButton(
            key: const Key('updateDialogForcedRetry'),
            onPressed: onRetry,
            child: const Text('重新检查'),
          ),
        ],
      ],
    );
  }
}

/// 右上角 ×（原型 .vu-close：34px 圆形软底，× 17px #8c8174；
/// 由壳的 Stack 定位在弹窗右上 15/15 处，不占布局高度）。
/// 强制更新时壳不渲染它，调用方也不应传 onClose。
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return IconButton(
      key: const Key('updateDialogClose'),
      onPressed: onPressed,
      icon: const _VuStrokeIcon(_VuGlyph.close, size: 17, color: _vuCloseIcon),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
      style: IconButton.styleFrom(
        backgroundColor: tokens.extraSoft,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashFactory: NoSplash.splashFactory,
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.18,
            color: tokens.extraInk,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 12,
            height: 1.6,
            color: tokens.extraMuted,
          ),
        ),
      ],
    );
  }
}

/// 结果三态的主体（图标 + 眉标/标题/副标题 + 版本卡 + 更新内容 + 按钮）。
class _ResultBody extends StatelessWidget {
  const _ResultBody({required this.dialog});

  final UpdateCheckDialog dialog;

  @override
  Widget build(BuildContext context) {
    final result = dialog.result!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StateIcon(status: result.status),
        const SizedBox(height: 17),
        if (result.status == UpdateCheckStatus.updateAvailable) ...[
          Text(
            'NEW UPDATE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.08,
              color: _vuEyebrow,
            ),
          ),
          const SizedBox(height: 7),
        ],
        _Title(
          title: switch (result.status) {
            UpdateCheckStatus.updateAvailable => '发现新版本',
            UpdateCheckStatus.upToDate => '已是最新版本',
            UpdateCheckStatus.unavailable => '检查更新失败',
          },
          subtitle: switch (result.status) {
            UpdateCheckStatus.updateAvailable => '指尖派 Pro 有新版本可以体验',
            UpdateCheckStatus.upToDate => '当前已是最新版本，无需更新',
            UpdateCheckStatus.unavailable =>
              result.message ?? '暂时无法获取版本信息，请稍后重试',
          },
        ),
        const SizedBox(height: 19),
        // 版本卡只在有新版/已是最新两态出现；检查失败态按原型没有版本行。
        if (result.status != UpdateCheckStatus.unavailable)
          _VersionCard(dialog: dialog),
        if (result.status == UpdateCheckStatus.updateAvailable) ...[
          ..._changelogSection(context, result),
        ],
        const SizedBox(height: 20),
        _Actions(dialog: dialog),
      ],
    );
  }

  /// 「本次更新」一节：有 updateLog 用 updateLog，没有就用 updateTitle，
  /// 两者都没有就不画（不写示例条目凑数）。
  List<Widget> _changelogSection(
    BuildContext context,
    UpdateCheckResult result,
  ) {
    final items = result.changelogItems.isNotEmpty
        ? result.changelogItems
        : (result.updateTitle != null ? [result.updateTitle!] : const <String>[]);
    if (items.isEmpty) return const [];
    final tokens = context.protoTokens;
    return [
      const SizedBox(height: 17),
      Text(
        '本次更新',
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tokens.extraInk,
        ),
      ),
      const SizedBox(height: 9),
      for (final item in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: _vuDot,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 11,
                    height: 1.5,
                    color: tokens.extraMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }
}

/// 顶部图标（原型 .vu-art：70px 方框；1px 边框圆环 + 渐变/纯色底；
/// 45px 圆角 15 正方形核心 + 渐变/纯色底 + 金色投影；24px 描边字形；
/// 更新态右上角 22px 三臂芒星星，超出圆环右沿 8px）。
/// 圆环：浅色 1px #edc79b + 渐变 #fff7eb→#faead4；深色纯底 #52402f + 边 #785b3d；
/// 已是最新：浅色底 #eef5ef + 边 #d8e8da；深色底 #34483a + 边 #506b55。
/// 核心：更新态渐变 #e9a84b→#c77b1b；已是最新纯色 #669278；
/// 失败纯色 #c39152（深色同色）；阴影统一 0 5px 12px rgba(199,122,25,.17)。
class _StateIcon extends StatelessWidget {
  const _StateIcon({required this.status});

  final UpdateCheckStatus status;

  static const _coreShadow = BoxShadow(
    color: Color(0x2BC77A19),
    blurRadius: 12,
    offset: Offset(0, 5),
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCheck = status == UpdateCheckStatus.upToDate;
    final ringBorder = isDark
        ? (isCheck ? const Color(0xFF506B55) : const Color(0xFF785B3D))
        : (isCheck ? const Color(0xFFD8E8DA) : const Color(0xFFEDC79B));
    final Gradient? ringGradient = !isDark && !isCheck
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF7EB), Color(0xFFFAEAD4)],
          )
        : null;
    final Color? ringColor = ringGradient == null
        ? (isDark
              ? (isCheck ? const Color(0xFF34483A) : const Color(0xFF52402F))
              : const Color(0xFFEEF5EF))
        : null;
    final BoxDecoration coreDecoration = switch (status) {
      UpdateCheckStatus.updateAvailable => const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(15)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE9A84B), Color(0xFFC77B1B)],
        ),
        boxShadow: [_coreShadow],
      ),
      UpdateCheckStatus.upToDate => const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(15)),
        color: _vuCheckCore,
        boxShadow: [_coreShadow],
      ),
      UpdateCheckStatus.unavailable => const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(15)),
        color: _vuAlertCore,
        boxShadow: [_coreShadow],
      ),
    };
    final glyph = switch (status) {
      UpdateCheckStatus.updateAvailable => _VuGlyph.update,
      UpdateCheckStatus.upToDate => _VuGlyph.check,
      UpdateCheckStatus.unavailable => _VuGlyph.alert,
    };
    return Center(
      child: SizedBox(
        width: 70,
        height: 70,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: ringBorder),
                gradient: ringGradient,
                color: ringColor,
              ),
            ),
            Center(
              child: Container(
                width: 45,
                height: 45,
                decoration: coreDecoration,
                alignment: Alignment.center,
                child: _VuStrokeIcon(glyph),
              ),
            ),
            if (status == UpdateCheckStatus.updateAvailable)
              const Positioned(
                top: 0,
                right: -8,
                child: _VuStrokeIcon(
                  _VuGlyph.sparkle,
                  size: 22,
                  color: _vuSparkle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 版本对比卡：有新版时左右两栏（当前 / 新版本，中间竖线）；
/// 已是最新时只显示当前版本一行。
class _VersionCard extends StatelessWidget {
  const _VersionCard({required this.dialog});

  final UpdateCheckDialog dialog;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final result = dialog.result!;
    Widget cell(String label, String value) {
      return Expanded(
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                color: tokens.extraMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: tokens.extraInk,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: tokens.extraSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: result.status == UpdateCheckStatus.updateAvailable
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  cell('当前版本', dialog.currentVersion),
                  Container(
                    width: 1,
                    height: 25,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    color: tokens.extraLine,
                  ),
                  cell('新版本', result.latestVersion ?? ''),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '当前版本',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 11,
                      color: tokens.extraMuted,
                    ),
                  ),
                  Text(
                    dialog.currentVersion,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tokens.extraInk,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// 弹窗底部按钮（原型 .vu-actions：间距 9px；按钮 min-height 44、
/// 圆角 9、13px w600；主按钮 #c77a19 实底白字，深色同色；
/// 次按钮白底 + 浅灰边 #eee6db（深色 #55493e）+ 深色字。
/// 不复用 ProtoDetailButton——它的次按钮是金边棕字，是详情页
/// 08 1:1 的样式，与本弹窗原型不同。
/// 原型按钮是网页按钮、没有水波纹，这里也关掉水波纹。
/// 无下载地址时「立即更新」禁用：同色 45% 透明（原型没有禁用态，
/// 这只是边缘情况的弱化处理）。
class _UpdateButton extends StatelessWidget {
  const _UpdateButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
  }) : _primary = true;

  const _UpdateButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
  }) : _primary = false;

  final String label;
  final VoidCallback? onPressed;
  final bool _primary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color background = _primary ? _vuGold : tokens.extraCard;
    final Color border = _primary
        ? _vuGold
        : (isDark ? const Color(0xFF55493E) : const Color(0xFFEEE6DB));
    final Color foreground = _primary ? Colors.white : tokens.extraInk;
    return Expanded(
      child: AppButton.dialog(
        label: label,
        onPressed: onPressed,
        background: background,
        foreground: foreground,
        border: border,
        radius: 9,
        horizontalPadding: 14,
        outlined: false,
        splash: false,
        labelStyle: const TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// 三态底部按钮：有新版（稍后再说 + 立即更新；强制时只有立即更新）、
/// 已是最新（知道了）、检查失败（取消 + 重新检查）。
class _Actions extends StatelessWidget {
  const _Actions({required this.dialog});

  final UpdateCheckDialog dialog;

  @override
  Widget build(BuildContext context) {
    final result = dialog.result!;
    return switch (result.status) {
      UpdateCheckStatus.updateAvailable => Row(
        children: [
          if (!dialog._forced) ...[
            _UpdateButton.secondary(
              key: const Key('updateDialogLater'),
              label: '稍后再说',
              onPressed: dialog.onLater,
            ),
            const SizedBox(width: 9),
          ],
          _UpdateButton.primary(
            key: const Key('updateDialogUpdate'),
            label: '立即更新',
            onPressed: dialog.onUpdate,
          ),
        ],
      ),
      UpdateCheckStatus.upToDate => Row(
        children: [
          _UpdateButton.primary(
            key: const Key('updateDialogOk'),
            label: '知道了',
            onPressed: dialog.onOk,
          ),
        ],
      ),
      UpdateCheckStatus.unavailable => Row(
        children: [
          _UpdateButton.secondary(
            key: const Key('updateDialogCancel'),
            label: '取消',
            onPressed: dialog.onCancel,
          ),
          const SizedBox(width: 9),
          _UpdateButton.primary(
            key: const Key('updateDialogRetry'),
            label: '重新检查',
            onPressed: dialog.onRetry,
          ),
        ],
      ),
    };
  }
}

/// 弹窗容器（原型 .vu-dialog 度量：遮罩 20 边距、18 圆角、
/// 内边距 24/22/17、最大宽 342、阴影 0 16px 48px #2b201b2b；
/// 强制更新时不可关闭）。
/// × 由 Stack 定位：原型里 × 是绝对定位在弹窗右上 15/15 处；
/// Stack 的盒子就是弹窗盒子（Padding 子项撑满它），所以直接给 15/15。
/// （注意：不要写成 top -9/right -7——那是把 Stack 盒子误当成内容盒子的算法，
/// 会让 × 探出弹窗外。）
class _UpdateDialogShell extends StatelessWidget {
  const _UpdateDialogShell({
    required this.dismissible,
    required this.child,
    this.onClose,
  });

  final bool dismissible;
  final Widget child;

  /// 右上角 × 的回调；为 null 或不可关闭时不渲染 ×。
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final card = Dialog(
      insetPadding: const EdgeInsets.all(20),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 342),
        decoration: BoxDecoration(
          color: tokens.extraCard,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2B2B201B),
              blurRadius: 48,
              offset: Offset(0, 16),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 17),
              child: SingleChildScrollView(child: child),
            ),
            if (dismissible && onClose != null)
              Positioned(
                top: 15,
                right: 15,
                child: _CloseButton(onPressed: onClose),
              ),
          ],
        ),
      ),
    );
    // 非强制：Esc 可关（与附加页弹窗一致）；强制：连返回键也关不掉。
    return dismissible
        ? EscapePop(child: card)
        : PopScope(canPop: false, child: card);
  }
}

/// 弹出结果态弹窗（发现新版本 / 已是最新 / 检查失败）。
/// 强制更新时遮罩点不掉、Esc/返回键不关，只留「立即更新」。
/// [onRetry] 是检查失败态点「重新检查」后的回调（调用方重跑检查）。
/// [onOpenUrl] 仅供测试注入下载跳转；默认走 `ExternalLinkService`。
Future<void> showUpdateResultDialog(
  BuildContext context, {
  required UpdateCheckResult result,
  required String currentVersion,
  VoidCallback? onRetry,
  Future<UpdateCheckResult> Function()? onRecheck,
  Future<bool> Function(String url)? onOpenUrl,
}) {
  final forced =
      result.status == UpdateCheckStatus.updateAvailable && result.force;
  final tokens = context.protoTokens;
  var displayedResult = result;
  var busy = false;
  var downloadAttempted = false;
  String? actionMessage;
  return showDialog<void>(
    context: context,
    useRootNavigator: false,
    barrierColor: tokens.extraDialogOverlay,
    barrierDismissible: !forced,
    builder: (_) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        void pop() => Navigator.of(dialogContext).pop();
        final url = _downloadUrl(displayedResult.downloadUrl);
        final retryVisible = forced && (url == null || downloadAttempted);
        Future<void> recheck() async {
          if (busy) return;
          setDialogState(() {
            busy = true;
            actionMessage = '正在重新检查更新…';
          });
          UpdateCheckResult? next;
          try {
            next =
                await (onRecheck ??
                    () => UpdateCheckService().check(
                      currentVersion: currentVersion,
                    ))();
          } catch (_) {
            // Keep the current requirement while the check is unavailable.
          }
          if (!dialogContext.mounted) return;
          if (next != null &&
              (next.status == UpdateCheckStatus.upToDate ||
                  (next.status == UpdateCheckStatus.updateAvailable &&
                      !next.force))) {
            pop();
            return;
          }
          setDialogState(() {
            busy = false;
            if (next?.status == UpdateCheckStatus.updateAvailable) {
              displayedResult = next!;
              downloadAttempted = false;
              actionMessage = null;
            } else {
              actionMessage = next?.message ?? '检查失败，请稍后重试。';
            }
          });
        }

        Future<void> download() async {
          if (url == null || busy) return;
          if (forced) {
            setDialogState(() => busy = true);
          } else {
            busy = true;
            pop();
          }
          var opened = false;
          try {
            opened = await (onOpenUrl ?? _openDownloadUrl)(url);
          } catch (_) {
            // The external handler can fail even after validating the URL.
          }
          if (forced && dialogContext.mounted) {
            setDialogState(() {
              busy = false;
              downloadAttempted = true;
              actionMessage = opened ? '安装完成后重新启动应用。' : '无法打开下载链接。';
            });
          } else if (!opened && context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('无法打开下载链接。')));
          }
        }

        return _UpdateDialogShell(
          dismissible: !forced,
          onClose: forced ? null : pop,
          child: UpdateCheckDialog(
            result: displayedResult,
            currentVersion: currentVersion,
            onLater: pop,
            onOk: pop,
            onCancel: pop,
            recoveryMessage:
                actionMessage ??
                (retryVisible && url == null ? '下载地址暂不可用，请重新检查。' : null),
            onRetry: forced
                ? (retryVisible && !busy ? recheck : null)
                : () {
                    pop();
                    onRetry?.call();
                  },
            onUpdate: url == null || busy ? null : download,
          ),
        );
      },
    ),
  );
}

String? _downloadUrl(String? value) {
  final uri = Uri.tryParse(value?.trim() ?? '');
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri.toString();
}

Future<bool> _openDownloadUrl(String url) {
  return const ExternalLinkService().open(ExternalLinkType.url, url);
}

/// 弹出「正在检查更新」过渡态（关于页手动检测用；× 可关）。
Future<void> showUpdateCheckingDialog(BuildContext context) {
  final tokens = context.protoTokens;
  return showDialog<void>(
    context: context,
    useRootNavigator: false,
    barrierColor: tokens.extraDialogOverlay,
    barrierDismissible: true,
    builder: (dialogContext) {
      return _UpdateDialogShell(
        dismissible: true,
        onClose: () => Navigator.of(dialogContext).pop(),
        child: const UpdateCheckDialog.checking(),
      );
    },
  );
}
