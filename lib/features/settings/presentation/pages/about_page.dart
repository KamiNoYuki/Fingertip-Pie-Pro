// 关于页 + 开源许可页（阶段三批 5 按 08 `extra_page.dart` 重建）。
//
// 品牌卡（08 `_buildBrandCard`）：soft 底、金边、右下椭圆环；logo 复用
// `AppLogo`（58px 圆角框直接展示应用全平台定稿图标）。
// 三行：开源许可（真实 `LicenseRegistry` 清单，C19；08 的 4 项样本
// 只是原型演示数据）、检测更新（U4：真实检查流程，见
// `UpdateCheckService`；端点未配置时提示「更新服务尚未配置」）、
// 关于我们（可配置联系邮箱 `CONTACT_EMAIL`，未配置时提示通过仓库反馈）。
// 许可详情展示真实许可正文（08 的「文本不是正式的开源许可证」提示
// 与 3 段示例说明已删，见决策表 #6）。

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/services/external_link_service.dart';
import '../../../../core/services/update_check_service.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../widgets/extra_widgets.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({
    super.key,
    this.updateCheckService,
    this.contactEmail,
  });

  /// 仅供测试注入桩服务；默认用真实 `UpdateCheckService`。
  final UpdateCheckService? updateCheckService;

  /// 仅供测试注入联系邮箱；默认读取 `AppConfig.contactEmail`。
  final String? contactEmail;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  bool _checking = false;
  late final _installedVersion = UpdateCheckService.installedVersion();

  Future<void> _checkForUpdates() async {
    if (_checking) return;
    setState(() => _checking = true);
    final service = widget.updateCheckService ?? UpdateCheckService();
    // 先弹「正在检查更新」过渡态，检查完成后再换结果态。
    // 用户中途点 × 关掉过渡态，就不再弹结果（不打扰）。
    var checkingOpen = true;
    unawaited(
      showUpdateCheckingDialog(context).then((_) => checkingOpen = false),
    );
    final version = await _installedVersion;
    Future<UpdateCheckResult> check() async => version == null
        ? const UpdateCheckResult(
            status: UpdateCheckStatus.unavailable,
            message: '无法读取当前安装版本。',
          )
        : service.check(currentVersion: version);
    final result = await check();
    if (!mounted) return;
    setState(() => _checking = false);
    if (!checkingOpen) return;
    // 关掉过渡态，再按结果弹对应弹窗（发现新版本 / 已是最新 / 检查失败）；
    // 失败态的「重新检查」走同一流程重跑一次。
    Navigator.of(context).pop();
    if (!mounted) return;
    await showUpdateResultDialog(
      context,
      result: result,
      currentVersion: version ?? '—',
      onRetry: _checkForUpdates,
      onRecheck: check,
    );
  }

  Future<void> _showAboutUs() async {
    final contactEmail = (widget.contactEmail ?? AppConfig.contactEmail).trim();
    await showExtraDialog<void>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          extraDialogTitle(context, '关于我们'),
          Padding(
            padding: EdgeInsets.only(
              top: 18,
              bottom: contactEmail.isEmpty ? 4 : 8,
            ),
            child: Text(
              '指尖派 Pro 是借助 Codex 和 Muse 独立开发的校园活动报名辅助工具。',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 13,
                height: 1.75,
                color: context.protoTokens.extraInk,
              ),
            ),
          ),
          if (contactEmail.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () async {
                  final ok = await const ExternalLinkService().open(
                    ExternalLinkType.email,
                    contactEmail,
                  );
                  if (!ok && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('无法打开邮件应用。')),
                    );
                  }
                },
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 13,
                      height: 1.75,
                      color: context.protoTokens.extraInk,
                    ),
                    children: [
                      const TextSpan(text: '联系邮箱：'),
                      TextSpan(
                        text: contactEmail,
                        // 用户 2026-11-20：邮箱按原型主题色高亮 + 下划线
                        //（之前是主题默认色、无下划线）。
                        style: TextStyle(
                          color: context.protoTokens.extraAccent,
                          decoration: TextDecoration.underline,
                          decorationColor: context.protoTokens.extraAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '如需反馈问题或建议，请前往开源项目仓库提交 Issue。',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 13,
                  height: 1.75,
                  color: context.protoTokens.extraMuted,
                ),
              ),
            ),
          const SizedBox(height: 12),
          extraDialogActions(
            context,
            primaryLabel: '知道了',
            onPrimary: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 08 `extra_page.dart`：窄屏（<=360）左右 padding 取 16，否则 21。
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    return Scaffold(
      backgroundColor: tokens.extraViewBg,
      // 2-1（用户 2026-11-20 决定 A）：原型 `.u-head` 53px 居中头。
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 53,
        title: Text(
          '关于',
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
              FutureBuilder<String?>(
                future: _installedVersion,
                builder: (_, snapshot) => _BrandCard(version: snapshot.data),
              ),
              ExtraSection(
                title: '项目信息',
                child: ExtraRowsContainer(
                  children: [
                    ExtraRow(
                      key: const Key('openSourceLicensesItem'),
                      icon: 'file',
                      title: '开源许可',
                      sub: '查看第三方开源许可',
                      onTap: () => context.push(RouteNames.licenses),
                    ),
                    ExtraRow(
                      key: const Key('checkUpdateItem'),
                      icon: 'phone',
                      title: '检测更新',
                      sub: _checking ? '正在检查…' : '检查是否有新版本',
                      onTap: _checkForUpdates,
                    ),
                    ExtraRow(
                      icon: 'info',
                      title: '关于我们',
                      sub: '查看开发者信息',
                      onTap: _showAboutUs,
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

/// 品牌卡（08 `_buildBrandCard`：minHeight 138、soft 底、金边 15 圆角、
/// 58px logo 盒 + 右下椭圆环；logo 直接复用统一 `AppLogo`）。
class _BrandCard extends StatelessWidget {
  const _BrandCard({required this.version});

  final String? version;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Stack(
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 138),
            padding: const EdgeInsets.fromLTRB(18, 23, 18, 23),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.extraSoft,
              border: Border.all(color: tokens.extraGold14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0E66471C),
                        blurRadius: 16,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const AppLogo(size: 58),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '指尖派 Pro',
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.01 * 18,
                          color: tokens.extraInk,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '指尖派 Pro 是独立开发的校园活动助手，帮助大家更轻松地筛选适合自己的活动，合理安排时间，参与校园生活。',
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 11,
                          height: 1.65,
                          color: tokens.extraMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.extraGold13,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          "版本 ${version ?? '—'}",
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 10,
                            color: tokens.extraAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // 装饰椭圆环（08 `.u-about-brand:after`：180×74、right -85、
          // bottom 4、rotate -25°；border-radius:50% 是真椭圆，用
          // Radius.elliptical(90, 37)，不要用 circular(90)）。
          Positioned(
            right: -85,
            bottom: 4,
            child: Transform.rotate(
              angle: -25 * 3.141592653589793 / 180,
              child: Container(
                width: 180,
                height: 74,
                decoration: BoxDecoration(
                  border: Border.all(color: tokens.extraGold18),
                  borderRadius: const BorderRadius.all(
                    Radius.elliptical(90, 37),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.extraGold5,
                      spreadRadius: 13,
                      blurRadius: 0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef LicenseLoader = Stream<LicenseEntry> Function();

class OpenSourceLicensesPage extends StatefulWidget {
  const OpenSourceLicensesPage({super.key, this.loader});

  final LicenseLoader? loader;

  @override
  State<OpenSourceLicensesPage> createState() => _OpenSourceLicensesPageState();
}

class _OpenSourceLicensesPageState extends State<OpenSourceLicensesPage> {
  // 许可加载不走 `LicenseRegistry.licenses.toList()`：实机构建注册了
  // 1649 项许可，一次性收齐再一次性建 1649 行会把主线程堵死——进页
  // 瞬间连加载动画都静止，过几秒才恢复（用户 2026-11-20 真机反馈）。
  // 改流式分批：订阅流、每帧最多刷新一次，列表用
  // `ListView.builder` 只建可见行；首帧先画出加载态，之后列表边
  // 收边长，加载动画全程能动。
  final _entries = <LicenseEntry>[];
  StreamSubscription<LicenseEntry>? _subscription;
  bool _loading = true;
  Object? _error;
  bool _refreshScheduled = false;
  // 流事件每来一条就 setState 会连刷 1649 帧；改为每帧最多刷新一次：
  // 先把条目收进列表，用 postFrameCallback 合并到下一帧统一刷新，
  // 列表边收边长、计数实时跟上，加载动画也能插帧。

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _subscription?.cancel();
    _entries.clear();
    _error = null;
    _loading = true;
    // 推迟到首帧之后订阅：页面先挂载并画出加载态，再开始收流。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final stream = widget.loader?.call() ?? LicenseRegistry.licenses;
      _subscription = stream.listen(
        (entry) {
          _entries.add(entry);
          if (_refreshScheduled) return;
          _refreshScheduled = true;
          SchedulerBinding.instance.addPostFrameCallback((_) {
            _refreshScheduled = false;
            if (mounted) setState(() {});
          });
        },
        onError: (Object e) {
          if (mounted) {
            setState(() {
              _error = e;
              _loading = false;
            });
          }
        },
        onDone: () {
          if (mounted) setState(() => _loading = false);
        },
      );
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _retry() => setState(_load);

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 08 `extra_page.dart`：窄屏（<=360）左右 padding 取 16，否则 21。
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    return Scaffold(
      backgroundColor: tokens.extraViewBg,
      appBar: AppBar(
        title: Text(
          '开源许可',
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.32,
          ),
        ),
      ),
      body: SafeArea(top: false, child: _buildBody(context, tokens, narrow)),
    );
  }

  Widget _buildBody(BuildContext context, ProtoTokens tokens, bool narrow) {
    if (_error != null) {
      return AppErrorState(
        title: '许可信息加载失败',
        message: '暂时无法读取开源许可，请重试。',
        onRetry: _retry,
      );
    }
    if (_entries.isEmpty && _loading) {
      return const AppLoading();
    }
    if (_entries.isEmpty) {
      return const AppEmptyState(
        icon: Icons.policy_outlined,
        title: '暂无开源许可信息',
        description: '当前构建没有注册可展示的第三方许可。',
      );
    }
    return ContentWidth(
      maxWidth: 760,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          narrow ? 16 : 21,
          17,
          narrow ? 16 : 21,
          35,
        ),
        // 第 0 项是页头 + 计数行 + 行容器顶线；其余每项一行；
        // 加载中时末尾多一项加载行。
        itemCount: _entries.length + 1 + (_loading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ExtraPageHeader(
                  icon: 'file',
                  title: '开源许可',
                  subtitle: '感谢开源社区为产品提供支持',
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.fromLTRB(1, 9, 1, 9),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '许可列表',
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.extraInk,
                        ),
                      ),
                      Text(
                        '${_entries.length} 项',
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 10,
                          color: tokens.extraMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.extraLine)),
                  ),
                ),
              ],
            );
          }
          if (_loading && index == _entries.length + 1) {
            return const Padding(
              padding: EdgeInsets.only(top: 20),
              child: _LicensesLoadingMore(),
            );
          }
          return _LicenseRow(entry: _entries[index - 1]);
        },
      ),
    );
  }
}

/// 许可列表底部的「正在加载更多」行：收流未完时显示，列表边收边长。
class _LicensesLoadingMore extends StatelessWidget {
  const _LicensesLoadingMore();

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: tokens.extraMuted,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '正在加载许可…',
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 11,
            color: tokens.extraMuted,
          ),
        ),
      ],
    );
  }
}

/// 许可行（08 `_buildLicenses` 行：minHeight 70、34 图标盒、
/// 13 w600 标题 + 11 副文案 + 箭头；标题为包名，副文案固定
///「查看许可正文」）。
class _LicenseRow extends StatelessWidget {
  const _LicenseRow({required this.entry});

  final LicenseEntry entry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final packages = entry.packages.toList()..sort();
    final title = packages.isEmpty ? '未命名许可' : packages.join('、');
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _LicenseDetailPage(title: title, entry: entry),
        ),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.extraLine)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tokens.extraSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: ProtoIcon('file', size: 17, color: tokens.extraAccent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tokens.extraInk,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '查看许可正文',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 11,
                      color: tokens.extraMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ProtoIcon('arrow', size: 15, color: tokens.extraMuted),
          ],
        ),
      ),
    );
  }
}

class _LicenseDetailPage extends StatelessWidget {
  const _LicenseDetailPage({required this.title, required this.entry});

  final String title;
  final LicenseEntry entry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 08 `extra_page.dart`：窄屏（<=360）左右 padding 取 16，否则 21。
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    return Scaffold(
      backgroundColor: tokens.extraViewBg,
      appBar: AppBar(
        title: Text(
          title,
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 17,
                ),
                decoration: BoxDecoration(
                  color: tokens.extraCard,
                  border: Border.all(color: tokens.extraLine),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LICENSE',
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 10,
                        letterSpacing: 0.08 * 10,
                        color: tokens.extraAccent,
                      ),
                    ),
                    const SizedBox(height: 21),
                    SelectableText.rich(
                      TextSpan(
                        children: [
                          for (final paragraph in entry.paragraphs) ...[
                            TextSpan(text: paragraph.text),
                            const TextSpan(text: '\n\n'),
                          ],
                        ],
                      ),
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 13,
                        height: 1.85,
                        color: tokens.extraMuted,
                      ),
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
