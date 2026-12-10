// 我的页（阶段三批 5 按 08 `lib/pages/profile_page.dart` 重建）。
//
// 结构：47px 头（「我的」21 w760 + 齿轮进设置）+ 身份头（头像 23vw
// clamp 72–98 + 名字 18 w760 + 角色 chip +「查看资料」开资料弹窗
// G4）+ 我的活动总览卡（164px + 装饰画 + 待开始/进行中/已参与三指标 +
//「查看全部」进我的活动）+ 积分与体测卡片 + 签到与签退 2×2 入口（扫码/定位/待签退/
// 签到记录；待签退入口带 G5 badge）。
// 业务保留：用户加载失败/骨架、后台 2 分钟后回来刷新、总览指标按
// ActivityRankingService 实时算、桌面 Rail + 底部导航沿用现有结构。
// 旧实现移除：AppBar「个人中心」、两卡片身份资料区（内容进资料弹窗）、
// 旧 AppListItem 入口卡片（进 2×2 服务格）。

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/app_navigation.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../activity/domain/activity_business_state.dart';
import '../../../activity/domain/activity_ranking_service.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../../../activity/presentation/providers/my_activities_provider.dart';
import '../../../activity/presentation/providers/pending_sign_out_provider.dart';
import '../../data/models/user_model.dart';
import '../providers/profile_scores_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_dialog.dart';
import '../widgets/profile_overview_art.dart';
import '../widgets/profile_scores_section.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});
  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage>
    with WidgetsBindingObserver {
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(currentUserProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _backgroundedAt = DateTime.now();
      return;
    }
    if (state == AppLifecycleState.resumed && _backgroundedAt != null) {
      if (DateTime.now().difference(_backgroundedAt!) >
          const Duration(minutes: 2)) {
        ref.read(currentUserProvider.notifier).refresh();
        _refreshScores();
      }
      _backgroundedAt = null;
    }
  }

  Future<void> _refreshScores() async {
    if (ref.read(currentUserProvider).asData?.value?.type != 1) return;
    Future<void> settle(Future<Object?> future) async {
      try {
        await future;
      } catch (_) {
        // Each tile displays its own failure state.
      }
    }

    await Future.wait([
      settle(ref.refresh(profileScoreOverviewProvider.future)),
      settle(ref.refresh(fitnessResultsProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final userState = ref.watch(currentUserProvider);
    final user = userState.asData?.value;
    final desktop = AppBreakpoints.isDesktop(context);
    final tokens = context.protoTokens;
    final content = SafeArea(
      child: ContentWidth(
        maxWidth: 1180,
        child: Column(
          children: [
            _buildHead(context, tokens),
            Expanded(
              // 下拉刷新统一用 AppPullRefresh（与活动广场同款，见
              // pull_refresh.dart；不要用 Flutter 自带 RefreshIndicator，
              // 金色圆圈样式与原型不符）。
              child: AppPullRefresh(
                onRefresh: () async {
                  await Future.wait([
                    ref.read(currentUserProvider.notifier).refresh(force: true),
                    _refreshScores(),
                  ]);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  children: [
                    if (userState.hasError &&
                        !userState.isLoading &&
                        user == null)
                      AppCard(
                        child: AppErrorState(
                          message: userState.error is ApiException
                              ? (userState.error! as ApiException).message
                              : '用户信息加载失败，请重试。',
                          onRetry: () => ref
                              .read(currentUserProvider.notifier)
                              .refresh(force: true),
                        ),
                      )
                    else if (user == null)
                      const _ProfileSkeleton()
                    else ...[
                      _buildPerson(context, tokens, user),
                      _ProfileOverview(
                        onOpenAll: () => context.push(RouteNames.myActivities),
                      ),
                      if (user.type == 1) const ProfileScoresSection(),
                      _buildServices(context, tokens),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Scaffold(
      bottomNavigationBar:
          desktop || AppNavigationScope.isProvidedByShell(context)
          ? null
          : const AppNavigation(selectedIndex: 2),
      body: desktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DesktopNavigation(selectedIndex: 2),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            )
          : content,
    );
  }

  Widget _buildHead(BuildContext context, ProtoTokens tokens) {
    return Container(
      height: 47,
      padding: const EdgeInsets.fromLTRB(20, 5, 20, 0),
      child: Row(
        children: [
          Text(
            '我的',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: tokens.profileTitle,
              height: 39 / 17,
              letterSpacing: 0.01 * 17,
            ),
          ),
          const Spacer(),
          Transform.translate(
            offset: const Offset(9, 0),
            child: SizedBox(
              width: 44,
              height: 44,
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: () => context.push(RouteNames.settings),
                tooltip: '设置',
                icon: ProtoIcon(
                  'gear',
                  size: 21,
                  color: tokens.profileSettings,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerson(
    BuildContext context,
    ProtoTokens tokens,
    UserModel user,
  ) {
    // 原型 `23vw` 是视口宽的 23%（428 视口 → 98px），
    // 不是内容宽（396 → 91px）。用 MediaQuery 取视口宽。
    final avatarSize = (MediaQuery.of(context).size.width * 0.23).clamp(
      72.0,
      98.0,
    );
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 23, 4, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ProfileAvatar(user: user, size: avatarSize),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    // 名字 + 角色 chip 占左半，链接贴右。注意：不能用
                    // Flexible(名字) + Spacer() 并列——两者都是 flex:1，
                    // 会平分剩余空间，4 字名字在 428px 下只剩约 64px、
                    // 被截成「测试…」。名字 + chip 包进一个 Expanded，
                    // 名字在其中按需取宽（长名才省略），链接固定在右。
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            flex: 3,
                            child: Text(
                              user.name?.trim().isNotEmpty == true
                                  ? user.name!.trim()
                                  : '校园探索者',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: ProtoTokens.fontFamily,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: tokens.profileTitle,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          // 角色 chip 在大字号窄屏下会撑爆本行（320px/2.0 倍时
                          // 溢出 51px）：包 FittedBox(scaleDown)，放得下时
                          // 原样、放不下时整体缩小，不删内容。
                          Flexible(
                            flex: 2,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.profileRoleFill,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ProtoIcon(
                                      'idSettings',
                                      size: 14,
                                      color: tokens.profileRoleText,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      role,
                                      style: TextStyle(
                                        fontFamily: ProtoTokens.fontFamily,
                                        fontSize: 10,
                                        color: tokens.profileRoleText,
                                        height: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // `.pr-link`：min-height 40、margin -8px -4px -8px 0
                    // （见文件末尾 _ProfileLink 的实现说明）。
                    _ProfileLink(
                      label: '查看资料',
                      fontSize: 12,
                      iconSize: 14,
                      gap: 2,
                      color: tokens.profileDetails,
                      onTap: () => showProfileDialog(context, user),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                if (user.schoolName?.trim().isNotEmpty == true)
                  Text(
                    user.schoolName!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 12,
                      color: tokens.profileSchool,
                      height: 1.3,
                    ),
                  ),
                // `.pr-identity{gap:5px}`（后层改 3px）：学校/专业两行 gap 3。
                if (user.collegeName?.trim().isNotEmpty == true ||
                    user.majorName?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 3),
                  Text(
                    [user.collegeName?.trim(), user.majorName?.trim()]
                        .whereType<String>()
                        .where((v) => v.isNotEmpty)
                        .join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 12,
                      color: tokens.profileSchool,
                      height: 1.3,
                    ),
                  ),
                ],
                if (labels.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      for (final tag in labels)
                        Container(
                          margin: const EdgeInsets.only(right: 7),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.profileInterestFill,
                            border: Border.all(
                              color: tokens.profileInterestBorder,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              fontFamily: ProtoTokens.fontFamily,
                              fontSize: 10,
                              color: tokens.profileInterestText,
                              height: 1.2,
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
    );
  }

  Widget _buildServices(BuildContext context, ProtoTokens tokens) {
    // 原型 data-profile-action：scan / nearby / pending / history；
    // 新版原型把“附近签到”改名为“定位签到”，入口文案同步改。
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 28, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '签到与签退',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 13.3,
              fontWeight: FontWeight.w700,
              color: tokens.profileOverviewTitle,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: _ServiceAction(
                  icon: 'scan',
                  label: '扫码签到签退',
                  onTap: () => context.push(RouteNames.scanSign),
                ),
              ),
              Expanded(
                child: _ServiceAction(
                  icon: 'nearby',
                  label: '定位签到',
                  leftBorder: true,
                  onTap: () => context.push(RouteNames.nearbySign),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _ServiceAction(
                  icon: 'pending',
                  label: '待签退',
                  topBorder: true,
                  badge: const _PendingSignOutBadge(),
                  onTap: () => context.push(RouteNames.pendingSignOut),
                ),
              ),
              Expanded(
                child: _ServiceAction(
                  icon: 'history',
                  label: '签到记录',
                  leftBorder: true,
                  topBorder: true,
                  onTap: () => context.push(RouteNames.signHistory),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 我的活动总览卡（08 `_buildOverview`：164px 卡 + 装饰画铺满整卡 +
///「我的活动」13.3 +「查看全部」+ 三指标）。
class _ProfileOverview extends ConsumerWidget {
  const _ProfileOverview({required this.onOpenAll});

  final VoidCallback onOpenAll;

  static const _rankingService = ActivityRankingService();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.protoTokens;
    final activities = ref.watch(activityProvider);
    return Container(
      // 固定 164px 在 2.0 倍字号下会溢出（内容约 187px）：minHeight 在
      // 常规字号下保持原型 164px，字号放大时随内容长高；内容 Column 用
      // mainAxisSize.min 按内容定高。
      constraints: const BoxConstraints(minHeight: 164),
      margin: const EdgeInsets.only(top: 62),
      // 装饰画必须铺满整卡：Stack 直接做 Container 的子节点、
      // 内容另包一层 Padding，与原型 .pr-overview-art
      // position:absolute; inset:0 一致；原型卡片有 overflow:hidden，
      // 补 clipBehavior 裁圆角。
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.profileOverviewFill,
        border: Border.all(color: tokens.profileOverviewBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: ProfileOverviewArt()),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      '我的活动',
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 13.3,
                        fontWeight: FontWeight.w700,
                        color: tokens.profileOverviewTitle,
                        height: 1.4,
                      ),
                    ),
                    const Spacer(),
                    // “查看全部”进我的活动页（原型 data-profile-action=activities）。
                    _ProfileLink(
                      label: '查看全部',
                      fontSize: 13,
                      iconSize: 15,
                      gap: 3,
                      color: tokens.profileLink,
                      onTap: onOpenAll,
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                // `.pr-metrics{margin:25px 5px 0}`：指标行左右各 5px 边距。
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: activities.when(
                    loading: () => const Row(
                      children: [
                        Expanded(
                          child: AppSkeleton(variant: AppSkeletonVariant.text),
                        ),
                        SizedBox(width: AppSpacing.space3),
                        Expanded(
                          child: AppSkeleton(variant: AppSkeletonVariant.text),
                        ),
                        SizedBox(width: AppSpacing.space3),
                        Expanded(
                          child: AppSkeleton(variant: AppSkeletonVariant.text),
                        ),
                      ],
                    ),
                    error: (_, _) => Column(
                      children: [
                        AppText(
                          '活动数据暂时无法同步',
                          style: AppTextStyle.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.space2),
                        AppButton(
                          label: '重新加载',
                          icon: Icons.refresh_rounded,
                          variant: AppButtonVariant.text,
                          // 总览加载失败重试：唯一数据源是 myActivitiesProvider，
                          // 只 invalidate(activityProvider) 不会重新请求。
                          onPressed: () => ref.invalidate(myActivitiesProvider),
                        ),
                      ],
                    ),
                    data: (items) {
                      final now = DateTime.now();
                      final states = items
                          .map(
                            (activity) =>
                                _rankingService.evaluate(activity, now),
                          )
                          .toList(growable: false);
                      final metrics = [
                        states
                            .where(
                              (state) =>
                                  state.activityTimeState ==
                                  ActivityTimeState.upcoming,
                            )
                            .length
                            .toString(),
                        states
                            .where(
                              (state) =>
                                  state.activityTimeState ==
                                  ActivityTimeState.inProgress,
                            )
                            .length
                            .toString(),
                        items.length.toString(),
                      ];
                      return Row(
                        children: [
                          for (var i = 0; i < 3; i++)
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  border: i == 0
                                      ? null
                                      : Border(
                                          left: BorderSide(
                                            color: tokens.profileMetricDivider,
                                          ),
                                        ),
                                ),
                                child: _Metric(
                                  value: metrics[i],
                                  label: const ['待开始', '进行中', '已参与'][i],
                                  first: i == 0,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    required this.first,
  });
  final String value;
  final String label;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: first
                ? tokens.profileMetricFirst
                : tokens.profileMetricValue,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 12,
            color: tokens.profileSchool,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

/// 签到与签退入口：点按进对应的页面。
class _ServiceAction extends StatelessWidget {
  const _ServiceAction({
    required this.icon,
    required this.label,
    this.leftBorder = false,
    this.topBorder = false,
    this.badge,
    required this.onTap,
  });
  final String icon;
  final String label;
  final bool leftBorder;
  final bool topBorder;
  final Widget? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          left: leftBorder
              ? BorderSide(color: tokens.profileActionDivider)
              : BorderSide.none,
          top: topBorder
              ? BorderSide(color: tokens.profileActionDivider)
              : BorderSide.none,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: EdgeInsets.fromLTRB(leftBorder ? 24 : 12, 9, 12, 9),
          child: Row(
            children: [
              ProtoIcon(icon, size: 26, color: tokens.profileActionIcon),
              const SizedBox(width: 14),
              Expanded(
                child: badge == null
                    ? Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 14,
                          color: tokens.profileActionLabel,
                          height: 1.2,
                        ),
                      )
                    // 有 badge 时贴在文本右上角（用户 2026-11-20 决定）：
                    // Stack 按文本本征宽收窄，badge 用 Positioned 压在
                    // 文本右上角（top -10、right -12，与文本留一点间距；
                    // 用户 2026-11-20 嫌 -8/-9 太贴，调开 2~3px），clip 不裁。
                    : Align(
                        alignment: Alignment.centerLeft,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: ProtoTokens.fontFamily,
                                fontSize: 14,
                                color: tokens.profileActionLabel,
                                height: 1.2,
                              ),
                            ),
                            Positioned(top: -10, right: -12, child: badge!),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 待签退 badge（G5，U3 已定做）：status 2+3 两状态第 1 页 server
/// total 之和；watch 两个 `pendingSignOutProvider` 实例；登出、
/// 加载中或加载失败时隐藏；总数为 0 时隐藏。
///
/// 样式（用户 2026-11-20 决定）：红底圆点 + 白字，贴在「待签退」
/// 文本右上角（`_ServiceAction` 里 Stack + Positioned 实现），
/// 不再是原来标签右侧的金色 pill。
///
class _PendingSignOutBadge extends ConsumerWidget {
  const _PendingSignOutBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signingOut = ref.watch(pendingSignOutProvider((status: 2, page: 1)));
    final missed = ref.watch(pendingSignOutProvider((status: 3, page: 1)));
    final total2 = signingOut.asData?.value.total;
    final total3 = missed.asData?.value.total;
    if (total2 == null || total3 == null) {
      return const SizedBox.shrink();
    }
    final total = total2 + total3;
    if (total <= 0) {
      return const SizedBox.shrink();
    }
    return _PendingSignOutDot(label: '$total');
  }
}

/// 红底圆点 badge：红底（token `profileBadgeDot`）+ 白字；单数字
/// 为 16×16 正圆，多数字横向拉长成胶囊（minWidth/minHeight 16，
/// 圆角 8）。
class _PendingSignOutDot extends StatelessWidget {
  const _PendingSignOutDot({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      key: const ValueKey('pending-sign-out-badge'),
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.profileBadgeDot,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          height: 1.2,
        ),
      ),
    );
  }
}

/// 我的页文字链接（`.pr-link`：min-height 40、margin -8px -4px -8px 0）。
///
/// 原型负 margin 折叠后的行高是 24；Flutter 的 Container 不允许负
/// margin，所以流内高取 24（点击区 24px，比原型 min-height 40 小——
/// 用户 2026-11-19 14:17 拍板：改回 24px 贴原型，点击区小点没事）。
/// 右侧 4px 用 Row 尾空白补进点击区，箭头位置不变。
class _ProfileLink extends StatelessWidget {
  const _ProfileLink({
    required this.label,
    required this.fontSize,
    required this.iconSize,
    required this.gap,
    required this.color,
    required this.onTap,
  });

  final String label;
  final double fontSize;
  final double iconSize;
  final double gap;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        constraints: const BoxConstraints(minHeight: 24),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: fontSize,
                color: color,
              ),
            ),
            SizedBox(width: gap),
            ProtoIcon('arrow', size: iconSize, color: color),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();
  @override
  Widget build(BuildContext context) => const Column(
    children: [
      AppSkeleton(variant: AppSkeletonVariant.card, height: 156),
      SizedBox(height: AppSpacing.space4),
      AppSkeleton(variant: AppSkeletonVariant.card, height: 96),
      ProfileScoresSection(skeleton: true),
    ],
  );
}
