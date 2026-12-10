// 个人资料弹窗（G4，U2 已定按原型；08 `widgets/profile_dialog.dart` 1:1）。
//
// 3 组字段：基本信息（身份卡）/ 校园资料 5 行 / 账号资料 5 行，
// 内容 = 我的页两卡片字段（G4 账本行）。08 的演示数据换成真实
// UserModel：空值行不渲染（沿用旧 `_InfoRow` 规则）。
// 样式以后写的 `.pr-dialog-body .pd-*`（“个人资料沿用活动详情的信息
// 排列：弱化容器”）为准——列表容器透明无边框、行图标与组标题金色短竖线
// 均不画、行按 88px/1fr 两列左对齐。
// 窗影素材保留原型裁切区域，构建包只包含纯背景。

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/utils/identity_formatter.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../data/models/user_model.dart';
import 'profile_avatar.dart';

Future<void> showProfileDialog(BuildContext context, UserModel user) {
  return showDialog<void>(
    context: context,
    // 遮罩：浅色 `.pr-modal #24232066`；深色 `dark.css:393`
    // `rgba(0,0,0,.62)`（后写，覆盖 :191 的 #24232066）。
    barrierColor: context.protoTokens.profileDialogOverlay,
    barrierDismissible: true,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(18),
      backgroundColor: Colors.transparent,
      elevation: 0,
      // 原型阴影 `0 12px 35px #1c1e1f24`：Dialog 默认 elevation 的
      // 阴影与原型值不一致，背景/边框/阴影全放这里显式画。
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.protoTokens.profileDialogFill,
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          border: Border.all(color: context.protoTokens.profileDialogBorder),
          boxShadow: const [
            BoxShadow(
              offset: Offset(0, 12),
              blurRadius: 35,
              color: Color(0x241C1E1F),
            ),
          ],
        ),
        child: _ProfileDialog(user: user),
      ),
    ),
  );
}

class _ProfileDialog extends StatelessWidget {
  const _ProfileDialog({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.84;
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: maxHeight > 740 ? 740 : maxHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHead(context),
            // 不用 Expanded：Column(mainAxisSize.min) 里放 Expanded 会把
            // 弹窗撑满 ConstrainedBox 的 maxHeight（740px/84%），内容只有
            // 约 570px，底部凭空多出约 150~190px 空白——就是“被拉得太长”。
            // Flexible（loose）让弹窗按内容高度收起，只在内容超高时才
            // 顶到 maxHeight 并由 SingleChildScrollView 滚动；标题栏仍固定。
            Flexible(child: _ProfileDialogBody(user: user)),
          ],
        ),
      ),
    );
  }

  Widget _buildHead(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: tokens.profileDialogHeadBorder),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '个人资料',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: tokens.profileDialogTitle,
              height: 1.35,
            ),
          ),
          const Spacer(),
          // .pr-dialog-close{margin:-4px -7px 0 0}
          Transform.translate(
            offset: const Offset(7, -4),
            child: SizedBox(
              width: 40,
              height: 40,
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.of(context).pop(),
                tooltip: '关闭个人资料',
                icon: ProtoIcon(
                  'close',
                  size: 18,
                  color: tokens.profileDialogClose,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileDialogBody extends StatelessWidget {
  const _ProfileDialogBody({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // .pd-section{margin-top:16px}：第一组（基本信息）上方也有 16px，
          // 与 head 底边之间共 4px（body padding-top）+16px=20px。
          const SizedBox(height: 16),
          Semantics(
            label: '基本信息',
            header: true,
            child: _IdentityCard(user: user),
          ),
          // .pr-dialog-body .pd-section:not(:first-child){margin-top:17px}
          const SizedBox(height: 17),
          _Section(
            title: '校园资料',
            rows: [
              ('学校', user.schoolName),
              ('学院', user.collegeName),
              ('专业', user.majorName),
              ('班级', user.className),
              ('书院', user.academyName),
            ],
          ),
          const SizedBox(height: 17),
          // .pr-dialog-body .pd-section+.pd-section:not(:nth-child(2))
          // {padding-top:16px;border-top:1px solid #f0ede8}
          Container(
            padding: const EdgeInsets.only(top: 16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: tokens.profileSectionBorder),
              ),
            ),
            child: _Section(
              title: '账号资料',
              rows: [
                ('OpenId', maskIdentity(user.openId ?? '')),
                ('用户名', user.userName),
                ('学号', user.studyNumber),
                ('手机', user.maskedPhoneNumber),
                ('邮箱', user.email),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // .pd-identity{min-height:92px}；≤360px 时 gap 10 / padding 12 / 头像 54。
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    final gap = narrow ? 10.0 : 13.0;
    final padding = narrow ? 12.0 : 13.0;
    final labels = user.labelList
        .map((label) => label.name?.trim())
        .whereType<String>()
        .where((label) => label.isNotEmpty)
        .take(3)
        .toList(growable: false);
    final role = switch (user.type) {
      1 => '学生',
      2 => '教师',
      3 => '访客',
      _ => '校园用户',
    };
    // .pd-identity 背景（最终层“校园窗影”）：底色是纯色 #fcf5ef
    // （浅色）/#312a23（深色），不是渐变；原型另在卡片右侧 48% 叠了一层
    // .pd-window-shadow：背景图 assets/profile-window-reference.png
    //（取图右半的窗光斜纹，size 217.4%×138.5%、position 96.3% 50%），
    // 左缘用 mask linear-gradient(to right,transparent 0%,#000 9%) 淡入，
    // 浅色使用原窗影裁图，深色沿用原型的暖色窗光和窗框阴影。
    // 卡片分三层画：底色（DecoratedBox）→ 窗影（相对整卡）→ 内容。
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: DecoratedBox(
        // 注意：这里故意没有边框。原型 .pd-identity 本有 1px 边框，但
        // Flutter 里 DecoratedBox 的边框画在子项（窗影图）之下，窗影图
        // 不透明、盖住右半边框，边框看起来从中间断开（左边有、右边没有）；
        // CSS 里边框画在背景图之上，所以原型没有这个问题。2026-11-19
        // 用户实机验收要求把左边的边框去掉、两边保持一致，故直接去掉
        // 边框（不是把边框改画到图上层）。
        decoration: BoxDecoration(
          color: tokens.profileIdentityFill,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Stack(
          children: [
            // 窗影：只占右侧 48%，画在底色之上、内容之下。
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.48,
                  heightFactor: 1.0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: ShaderMask(
                      // 左缘 9% 淡入（原型 mask：transparent 0% → #000 9%）。
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Colors.transparent, Colors.white],
                        stops: [0.0, 0.09],
                      ).createShader(bounds),
                      blendMode: BlendMode.dstIn,
                      child: Theme.of(context).brightness == Brightness.dark
                          ? const _DarkWindowShadow()
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                // 原型 background-size:217.4% 138.5%、
                                // background-position:96.3% 50%。
                                final w = constraints.maxWidth;
                                final h = constraints.maxHeight;
                                // Convert the crop's source coordinates into card coordinates.
                                final sourceWidth = w * 2.174;
                                const cropStart = 1157 / 2048;
                                final imgH = h * 1.385;
                                return Stack(
                                  children: [
                                    Positioned(
                                      left:
                                          0.963 * (w - sourceWidth) +
                                          cropStart * sourceWidth,
                                      top: 0.5 * (h - imgH),
                                      width: sourceWidth * (1 - cropStart),
                                      height: imgH,
                                      child: Image.asset(
                                        'assets/images/profile_window_shadow.png',
                                        fit: BoxFit.fill,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minHeight: 92),
              padding: EdgeInsets.fromLTRB(14, padding, 14, padding),
              // 原型 display:flex + align-items:center：内容在卡片内垂直居中。
              alignment: Alignment.center,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ProfileAvatar(user: user, size: narrow ? 54 : 62),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user.name?.trim().isNotEmpty == true
                                    ? user.name!.trim()
                                    : '校园探索者',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: ProtoTokens.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.profileDialogName,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.profileRoleFill,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ProtoIcon(
                                    'idSettings',
                                    size: 13,
                                    color: tokens.profileTypeText,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    role,
                                    style: TextStyle(
                                      fontFamily: ProtoTokens.fontFamily,
                                      fontSize: 10,
                                      color: tokens.profileTypeText,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        // .pd-tags-row{margin-top:8px}。
                        if (labels.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final tag in labels)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.profileTagFill,
                                    border: Border.all(
                                      color: tokens.profileTagBorder,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    tag,
                                    style: TextStyle(
                                      fontFamily: ProtoTokens.fontFamily,
                                      fontSize: 11,
                                      color: tokens.profileTagText,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DarkWindowShadow extends StatelessWidget {
  const _DarkWindowShadow();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment(-0.574, -0.819),
        end: Alignment(0.574, 0.819),
        colors: [Colors.transparent, Color(0x1ACD914F), Colors.transparent],
        stops: [0.08, 0.46, 0.82],
      ),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Color(0x3B0B0805),
            Color(0x3B0B0805),
            Colors.transparent,
          ],
          stops: [0.65, 0.66, 0.70, 0.71],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-0.358, -0.934),
            end: Alignment(0.358, 0.934),
            colors: [
              Colors.transparent,
              Color(0x470B0805),
              Color(0x470B0805),
              Colors.transparent,
              Colors.transparent,
              Color(0x380B0805),
              Color(0x380B0805),
              Colors.transparent,
            ],
            stops: [0.42, 0.43, 0.47, 0.48, 0.70, 0.71, 0.75, 0.76],
          ),
        ),
        child: SizedBox.expand(),
      ),
    ),
  );
}

/// 原型 `.pd-section`（最终层“个人资料沿用活动详情的信息排列”）：
/// 弱化容器——`.pd-list` 透明无边框、行图标与组标题金色短竖线均
/// 不画、行按 88px/1fr 两列左对齐、无行间分隔线。
/// 空值行不渲染（沿用旧 `_InfoRow` 规则）。
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});
  final String title;
  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // .pr-dialog-body .pd-row{grid-template-columns:88px 1fr}，
    // ≤360px 时 75px / 间隙 8px。
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    final labelWidth = narrow ? 75.0 : 88.0;
    final columnGap = narrow ? 8.0 : 10.0;
    final visible = rows
        .where((row) => row.$2?.trim().isNotEmpty == true)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // .pr-dialog-body .pd-section-heading{margin:0 0 8px}，
        // h3 12px w600 #65594c。
        Text(
          title,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.profileSectionTitle,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        // .pr-dialog-body .pd-list{padding:0 2px;background:transparent;border:0}
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            children: [
              for (final row in visible)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      SizedBox(
                        width: labelWidth,
                        child: Text(
                          row.$1,
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 12,
                            color: tokens.profileRowLabel,
                            height: 1.55,
                          ),
                        ),
                      ),
                      SizedBox(width: columnGap),
                      Expanded(
                        child: Text(
                          row.$2!.trim(),
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: tokens.profileRowValue,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
