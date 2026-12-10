// 设置页（阶段三批 2 按 08 `lib/pages/settings_page.dart` 重建）。
//
// 视觉：53px 自定义标题栏、分组标题金色竖线、68px 设置行（36px 图标底 +
// 标题/副标题/值/chevron）、08 弹窗容器。行与行为全部保留：外观设置、
// 微信版本、Debug 网络检查器、隐私与权限、关于、登录信息/退出登录
// （含「确定要退出当前账号吗？」确认框）。
// 分组结构沿用正式项目（偏好设置/设备信息模拟/开发者功能/隐私/关于/
// 账号），08 只有偏好/隐私与关于/账号三组——正式项目多出的分组与行
// 是真实业务，不得为贴合原型删掉。
//
// 用户 2026-11-20：组标题下的说明移到对应选项的副标题处（偏好设置→
// 外观设置、设备信息模拟→微信版本、隐私→隐私与权限），账号与开发者
// 功能的组说明直接删除；「登录状态」行删除（原型里没有），「登录信息」
// 行可点，弹框显示当前登录信息（OpenId + 学号，08 同款）。

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/identity_formatter.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/user_provider.dart';
import '../../../privacy/presentation/privacy_pages.dart';
import '../providers/settings_provider.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/theme_mode_sheet.dart';
import '../widgets/wechat_version_dialog.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _loggingOut = false;
  bool _confirmingLogout = false;

  Future<void> _confirmLogout() async {
    if (_confirmingLogout || _loggingOut) return;
    _confirmingLogout = true;
    final tokens = context.protoTokens;
    try {
      final confirmed = await showSettingsDialog<bool>(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 37,
                  height: 37,
                  decoration: BoxDecoration(
                    // dark.css 无覆盖规则，深色仍用浅色值。
                    color: tokens.settingsLogoutIconFill,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: ProtoIcon(
                    'logout',
                    size: 19,
                    color: tokens.settingsLogoutIconText,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '退出登录',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 24 / 16,
                    color: tokens.settingsModalInk,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 20),
              child: Text(
                '待执行的预报名任务将停止，已执行预报名的活动不受影响。确定要退出登录吗？',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 13,
                  height: 1.75,
                  color: tokens.settingsModalInk,
                ),
              ),
            ),
            settingsDialogActions(
              context,
              secondaryLabel: '取消',
              onSecondary: () => Navigator.of(context).pop(false),
              primaryLabel: '确认退出',
              primaryColor: tokens.settingsDanger,
              onPrimary: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      );
      if (mounted && confirmed == true) await _logout();
    } finally {
      _confirmingLogout = false;
    }
  }

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    try {
      await ref.read(authProvider.notifier).logout();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  /// 登录信息弹窗（08 `_showAccountDialog` 同款：OpenId + 学号两行，
  /// OpenId 与行内一致用脱敏值，学号缺失显示「未提供」。
  Future<void> _showLoginInfoDialog(
    BuildContext context, {
    required String openId,
    required String? studyNumber,
  }) async {
    final tokens = context.protoTokens;
    final studyNumberText = studyNumber?.trim();
    await showSettingsDialog<void>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          settingsDialogHeader(context, '登录信息'),
          Container(
            margin: const EdgeInsets.only(top: 17),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.settingsModalLine)),
            ),
            child: Column(
              children: [
                _LoginInfoRow(
                  icon: 'id',
                  label: 'OpenId',
                  value: maskIdentity(openId),
                ),
                _LoginInfoRow(
                  icon: 'school',
                  label: '学号',
                  value: studyNumberText == null || studyNumberText.isEmpty
                      ? '未提供'
                      : studyNumberText,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 17),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  // 左右对称 padding：之前左 12 右 0，文本在按钮内偏左，
                  // 点按水波纹盖满按钮时两边不对称一眼可见（用户 2026-11-20
                  // 真机反馈）。改对称后文本在水波纹内水平居中。
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  '关闭',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.settingsModalAccent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).asData?.value;
    final themeMode = ref.watch(settingsProvider).asData?.value;
    final wechatVersion = ref.watch(wechatVersionProvider).asData?.value;
    final openId = user?.openId?.trim();
    final tokens = context.protoTokens;
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    return Scaffold(
      backgroundColor: tokens.settingsViewBg,
      // 自定义头部（无 AppBar）须用 SafeArea 顶开状态栏，否则标题
      // 伸进状态栏重叠；头部本身透明，留白即页面底色，无断色。
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, tokens),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  narrow ? 16 : 21,
                  15,
                  narrow ? 16 : 21,
                  26,
                ),
                child: ContentWidth(
                  maxWidth: 900,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSection(
                        context,
                        tokens,
                        title: '偏好设置',
                        rows: [
                          _SettingsRow(
                            key: const Key('appearanceSettingsItem'),
                            icon: 'sun',
                            title: '外观设置',
                            sub: '调整应用外观',
                            value: _themeModeLabel(themeMode),
                            onTap: () => showModalBottomSheet<void>(
                              context: context,
                              // 原型 `.s-overlay.is-sheet` 在设置视图内。
                              useRootNavigator: false,
                              isScrollControlled: true,
                              enableDrag: false,
                              backgroundColor: Colors.transparent,
                              barrierColor: tokens.settingsOverlayBg,
                              builder: (_) => const ThemeModeSheet(),
                            ),
                          ),
                        ],
                      ),
                      _buildSection(
                        context,
                        tokens,
                        title: '设备信息模拟',
                        rows: [
                          _SettingsRow(
                            key: const Key('wechatVersionSettingsItem'),
                            icon: 'phoneSettings',
                            title: '微信版本',
                            sub: '自定义参与请求的微信版本',
                            value: wechatVersion ?? '正在读取…',
                            onTap: wechatVersion == null
                                ? null
                                : () => showDialog<void>(
                                    context: context,
                                    barrierDismissible: true,
                                    barrierColor: tokens.settingsOverlayBg,
                                    builder: (_) => WechatVersionDialog(
                                      initialVersion: wechatVersion,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      if (kDebugMode)
                        _buildSection(
                          context,
                          tokens,
                          title: '开发者功能',
                          rows: [
                            _SettingsRow(
                              icon: 'activity',
                              title: '网络请求调试',
                              sub: '查看 API 请求、响应与耗时',
                              onTap: () =>
                                  context.push(RouteNames.networkInspector),
                            ),
                          ],
                        ),
                      _buildSection(
                        context,
                        tokens,
                        title: '隐私',
                        rows: [
                          _SettingsRow(
                            key: const Key('privacySettingsItem'),
                            icon: 'shieldSettings',
                            title: '隐私与权限',
                            sub: '管理信息使用与系统权限',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PrivacySettingsPage(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      _buildSection(
                        context,
                        tokens,
                        title: '关于',
                        rows: [
                          _SettingsRow(
                            key: const Key('aboutSettingsItem'),
                            icon: 'info',
                            title: '关于指尖派Pro',
                            sub: '版本、项目信息与开源许可',
                            onTap: () => context.push(RouteNames.about),
                          ),
                        ],
                      ),
                      _buildSection(
                        context,
                        tokens,
                        title: '账号',
                        rows: [
                          if (openId != null && openId.isNotEmpty)
                            _SettingsRow(
                              key: const Key('loginInfoSettingsItem'),
                              icon: 'idSettings',
                              title: '登录信息',
                              value: maskIdentity(openId),
                              onTap: () => _showLoginInfoDialog(
                                context,
                                openId: openId,
                                studyNumber: user?.studyNumber,
                              ),
                            ),
                          _SettingsRow(
                            key: const Key('logoutSettingsItem'),
                            icon: 'logout',
                            title: _loggingOut ? '正在退出…' : '退出登录',
                            sub: '退出当前已登录账号',
                            destructive: true,
                            trailing: _loggingOut
                                ? const AppLoading(
                                    variant: AppLoadingVariant.inline,
                                  )
                                : null,
                            onTap: _loggingOut ? null : _confirmLogout,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ProtoTokens tokens) {
    return Container(
      height: 53,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Align(
              alignment: Alignment.centerLeft,
              // 原型 `.s-head button{margin-left:-8px}`。
              child: Transform.translate(
                offset: const Offset(-8, 0),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const ProtoIcon('back', size: 22),
                    color: tokens.loginInk,
                    padding: EdgeInsets.zero,
                    tooltip: '返回',
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              '设置',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                height: 1.3,
                letterSpacing: 0.02 * 17,
                color: tokens.loginInk,
              ),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    ProtoTokens tokens, {
    required String title,
    String? subtitle,
    required List<_SettingsRow> rows,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 13,
                decoration: BoxDecoration(
                  color: tokens.settingsSectionMark,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 20 / 13,
                  letterSpacing: 0.02 * 13,
                  color: tokens.loginInk,
                ),
              ),
            ],
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(left: 11, top: 4),
              child: Text(
                subtitle,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  height: 1.4,
                  color: tokens.settingsMuted,
                ),
              ),
            ),
          const SizedBox(height: 9),
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.settingsLine)),
            ),
            child: Column(children: rows),
          ),
        ],
      ),
    );
  }

  static String _themeModeLabel(ThemeMode? mode) => switch (mode) {
    ThemeMode.light => '浅色模式',
    ThemeMode.dark => '深色模式',
    _ => '跟随系统',
  };
}

/// 设置行（原型 `.s-row`）。
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.sub,
    this.value,
    this.trailing,
    this.destructive = false,
    this.onTap,
  });

  final String icon;
  final String title;
  final String? sub;
  final String? value;
  final Widget? trailing;
  final bool destructive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    final endChildren = <Widget>[];
    final badge = trailing;
    if (badge != null) endChildren.add(badge);
    final text = value;
    if (text != null) {
      endChildren.add(
        Container(
          constraints: BoxConstraints(maxWidth: narrow ? 92 : 112),
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              color: tokens.settingsMuted,
            ),
          ),
        ),
      );
    }
    if (onTap != null && !destructive) {
      // 原型 `.s-chevron{margin-left:-5px}`：与值/文案之间留 7px。
      endChildren.add(
        Padding(
          padding: const EdgeInsets.only(left: 7),
          child: ProtoIcon('chevron', size: 15, color: tokens.settingsChevron),
        ),
      );
    }
    final row = Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.settingsLine)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: destructive
                  ? tokens.settingsDestructiveIconFill
                  : tokens.settingsIconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: ProtoIcon(
              icon,
              size: 18,
              color: destructive
                  ? tokens.settingsDestructiveIconText
                  : tokens.settingsAccent,
            ),
          ),
          SizedBox(width: narrow ? 9 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: destructive
                        ? tokens.settingsDestructiveTitle
                        : tokens.loginInk,
                  ),
                ),
                if (sub != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      sub!,
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: narrow ? 10.5 : 11,
                        height: 1.35,
                        color: tokens.settingsMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ...endChildren,
        ],
      ),
    );
    final tapHandler = onTap;
    if (tapHandler == null) return row;
    return InkWell(onTap: tapHandler, child: row);
  }
}

/// 登录信息弹窗里的信息行（08 `_infoRow` 同款：33px 图标底 + 54px 标签 +
/// 右对齐加粗值，行高 61，行间底边线）。
class _LoginInfoRow extends StatelessWidget {
  const _LoginInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      constraints: const BoxConstraints(minHeight: 61),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.settingsModalLine)),
      ),
      child: Row(
        children: [
          Container(
            width: 33,
            height: 33,
            decoration: BoxDecoration(
              color: tokens.settingsModalIconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: ProtoIcon(icon, size: 18, color: tokens.settingsModalAccent),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 54,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                color: tokens.settingsModalMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: tokens.settingsModalInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
