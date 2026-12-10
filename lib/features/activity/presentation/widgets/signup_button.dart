// 报名操作按钮（详情页脚 + 桌面操作面板共用）。
//
// 视觉按 08 `detail_page.dart` 的 `DetailButton`：高 44、圆角 9、
// 13px w600；主按钮 detailPrimary 白字，次按钮 stickyFill 底 +
// secondaryText 字 + secondaryBorder 边，禁用 detailBtnDisabled*。
// 取消报名用次按钮（08 只有主/次两档，旧版的红色 danger 是旧视觉，
// 批 3 按原型去掉）。
//
// 分支（08 `_buildStickyFooter` 的顺序，原型为准；U5/U6 的用户决定
// 处除外，见下）：
// - 已加入预报名队列且报名未开始 → 「取消预报名」（次按钮，Expanded）
//   + 「报名未开启」（主按钮禁用，固有宽）；队列状态文案与「取消自动
//   报名」文字链不另行显示（原型无此二者，队列信息由上方浮动提示给）。
// - 已报名且可取消 → 「取消报名」（次按钮，Expanded）+ 「已报名」
//   （主按钮禁用，固有宽）；
// - 已报名（其他阶段）→ 绿点状态行（圆点 + 「已报名」+「签到操作以
//   批次状态为准」），不画按钮；
// - 报名未开始（未排队）→ 「预报名」（主按钮，金色，占主要空间）
//   + 主按钮「立即报名」禁用且窄（倒计时文案，固有宽，不超总宽 45%）；
// - 在页内等到报名开启 → 「预报名」收窄到固有宽度、不可点，
//   「立即报名」Expanded 占主要空间；
// - 进页时已在报名中 → 只显示「立即报名」，不显示预报名。
// 三态由同一个 tween 驱动（0=只主按钮、1=配置态、2=保留态），
// 切换态时从当前值平滑过渡、不重挂，开启瞬间不跳变。
//
// 用户 2026-11-20 22:49 决定（覆盖 U5 的手动尝试）：报名未开始时
// 主按钮「立即报名」为不可点击态，文案实时跟随开启倒计时
// （「立即报名(X分YY秒)」/「立即报名(X小时Y分钟)」等，与详情页
// 倒计时行同一格式）；倒计时到 0 后按钮恢复可点。
// 宽度规则（用户 2026-11-20 22:49）：「预报名」与「立即报名」
// 二者有一个不可点时，不可点的那个宽度权重减小（固有宽）、
// 另一个 Expanded 占主要空间。未开始时主按钮禁用且窄、
// 「预报名」宽；开启后（在页内等到开启）「预报名」禁用且窄、
// 「立即报名」宽；排队分支与取消分支沿用原型的窄/宽排布。
//
// 入场分裂动画（用户 2026-11-20：进页时要能看到按钮分裂）：
// 挂载即从 0 起播——脚在数据到达后才挂载，通常已过路由转场，
// 动画看得到；时长取 AppMotion.pageTransition（220ms），比通用
// 的 stateChange（180ms）稍慢，分裂过程看得清。注意不要用
// 「先等 300ms 再播」的门控：门控期间预报名按钮会被裁到 0 宽、
// 点不到，300ms 内点它没反应，且 pumpAndSettle 会在无待处理帧
// 时直接返回、动画永远等不到门开（2026-11-20 实测：46 个详情
// 测试因此点不到「预报名」而失败，已回退）。

import 'package:flutter/material.dart';

import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../domain/activity_business_state.dart';
import 'registration_countdown.dart';

class SignupButton extends StatefulWidget {
  const SignupButton({
    super.key,
    required this.state,
    this.onPressed,
    this.onConfigure,
    this.retainConfiguration = false,
    this.isQueued = false,
    this.loading = false,
    this.expanded = true,
    this.resultPending = false,
    this.registrationOpensAt,
    this.now = DateTime.now,
    this.onCancelAutomatic,
  });

  final ActivityBusinessState state;
  final VoidCallback? onPressed;
  final VoidCallback? onConfigure;
  final bool retainConfiguration;

  /// 已加入预报名队列且任务可取消（详情页 `automaticTask?.cancellable`）。
  /// 为真且报名未开始时，脚按原型排队分支显示「取消预报名」+
  /// 「报名未开启」，不再显示「预报名」/「立即报名」。
  final bool isQueued;
  final bool loading;
  final bool expanded;
  final bool resultPending;
  final DateTime? registrationOpensAt;
  final DateTime Function() now;

  /// 脚「取消预报名」按钮的回调（详情页取消队列任务）。
  final VoidCallback? onCancelAutomatic;

  @override
  State<SignupButton> createState() => _SignupButtonState();
}

class _SignupButtonState extends State<SignupButton> {
  final _primaryFocus = FocusNode();
  final _configurationFocus = FocusNode();

  @override
  void didUpdateWidget(covariant SignupButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.action == ActivityAction.configureEnrollment &&
        widget.state.action != ActivityAction.configureEnrollment &&
        _configurationFocus.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _primaryFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _primaryFocus.dispose();
    _configurationFocus.dispose();
    super.dispose();
  }

  /// 预报名按钮收窄后的固有宽：文案 13px w600 + 两侧 padding 各 14，
  /// 不低于 TextButton 默认最小宽 64。按当前 textScaler 量文案宽，
  /// 否则大字号下文案会在收窄后的按钮里换行。
  double _preRegNarrowWidth(BuildContext context) {
    final painter = TextPainter(
      text: const TextSpan(
        text: '预报名',
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width + 28;
    painter.dispose();
    return width < 64 ? 64 : width;
  }

  /// 主按钮收窄后的固有宽（报名未开始时主按钮禁用且窄）：按当前
  /// 倒计时文案实测宽 + 两侧 padding 各 14，不低于 64。倒计时每跳
  /// 文案长度会变，取当前文案实测值；父级按剩余宽度给「预报名」
  /// Expanded，倒计时变短时「预报名」自然变宽，不会留空。
  double _mainNarrowWidth(BuildContext context, String label) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width + 28;
    painter.dispose();
    return width < 64 ? 64 : width;
  }

  @override
  Widget build(BuildContext context) {
    final countingDown =
        widget.state.action == ActivityAction.configureEnrollment &&
        !widget.resultPending &&
        !widget.isQueued;
    return RegistrationCountdownClock.withRemaining(
      context,
      target: countingDown ? widget.registrationOpensAt : null,
      now: widget.now,
      builder: _buildActions,
    );
  }

  Widget _buildActions(BuildContext context, Duration openingRemaining) {
    final tokens = context.protoTokens;
    final state = widget.state;
    final loading = widget.loading;
    final onPressed = widget.onPressed;
    final configuring =
        state.action == ActivityAction.configureEnrollment &&
        !widget.resultPending;
    final showConfiguration =
        configuring ||
        (widget.retainConfiguration &&
            state.action == ActivityAction.enroll &&
            !widget.resultPending);
    final full =
        state.remainingSlots == 0 &&
        !state.isRegistered &&
        state.action != ActivityAction.configureEnrollment;
    // 用户 2026-11-20 22:49：配置态（报名未开始）主按钮文案实时跟随
    // 开启倒计时（与详情页倒计时行同格式），不再是 U5 的手动尝试入口。
    final label = widget.resultPending
        ? '查询结果'
        : configuring
        ? openingRemaining <= Duration.zero
              ? '立即报名'
              : '立即报名(${RegistrationCountdown.formatDuration(openingRemaining)})'
        : full
        ? '名额已满'
        : state.actionLabel;
    // 用户 2026-11-20 22:49（覆盖 U5）：配置态主按钮不可点，
    // 倒计时到 0 后由父级状态机切到报名中、可点；查询结果态仍可点。
    final primaryEnabled =
        widget.resultPending || (!configuring && !full && state.actionEnabled);
    // 08 只有主/次两档：报名类动作主按钮，其余次按钮。
    final isPrimary =
        state.action == ActivityAction.enroll ||
        state.action == ActivityAction.configureEnrollment;

    final primary = isPrimary
        ? ProtoDetailButton.primary(
            key: ValueKey((state.action, widget.resultPending)),
            focusNode: _primaryFocus,
            label: label,
            isLoading: loading,
            flex: false,
            onPressed: primaryEnabled ? onPressed : null,
          )
        : ProtoDetailButton.secondary(
            key: ValueKey((state.action, widget.resultPending)),
            focusNode: _primaryFocus,
            label: label,
            isLoading: loading,
            flex: false,
            onPressed: primaryEnabled ? onPressed : null,
          );
    // 原型排队分支：已加入预报名队列且报名未开始。左按钮是次按钮
    // 「取消预报名」（可点，取消队列），右按钮是禁用的主按钮
    // 「报名未开启」（固有宽）。08 排布：主按钮 Expanded、次按钮
    // flex:false——与未开始分支的两按钮各占一半不同，此处左按钮
    // Expanded、右按钮固有宽。
    final queued = widget.isQueued && configuring && !widget.resultPending;
    final cancelPre = ProtoDetailButton.secondary(
      focusNode: _configurationFocus,
      label: '取消预报名',
      flex: false,
      isLoading: loading,
      onPressed: widget.onCancelAutomatic,
    );
    final notOpen = ProtoDetailButton.primary(
      label: '报名未开启',
      onPressed: null,
      flex: false,
    );
    // 原型未开始分支：「预报名」是主按钮（金色），不是次按钮。
    final pre = ProtoDetailButton.primary(
      focusNode: _configurationFocus,
      label: '预报名',
      flex: false,
      isLoading: loading,
      // U6：只在配置态可点；开启后保留显示但 onPressed 为 null（不可点）。
      onPressed: configuring ? widget.onConfigure ?? onPressed : null,
    );
    // 原型已报名分支：绿点状态行，不画按钮。
    final registeredRow =
        state.action == ActivityAction.registered && !widget.resultPending;
    // 原型已报名可取消分支：两按钮——「取消报名」（次按钮）+
    // 「已报名」（主按钮禁用，固有宽）。
    final cancelRow =
        state.action == ActivityAction.cancelEnrollment &&
        !widget.resultPending;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 脚上方不再显示任何文字（用户 2026-11-20：旧实现脚上方文字
        // 加按钮非常丑，全部去掉；2026-11-21 #25：summary 与
        // progressLabel 也收进浮动提示组件 ProtoFloatingNotice，
        // 由详情页在内容区底部悬浮显示，见 `_buildContent` 的
        // floatingNotice）：队列信息由上方浮动提示卡片给，取消走脚
        // 按钮「取消预报名」；取消/刷新/重配的确认走 Toast。
        if (registeredRow)
          _RegisteredRow(tokens: tokens)
        else if (cancelRow)
          Row(
            children: [
              Expanded(child: primary),
              const SizedBox(width: AppSpacing.space2),
              ProtoDetailButton.primary(
                label: '已报名',
                onPressed: null,
                flex: false,
              ),
            ],
          )
        else if (queued)
          _QueuedRow(cancelPre: cancelPre, notOpen: notOpen)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final reduceMotion = MediaQuery.disableAnimationsOf(context);
              final labelStyle = const TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              );
              // 主按钮收窄后的固有宽（报名未开始时主按钮禁用且窄），
              // 不超过总宽 45%，保证「预报名」始终占主要空间。
              final mainNarrow = _mainNarrowWidth(context, label);
              final cappedMainNarrow = mainNarrow > constraints.maxWidth * 0.45
                  ? constraints.maxWidth * 0.45
                  : mainNarrow;
              // 「预报名」在配置态的宽（占主要空间）与收窄后的固有宽。
              final preWide =
                  constraints.maxWidth - AppSpacing.space2 - cappedMainNarrow;
              final preNarrow = _preRegNarrowWidth(context);
              return TweenAnimationBuilder<double>(
                // 单一 tween 驱动三态，切换态时从当前值平滑过渡、
                // 不重挂（用户 2026-11-20 22:49 的宽度规则）：
                // 0=只主按钮、1=配置态（预报名宽、主按钮窄且禁用）、
                // 2=保留态（预报名窄且禁用、主按钮宽）。挂载即起播。
                tween: Tween(
                  begin: 0,
                  end: showConfiguration ? (configuring ? 1 : 2) : 0,
                ),
                duration: reduceMotion
                    ? Duration.zero
                    : AppMotion.pageTransition,
                curve: AppMotion.enterCurve,
                builder: (context, value, _) {
                  final fraction = value.clamp(0, 1).toDouble();
                  // v 在 [0,1]：预报名以宽（preWide）为盒宽、靠 widthFactor
                  // 从 0 揭示出来——盒宽恒定，文案不换行（旧实现半宽同理）；
                  // [1,2]：盒宽从宽收窄到固有宽。
                  final preWidth = value <= 1
                      ? preWide
                      : preWide + (preNarrow - preWide) * (value - 1);
                  final gapWidth = AppSpacing.space2 * fraction;
                  final primaryWidth =
                      constraints.maxWidth - gapWidth - fraction * preWidth;
                  final labelWidth = primaryWidth - 28 - 1;
                  final painter = TextPainter(
                    text: TextSpan(text: label, style: labelStyle),
                    textDirection: Directionality.of(context),
                    locale: Localizations.maybeLocaleOf(context),
                  )..layout();
                  // 两个按钮共用缩放，预留一像素避免字体排版舍入后换行。
                  final maxScale = ((labelWidth) / painter.width)
                      .clamp(0.01, double.infinity)
                      .toDouble();
                  painter.dispose();
                  return MediaQuery.withClampedTextScaling(
                    maxScaleFactor: maxScale,
                    child: Row(
                      children: [
                        ClipRect(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: fraction,
                            child: SizedBox(
                              width: preWidth,
                              child: showConfiguration
                                  ? pre
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        ),
                        SizedBox(width: gapWidth),
                        Expanded(child: primary),
                      ],
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

/// 原型已报名状态行（08 `_buildStickyFooter` 的 registered 分支：
/// 绿点 + 「已报名」+「签到操作以批次状态为准」，居中，最小高 24）。
class _RegisteredRow extends StatelessWidget {
  const _RegisteredRow({required this.tokens});
  final ProtoTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: tokens.detailRegisteredDot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            '已报名',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.detailRegistered,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            '签到操作以批次状态为准',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 10,
              color: tokens.detailRegisteredSmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// 原型排队分支的脚（08 `_buildStickyFooter` 的 isQueued 分支）：
/// 「取消预报名」Expanded + 「报名未开启」固有宽。挂载时「报名未开启」
/// 从 0 宽揭示出来——与未开始分支的 0→1 分裂同一手法。
class _QueuedRow extends StatelessWidget {
  const _QueuedRow({required this.cancelPre, required this.notOpen});
  final Widget cancelPre;
  final Widget notOpen;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduceMotion ? Duration.zero : AppMotion.pageTransition,
      curve: AppMotion.enterCurve,
      builder: (context, value, _) {
        final fraction = value.clamp(0, 1).toDouble();
        return Row(
          children: [
            Expanded(child: cancelPre),
            SizedBox(width: AppSpacing.space2 * fraction),
            ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: fraction,
                child: notOpen,
              ),
            ),
          ],
        );
      },
    );
  }
}
