// 隐私页（阶段三批 5 按 08 `extra_page.dart` 重建）。
//
// PrivacySettingsPage：08 `_buildPrivacy` 视觉（盾牌 intro 卡 +
// 「隐私」「系统权限」两组 ExtraRow）；真实逻辑全保留（实时权限状态、
// 撤回流程、队列取消、系统设置跳转）。U19 改名（验收清单 2026-11-18
// 整改，正式项目漏同步）：「撤回隐私政策同意」→「撤回隐私政策授权」
//（行标题、弹窗标题、提示文案），「撤回位置使用同意？」→
//「撤回定位权限授权」；撤回确认弹窗用批 2 `settings_dialog` 容器风格。
// PrivacyPolicyPage：08 `_buildPolicy` 视觉（页头 + 7 节正文）；
// 08 的「摘要 · 非正式政策」副标题与摘要提示框已删，副标题沿用真实
// 版本行「版本：2026-11-07 · 请在使用前阅读」（决策表 #5）。
// PrivacyGate 已删（用户 2026-11-20 决定：首屏直进登录页，不再设
// 隐私同意屏；同意改由登录页勾选框把关，见 login_page.dart 与 P02 闭合表）。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_names.dart';
import '../../../app/theme/proto_tokens.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/external_link_service.dart';
import '../../../core/widgets/content_width.dart';
import '../../activity/presentation/providers/android_location_service.dart';
import '../../activity/presentation/providers/activity_registration_queue_provider.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../settings/presentation/widgets/extra_widgets.dart';
import '../../settings/presentation/widgets/settings_dialog.dart';
import '../data/privacy_repository.dart';

List<(String, String)> _buildPolicySections(String contactEmail) {
  final email = contactEmail.trim();
  final aboutText = email.isEmpty
      ? '指尖派Pro 是个人独立开发的校园工具。隐私与反馈问题可通过项目开源仓库联系开发者。'
      : '指尖派Pro 是个人独立开发的校园工具。隐私问题联系邮箱：$email。';
  return <(String, String)>[
    ('关于本工具', aboutText),
    (
      '相机与二维码',
      '使用扫码签到时，经您选择并取得系统相机权限后，应用使用相机识别活动二维码。相机画面在设备上处理；识别出的活动和签到数据用于相关活动请求。可在系统设置中关闭相机权限。',
    ),
    (
      '登录与课表',
      '使用登录功能时，OpenId 会发送给活动服务；学号和密码用于连接智慧移通课表服务。上次成功登录的 OpenId、密码及会话凭据使用设备安全存储保存；退出登录会清除会话令牌，保留上次成功登录信息用于填充。',
    ),
    (
      '活动与用户资料',
      '活动、报名和签到签退功能会向活动服务发送处理该功能所需的信息。活动要求签退作品时，您可选取文件、相册照片或拍照，提交时应用将上传您选中的作品和文件名，并发送评价内容。应用可能在本机缓存当前用户资料，用于页面展示。服务端保存期限、删除和处理规则以相应服务提供方的实际规则为准，目前尚未核实。',
    ),
    (
      '位置与第三方 SDK',
      '使用 Android 定位签到时，经单独同意并取得系统权限后，应用使用高德开放平台定位 SDK 获取设备位置，并向活动服务提交经纬度以完成签到。SDK 提供方为北京高德图强科技有限公司。高德 SDK 可能处理经纬度、IP、GNSS、网络及 Wi-Fi 信息、基站、传感器、设备与系统信息，具体取决于设备和权限。',
    ),
    (
      '您的选择',
      '您可以在“设置 → 隐私与权限”撤回位置处理授权，也可在系统设置更改定位权限。撤回后定位签到不可用，不会自动撤回已提交给服务端的数据。其他个人信息查询或删除问题可通过上述方式联系开发者；第三方服务已接收的数据需按其实际规则处理。',
    ),
    ('诊断与保存', '调试版本的网络检查器会在设备内记录部分请求和响应，敏感字段会脱敏；实际服务端保存期限及第三方处理期限尚待核实。'),
  ];
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key, this.contactEmail});

  /// 仅供测试注入联系邮箱；默认读取 `AppConfig.contactEmail`。
  final String? contactEmail;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final policySections = _buildPolicySections(
      contactEmail ?? AppConfig.contactEmail,
    );
    // 08 `extra_page.dart`：窄屏（<=360）左右 padding 取 16，否则 21。
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    return Scaffold(
      backgroundColor: tokens.extraViewBg,
      // 2-1（用户 2026-11-20 决定 A）：原型 `.u-head` 53px 居中头。
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 53,
        title: Text(
          '隐私政策与第三方 SDK',
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.32,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ContentWidth(
          maxWidth: 760,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              narrow ? 16 : 21,
              17,
              narrow ? 16 : 21,
              35,
            ),
            children: [
              const ExtraPageHeader(
                icon: 'shield',
                title: '了解信息如何使用',
                subtitle: '版本：2026-11-07 · 请在使用前阅读',
              ),
              const SizedBox(height: 22),
              for (final section in policySections)
                _PolicySection(title: section.$1, body: section.$2),
              const SizedBox(height: 26),
              TextButton.icon(
                onPressed: () async {
                  final ok = await const ExternalLinkService().open(
                    ExternalLinkType.url,
                    'https://lbs.amap.com/pages/privacy/',
                  );
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('无法打开高德隐私政策，请检查浏览器设置。')),
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new),
                label: const Text('查看高德开放平台隐私权政策'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 政策节（08 `_policySection`：上 23、13 w700 标题、6 间距、
// 13/1.85 正文）。
class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.only(top: 23),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: tokens.extraInk,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 13,
              height: 1.85,
              color: tokens.extraMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class PrivacySettingsPage extends ConsumerStatefulWidget {
  const PrivacySettingsPage({super.key});
  @override
  ConsumerState<PrivacySettingsPage> createState() =>
      _PrivacySettingsPageState();
}

class _PrivacySettingsPageState extends ConsumerState<PrivacySettingsPage>
    with WidgetsBindingObserver {
  AndroidLocationStatus? status;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final service = ref.read(androidLocationServiceProvider);
    if (!service.supported) return;
    try {
      final value = await service.status();
      if (mounted) setState(() => status = value);
    } catch (_) {
      if (mounted) setState(() => status = null);
    }
  }

  /// 信息弹窗（08 `_showMessageDialog`：附加页弹窗容器）。
  Future<void> _showInfoDialog(String title, String body) async {
    await showExtraDialog<void>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          extraDialogTitle(context, title),
          extraDialogBody(context, body),
          extraDialogActions(
            context,
            primaryLabel: '知道了',
            onPrimary: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  /// 撤回确认（U19 新名；弹窗用批 2 `settings_dialog` 容器风格）。
  Future<void> _withdraw({required bool policy}) async {
    final yes = await showSettingsDialog<bool>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          settingsDialogHeader(context, policy ? '撤回隐私政策授权' : '撤回定位权限授权'),
          Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 20),
            child: Text(
              policy
                  ? '撤回后将退出登录并返回登录页，重新登录需再次勾选同意隐私政策。待执行的预报名任务将停止。已保存的登录信息不会自动删除。'
                  : '撤回后无法使用定位签到。系统权限不会自动关闭，可在设备设置中修改。',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 13,
                height: 1.75,
                color: context.protoTokens.settingsModalInk,
              ),
            ),
          ),
          settingsDialogActions(
            context,
            secondaryLabel: '取消',
            onSecondary: () => Navigator.of(context).pop(false),
            primaryLabel: '确认撤回',
            primaryColor: context.protoTokens.extraDanger,
            onPrimary: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final service = ref.read(androidLocationServiceProvider);
    final controller = ref.read(privacyChoicesProvider.notifier);
    Future<void>? stop;
    var withdrewPolicy = false;
    try {
      if (policy) {
        ref
            .read(activityRegistrationQueueProvider.notifier)
            .cancel(
              ref.read(activityRegistrationQueueProvider),
              message: '已撤回隐私政策授权，自动报名已取消。',
            );
        final save = controller.withdrawPolicy();
        stop = service.withdraw();
        await save;
        withdrewPolicy = true;
      } else {
        final save = controller.withdrawLocation();
        stop = service.withdraw();
        await save;
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法保存撤回状态，请重试。')));
      }
    } finally {
      try {
        await (stop ?? service.withdraw());
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('应用已停止定位，但定位服务状态更新失败。')));
        }
      }
    }
    if (withdrewPolicy) {
      // 撤回隐私授权后账号不可继续使用：退出登录并回登录页（登录页
      // 勾选框未勾选，重新登录需再次同意）。旧 Gate 时代是回 Gate 屏。
      try {
        await ref.read(authProvider.notifier).logout();
      } catch (_) {
        // 本地会话清理失败也不拦：路由见不到有效会话会自动回登录页。
      }
      if (mounted) context.go(RouteNames.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 08 `extra_page.dart`：窄屏（<=360）左右 padding 取 16，否则 21。
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    final choices = ref.watch(privacyChoicesProvider).asData?.value;
    final service = ref.read(androidLocationServiceProvider);
    final locationConsented = choices?.location == true;
    final stateText = !service.supported
        ? '当前平台不支持'
        : status == null
        ? '状态暂不可用'
        : status!.fine
        ? '精确位置'
        : status!.coarse
        ? '大致位置'
        : '未授权';
    final serviceText = !service.supported
        ? '当前平台不支持'
        : status == null
        ? '状态暂不可用'
        : status!.enabled
        ? '已开启'
        : '未开启';
    return Scaffold(
      backgroundColor: tokens.extraViewBg,
      // 2-1（用户 2026-11-20 决定 A）：原型 `.u-head` 53px 居中头。
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 53,
        title: Text(
          '隐私与权限',
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.32,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ContentWidth(
          maxWidth: 760,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              narrow ? 16 : 21,
              17,
              narrow ? 16 : 21,
              35,
            ),
            children: [
              ExtraSection(
                title: '隐私',
                child: ExtraRowsContainer(
                  children: [
                    ExtraRow(
                      icon: 'file',
                      title: '隐私政策与第三方 SDK',
                      sub: '查看政策和第三方SDK说明',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PrivacyPolicyPage(),
                        ),
                      ),
                    ),
                    ExtraRow(
                      icon: 'pin',
                      title: '位置使用同意',
                      sub: locationConsented ? '已同意 · 点击可撤回' : '尚未同意',
                      value: locationConsented ? '已同意' : '未同意',
                      onTap: locationConsented
                          ? () => _withdraw(policy: false)
                          : () => _showInfoDialog(
                              '位置使用同意',
                              '当前未同意。使用定位签到时将另行征求同意。',
                            ),
                    ),
                    ExtraRow(
                      icon: 'shield',
                      title: '撤回隐私政策授权',
                      sub: '退出登录并返回登录页',
                      onTap: () => _withdraw(policy: true),
                    ),
                  ],
                ),
              ),
              ExtraSection(
                title: '系统权限',
                child: ExtraRowsContainer(
                  children: [
                    ExtraRow(
                      icon: 'pin',
                      title: '定位权限',
                      sub: '系统设置中管理',
                      value: stateText,
                      onTap: service.supported
                          ? () => service.openAppSettings()
                          : () => _showInfoDialog('系统权限', '当前平台不支持定位权限管理。'),
                    ),
                    ExtraRow(
                      icon: 'phone',
                      title: '系统定位服务',
                      sub: '系统设置中管理',
                      value: serviceText,
                      onTap: service.supported
                          ? () => service.openLocationSettings()
                          : () => _showInfoDialog('系统权限', '当前平台不支持定位服务管理。'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
