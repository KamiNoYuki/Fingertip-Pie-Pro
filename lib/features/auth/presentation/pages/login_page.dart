// 登录页（阶段三批 2 按 08 `lib/pages/login_page.dart` 重建；
// 旧版 LoginDesign / LoginDesktopScene / 桌面场景已删除）。
//
// 视觉：雾光三团（见 `login_fog.dart`）+ 玻璃卡片（波浪描边 clipper，
// 半透明填充 + BackdropFilter blur 20；用户 2026-11-20 决定 A，
// 接受每帧模糊开销，推翻 08 的性能取舍）；单栏居中 maxWidth 400，
// 所有宽度同一布局。
//
// 眼睛图标（用户 2026-11-19 明确指定，与原型映射相反，是有意偏离）：
// 明文显示时 eyeOff、密文显示时 eye（图标表示可执行的操作）。
//
// 同意勾选（用户 2026-11-20 决定，取代首屏 Gate）：登录按钮仅在
// OpenId、密码、勾选同意三者都满足时可点；勾选即记录版本化同意、
// 取消勾选即撤回（与 Gate 的 agree/withdraw 同语义，见 P02 闭合表）。
// 校验文案与旧版 Form validators 一致（`请输入 OpenId` /
// `请输入智慧移通登录密码`），但按 08 由 _submit 直接算出并显示在
// 卡片内联错误行——Form 校验的错误文本会撑破 08 的 49px 固定字段。

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../privacy/data/privacy_repository.dart';
import '../../../privacy/presentation/privacy_pages.dart';
import '../../data/models/saved_login_identity.dart';
import '../providers/auth_provider.dart';
import '../widgets/login_fog.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  static const _fieldHorizontalInset = 12.0;

  final _openId = TextEditingController();
  final _password = TextEditingController();
  final _openIdFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _openIdKey = GlobalKey();
  final _passwordKey = GlobalKey();
  final _scrollController = ScrollController();
  late final ProviderSubscription<AsyncValue<SavedLoginIdentity?>>
  _savedIdentitySubscription;
  bool _savedIdentityHandled = false;
  bool _hasSavedIdentity = false;
  bool _showPassword = false;
  bool _savingConsent = false;
  String? _error;

  bool get _consent =>
      ref.read(privacyChoicesProvider).asData?.value.policy == true;
  bool get _canChangeConsent =>
      !_savingConsent &&
      !ref.read(privacyChoicesProvider).isLoading &&
      !ref.read(authProvider).isLoading;

  bool get _hasOpenId => _openId.text.trim().isNotEmpty;
  bool get _hasPassword => _password.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _openId.addListener(_onInputChanged);
    _password.addListener(_onInputChanged);
    _openIdFocus.addListener(_onOpenIdFocusChanged);
    _passwordFocus.addListener(_onPasswordFocusChanged);
    _savedIdentitySubscription = ref.listenManual(
      savedLoginIdentityProvider,
      (_, next) => next.whenData(_applySavedIdentity),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _openId.removeListener(_onInputChanged);
    _password.removeListener(_onInputChanged);
    _openId.dispose();
    _password.dispose();
    _openIdFocus.dispose();
    _passwordFocus.dispose();
    _scrollController.dispose();
    _savedIdentitySubscription.close();
    super.dispose();
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _onConsentTap() async {
    if (!_canChangeConsent) return;
    final next = !_consent;
    setState(() => _savingConsent = true);
    try {
      final controller = ref.read(privacyChoicesProvider.notifier);
      if (next) {
        await controller.acceptPolicy();
      } else {
        await controller.withdrawPolicy();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法保存选择，请重试。')));
      }
    } finally {
      if (mounted) setState(() => _savingConsent = false);
    }
  }

  void _applySavedIdentity(SavedLoginIdentity? identity) {
    if (_savedIdentityHandled ||
        !mounted ||
        identity == null ||
        _openId.text.isNotEmpty ||
        _password.text.isNotEmpty) {
      return;
    }
    _savedIdentityHandled = true;
    _openId.text = identity.openId;
    _password.text = identity.password;
    setState(() => _hasSavedIdentity = true);
  }

  void _onOpenIdFocusChanged() {
    if (_openIdFocus.hasFocus) _ensureFocusedFieldVisible(_openIdKey);
  }

  void _onPasswordFocusChanged() {
    if (_passwordFocus.hasFocus) {
      _ensureFocusedFieldVisible(_passwordKey);
    }
  }

  void _ensureFocusedFieldVisible(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = key.currentContext;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.2,
        // Apply the adjustment in the same frame as the keyboard inset change.
        // An animated scroll can leave the focused field under the keyboard
        // during the first layout frame on small screens.
        duration: Duration.zero,
        curve: Curves.easeOut,
      );
    });
  }

  /// 旧版 Form validators 的校验逻辑与文案（保留）；按 08 由 _submit
  /// 直接调用，结果显示在卡片内联错误行。
  String? _validateOpenId(String? value) =>
      value == null || value.trim().isEmpty ? '请输入 OpenId' : null;

  String? _validatePassword(String? value) =>
      value == null || value.trim().isEmpty ? '请输入智慧移通登录密码' : null;

  void _submit() {
    if (!_canChangeConsent) return;
    final error =
        _validateOpenId(_openId.text) ??
        _validatePassword(_password.text) ??
        (_consent ? null : '请先阅读并同意隐私政策');
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _error = null);
    _login();
  }

  /// 原型 input 事件：手输即清除错误。
  void _onFieldChanged(String _) {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _login() async {
    if (!_canChangeConsent || !_hasOpenId || !_hasPassword || !_consent) {
      return;
    }
    FocusScope.of(context).unfocus();
    // Capture the app-level messenger before the router leaves this page.
    final messenger = ScaffoldMessenger.of(context);
    final success = await ref
        .read(authProvider.notifier)
        .login(openId: _openId.text, password: _password.text);
    if (success && messenger.mounted) {
      messenger.clearSnackBars();
      messenger.showSnackBar(const SnackBar(content: Text('登录成功，欢迎回来。')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    ref.watch(privacyChoicesProvider);
    final tokens = context.protoTokens;
    final media = MediaQuery.of(context);
    if (media.viewInsets.bottom > 0) {
      if (_openIdFocus.hasFocus) _ensureFocusedFieldVisible(_openIdKey);
      if (_passwordFocus.hasFocus) {
        _ensureFocusedFieldVisible(_passwordKey);
      }
    }
    return Scaffold(
      backgroundColor: tokens.loginScrollBg,
      body: Stack(
        children: [
          // `.login-mist`（z-index 0）：雾光层盖住整个登录滚动区。
          const Positioned.fill(child: LoginFog()),
          // `.login-preview`（z-index 1）：内容垂直居中。雾光层全屏铺底，
          // 内容用 SafeArea 顶开状态栏（卡片顶部 24px 内边距在刘海/挖孔
          // 屏上会伸进状态栏）。
          Positioned.fill(
            child: SafeArea(
              top: true,
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    controller: _scrollController,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 24, 18, 28),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 400),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildCard(context, auth, tokens),
                                _buildConsent(context, tokens),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    AsyncValue<Object?> auth,
    ProtoTokens tokens,
  ) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final busy = auth.isLoading;
    // 登录按钮仅在账号、密码、勾选同意三者都满足时可点（用户 2026-11-20 定）。
    final enabled = _canChangeConsent && _hasOpenId && _hasPassword && _consent;
    final error =
        _error ??
        (auth.hasError
            ? (auth.error is ApiException
                  ? (auth.error as ApiException).message
                  : '登录失败，请稍后重试。')
            : null);
    // 按缺失项依次提示，让用户知道按钮为什么还不能点。
    final hint = busy
        ? '正在连接账号与课表'
        : !_hasOpenId
        ? '请填写 OpenId'
        : !_hasPassword
        ? '请填写智慧移通密码'
        : !_consent
        ? '请阅读并同意隐私政策'
        : _hasSavedIdentity
        ? '已填入上次登录信息'
        : '账号已填写，开启校园精彩';
    return Stack(
      children: [
        // `.login-card-glass`：BackdropFilter(blur 20) 还原原型磨砂。
        // 2-6（用户 2026-11-20 决定 A）：接受每帧模糊开销，推翻 08
        // 「不用 BackdropFilter」的性能取舍——雾光在持续动画，
        // BackdropFilter 会在背景每帧重绘时重新采样模糊整块卡片区域。
        // 原型还有 saturate(1.1)，无 Flutter 直接等价物，略去
        // （blur 是主导效果）。
        Positioned.fill(
          child: ClipPath(
            clipper: _LoginCardClipper(),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(color: tokens.loginGlassFill),
            ),
          ),
        ),
        // `.login-card-shape`：1px 波浪描边 + 浅色 drop-shadow。
        Positioned.fill(
          child: CustomPaint(
            painter: _LoginCardOutlinePainter(
              color: tokens.loginOutline,
              shadowColor: dark ? null : tokens.loginShadow,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // .login-accent{width:32px;height:4px}。
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.loginAccentBar,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 17),
              Text(
                '欢迎回来',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  letterSpacing: 0.02 * 23,
                  color: tokens.loginInk,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '登录OpenId，发现更多校园精彩',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 12,
                  height: 1.5,
                  color: tokens.loginMuted,
                ),
              ),
              const SizedBox(height: 24),
              _buildField(
                tokens: tokens,
                icon: 'id',
                controller: _openId,
                focusNode: _openIdFocus,
                visibilityKey: _openIdKey,
                fieldKey: const Key('openIdField'),
                hint: 'OpenId',
                obscure: false,
                disabled: busy,
                inputAction: TextInputAction.next,
                autofillHint: AutofillHints.username,
                onSubmitted: (_) => _passwordFocus.requestFocus(),
                suffix: _buildOpenIdHelp(dark),
              ),
              const SizedBox(height: 10),
              _buildField(
                tokens: tokens,
                icon: 'lock',
                controller: _password,
                focusNode: _passwordFocus,
                visibilityKey: _passwordKey,
                fieldKey: const Key('passwordField'),
                hint: '智慧移通密码',
                obscure: !_showPassword,
                disabled: busy,
                inputAction: TextInputAction.done,
                autofillHint: AutofillHints.password,
                trailingInset: 0,
                onSubmitted: (_) {
                  if (enabled) _submit();
                },
                suffix: Opacity(
                  // 原型 `.login-field button:disabled{opacity:.55}`。
                  opacity: busy ? 0.55 : 1,
                  child: IconButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => _showPassword = !_showPassword),
                    // 用户 2026-11-19 指定：明文态 eyeOff、密文态
                    // eye（与新版原型映射相反，是有意偏离）。
                    icon: ProtoIcon(_showPassword ? 'eyeOff' : 'eye', size: 18),
                    color: tokens.loginMuted,
                    padding: const EdgeInsetsDirectional.only(
                      end: _fieldHorizontalInset,
                    ),
                    alignment: AlignmentDirectional.centerEnd,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      overlayColor: Colors.transparent,
                      splashFactory: NoSplash.splashFactory,
                    ),
                    tooltip: _showPassword ? '隐藏密码' : '显示密码',
                  ),
                ),
              ),
              if (error != null)
                Padding(
                  // 表单 gap 10px（`.u-login-form{gap:10px}`）。
                  padding: const EdgeInsets.fromLTRB(1, 10, 1, 0),
                  child: Text(
                    error,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 11,
                      height: 1.45,
                      color: tokens.loginError,
                    ),
                  ),
                ),
              // 错误行与按钮间距与无错误时一致取 24（11 版表单 gap + 按钮上边距；
              // 原先错误态只给了 14，按钮上移 10px）。
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: AppButton(
                  key: const Key('loginButton'),
                  label: busy ? '正在登录' : '登录',
                  semanticLabel: busy ? '正在登录' : '登录',
                  isLoading: busy,
                  loadingLabel: '正在登录',
                  loadingSize: 14,
                  expanded: true,
                  onPressed: enabled ? _submit : null,
                  backgroundColor: tokens.loginSubmit,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: busy
                      ? tokens.loginSubmitLoading
                      : tokens.loginSubmitDisabledFill,
                  disabledForegroundColor: busy
                      ? Colors.white
                      : tokens.loginSubmitDisabledText,
                  borderRadius: BorderRadius.circular(9),
                  // 08 提交标签：14px w650（≈ w600）+ 原型字体。主题 labelLarge
                  // 的 fontFamilyFallback 在测试环境无可用字体时会画成方块，
                  // 故此处显式指定（见批 2 报告）。
                  labelStyle: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFamily: ProtoTokens.fontFamily,
                  ),
                ),
              ),
              // 按钮与状态文本之间补表单 gap 10px
              //（原型 .u-login-form{gap:10px}）。
              const SizedBox(height: 10),
              SizedBox(
                height: 16,
                child: Center(
                  child: Text(
                    hint,
                    key: _hasSavedIdentity
                        ? const Key('savedLoginIdentityHint')
                        : const Key('loginHintText'),
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 11,
                      height: 16 / 11,
                      color: tokens.loginMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ProtoIcon(
                    'shield',
                    key: const Key('loginPrivacyIcon'),
                    size: 14,
                    color: tokens.loginMuted,
                  ),
                  const SizedBox(width: 6),
                  // 批 7：2.0 倍字号 + 320px 下提示文案会溢出 124px。
                  // 行高不限、页面可滚动，包 Flexible 让文案换行而不是
                  // 被截断；1.0 倍字号下仍单行，外观不变。
                  Flexible(
                    child: Text(
                      '凭据加密保存，登录时发送至相应服务',
                      key: const Key('loginPrivacyText'),
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 10,
                        height: 1.5,
                        color: tokens.loginMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOpenIdHelp(bool dark) {
    const inputToDividerGap = 7.0;
    const dividerToHelpGap = 5.0;
    final color = dark ? const Color(0xFFD5B893) : const Color(0xFF805A2D);
    final style = TextButton.styleFrom(
      foregroundColor: color,
      splashFactory: NoSplash.splashFactory,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsetsDirectional.only(start: dividerToHelpGap),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(
        fontFamily: ProtoTokens.fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: inputToDividerGap),
        Container(width: 1, height: 13, color: color.withValues(alpha: 0.30)),
        Flexible(
          child: TextButton(
            onPressed: () => context.push(RouteNames.openIdGuide),
            style: style.copyWith(
              overlayColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.pressed)
                    ? Colors.transparent
                    : style.overlayColor?.resolve(states),
              ),
            ),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text('如何获取?', maxLines: 1, semanticsLabel: '如何获取 OpenID？'),
            ),
          ),
        ),
      ],
    );
  }

  /// `.login-consent`：15×15 复选框 + “我已阅读并同意《隐私政策与
  /// 第三方SDK》”（书名号部分金色、可点进隐私页）。
  /// 勾选是登录的前提（用户 2026-11-20 定）：按钮仅在账号、密码、
  /// 勾选都满足时可点。文案整行粗体；文字点击无水波纹（不用
  /// TextButton，改用 GestureDetector）。
  Widget _buildConsent(BuildContext context, ProtoTokens tokens) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Semantics(
            label: '同意隐私政策与第三方 SDK',
            checked: _consent,
            enabled: _canChangeConsent,
            child: GestureDetector(
              key: const ValueKey('login-consent'),
              onTap: _canChangeConsent ? _onConsentTap : null,
              child: Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  color: _consent
                      ? tokens.loginConsentChecked
                      : tokens.loginConsentBoxFill,
                  border: Border.all(
                    color: _consent
                        ? tokens.loginConsentChecked
                        : tokens.loginConsentBorder,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: _consent
                    ? CustomPaint(painter: _ConsentCheckPainter())
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 7),
          // 批 7：同上，2.0 倍字号 + 320px 下同意文案溢出 138px；
          // 包 Flexible 换行，1.0 倍字号下仍单行。
          Flexible(
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PrivacyPolicyPage(),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                      color: tokens.loginMuted,
                    ),
                    children: [
                      const TextSpan(text: '我已阅读并同意'),
                      TextSpan(
                        text: '《隐私政策与第三方SDK》',
                        style: TextStyle(color: tokens.loginConsentGold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required ProtoTokens tokens,
    required String icon,
    required TextEditingController controller,
    required FocusNode focusNode,
    required GlobalKey visibilityKey,
    required Key fieldKey,
    required String hint,
    required bool obscure,
    required bool disabled,
    required TextInputAction inputAction,
    required String autofillHint,
    required ValueChanged<String> onSubmitted,
    Widget? suffix,
    double trailingInset = _fieldHorizontalInset,
  }) {
    return KeyedSubtree(
      key: visibilityKey,
      child: AnimatedBuilder(
        // FocusNode 是 ChangeNotifier：聚焦变化时只重建边框/阴影，
        // 输入框本体经 child 传入不重建（11 版 `.u-input:focus-within`）。
        animation: focusNode,
        builder: (context, child) {
          // 禁用态不显示聚焦态。
          final focused = focusNode.hasFocus && !disabled;
          return Container(
            height: 49,
            padding: EdgeInsetsDirectional.fromSTEB(
              _fieldHorizontalInset,
              0,
              trailingInset,
              0,
            ),
            decoration: BoxDecoration(
              color: disabled
                  ? tokens.loginFieldDisabledFill
                  : tokens.loginFieldFill,
              border: Border.all(
                color: focused
                    ? tokens.loginFieldFocusBorder
                    : tokens.loginFieldBorder,
              ),
              borderRadius: BorderRadius.circular(9),
              // 11 版 `box-shadow: 0 0 0 2px 金色 13%`。
              boxShadow: focused
                  ? [
                      BoxShadow(
                        color: tokens.loginFieldFocusBorder.withValues(
                          alpha: 0.13,
                        ),
                        blurRadius: 0,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: child,
          );
        },
        child: Opacity(
          opacity: disabled ? 0.7 : 1,
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                ProtoIcon(icon, size: 18, color: tokens.loginFieldIcon),
                const SizedBox(width: 9),
                Expanded(
                  child: TextField(
                    key: fieldKey,
                    controller: controller,
                    focusNode: focusNode,
                    obscureText: obscure,
                    enabled: !disabled,
                    onChanged: _onFieldChanged,
                    autofillHints: [autofillHint],
                    autocorrect: false,
                    enableSuggestions: false,
                    smartDashesType: SmartDashesType.disabled,
                    smartQuotesType: SmartQuotesType.disabled,
                    textCapitalization: TextCapitalization.none,
                    textInputAction: inputAction,
                    onSubmitted: onSubmitted,
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 13,
                      color: tokens.loginInk,
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 13,
                        color: tokens.loginMuted,
                      ),
                      // 外层 Container 已画 49px 圆角框；主题的
                      // inputDecorationTheme（filled + OutlineInputBorder）
                      // 会在里面再套一个带填充的输入框，造成「框中框」。
                      // 全部边框置空、填充关掉，只留外层 Container 的框。
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (suffix != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth / 2,
                    ),
                    child: suffix,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 波浪卡片形状（原型 `.login-card-shape` 的 clipPath / outline path，
// viewBox 1000×1000 的相对坐标等比换算；Q 为二次贝塞尔）。
// ---------------------------------------------------------------------------

Path _loginCardPath(Size size) {
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(0.03 * w, 0.004 * h)
    ..lineTo(0.8 * w, 0.049 * h)
    ..quadraticBezierTo(0.875 * w, 0.054 * h, 0.97 * w, 0.04 * h)
    ..quadraticBezierTo(1.0 * w, 0.035 * h, 1.0 * w, 0.07 * h)
    ..lineTo(1.0 * w, 0.97 * h)
    ..quadraticBezierTo(1.0 * w, 1.0 * h, 0.97 * w, 1.0 * h)
    ..lineTo(0.03 * w, 1.0 * h)
    ..quadraticBezierTo(0.0, 1.0 * h, 0.0, 0.97 * h)
    ..lineTo(0.0, 0.034 * h)
    ..quadraticBezierTo(0.0, 0.004 * h, 0.03 * w, 0.004 * h)
    ..close();
}

class _LoginCardClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _loginCardPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _LoginCardOutlinePainter extends CustomPainter {
  const _LoginCardOutlinePainter({required this.color, this.shadowColor});

  final Color color;
  final Color? shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _loginCardPath(size);
    // drop-shadow(0 4px 8px #33261b0d)，仅浅色；深色原型 filter:none。
    final shadow = shadowColor;
    if (shadow != null) {
      canvas.save();
      canvas.translate(0, 4);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = shadow
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4),
      );
      canvas.restore();
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _LoginCardOutlinePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.shadowColor != shadowColor;
  }
}

/// 同意勾选的白色对勾（原型 `input:checked::after`：7×4 白色勾，
/// 1.5px 描边，-45°）。
class _ConsentCheckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(3.5, 7.5)
        ..lineTo(6, 10)
        ..lineTo(11, 4.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
