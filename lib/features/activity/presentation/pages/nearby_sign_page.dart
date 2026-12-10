// 定位签到页（08 `nearby_page.dart` 1:1；入口文案已由“附近签到”
// 改为“定位签到”，与「我的」页入口一致）。
//
// 初始空态（雷达图标、“准备查找附近活动”、按钮“查找附近活动”）→
// 加载态（转圈 +“正在查找附近活动”）→ 结果列表（签到中/签退中/
// 类型待确认；签到中的卡片有“定位签到”按钮，点后弹确认 sheet；
// 签退中的卡片按钮是“评价并签退”；顶部“查询完成 · N 个批次”
// +“重新查找”）→ 无结果空态（pin 图标、“附近暂无可签到活动”）。
// U12：定位仅 Android——非 Android 上“查找附近活动”按钮呈禁用态，
// 并说明请使用扫码签到（`AndroidLocationService.supported`）。
// 08 的“查看无结果状态”链接是原型调试入口，不移植。
// 08 的“已模拟签到”禁用态不移植：正式项目单项签到成功后
// provider 即清空列表（`Nearby_sign_provider.dart`），卡片不再展示，
// 结果经带「查看活动」动作的 SnackBar 告知。

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../privacy/data/privacy_repository.dart';
import '../../data/models/nearby_sign_activity.dart';
import '../../data/models/sign_out_evaluation_rule.dart';
import '../../domain/activity_sign_in.dart';
import 'sign_out_evaluation_page.dart';
import '../providers/android_location_service.dart';
import '../providers/nearby_sign_provider.dart';
import '../widgets/sign_location_permission.dart';
import '../widgets/sign_in_feedback.dart';

class NearbySignPage extends ConsumerStatefulWidget {
  const NearbySignPage({super.key});
  @override
  ConsumerState<NearbySignPage> createState() => _NearbySignPageState();
}

class _NearbySignPageState extends ConsumerState<NearbySignPage>
    with WidgetsBindingObserver {
  bool _working = false;
  bool _foreground = true;
  late final AndroidLocationService _location;

  @override
  void initState() {
    super.initState();
    _location = ref.read(androidLocationServiceProvider);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      ref.read(nearbySignProvider.notifier).clear();
      _location.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _location.cancel();
    super.dispose();
  }

  Future<void> _search([NearbySignActivity? selected]) async {
    if (_working) return;
    final session = ref.read(authProvider).asData?.value;
    if (session == null) return;
    setState(() => _working = true);
    bool active() =>
        mounted &&
        _foreground &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        identical(session, ref.read(authProvider).asData?.value);
    try {
      final allowed = await ensureSignLocationPermission(
        context: context,
        ref: ref,
        service: _location,
        isActive: active,
      );
      if (!allowed || !active()) return;
      final result = await ref
          .read(nearbySignProvider.notifier)
          .search(
            selected: selected,
            isActive: () {
              final privacy = ref.read(privacyChoicesProvider).asData?.value;
              return active() &&
                  privacy?.policy == true &&
                  privacy?.location == true;
            },
          );
      if (!mounted || !active() || result == null) return;
      final message = signInFeedbackMessage(result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          action: selected == null
              ? null
              : SnackBarAction(
                  label: result.kind == SignInResultKind.locationRejected
                      ? '重新定位'
                      : '查看活动',
                  onPressed: () {
                    if (!active()) return;
                    if (result.kind == SignInResultKind.locationRejected) {
                      _search(selected);
                    } else {
                      _openActivity(selected.activityId);
                    }
                  },
                ),
        ),
      );
    } catch (_) {
      if (mounted) {
        showAppToast(context, '无法准备定位签到，请检查权限后重试。');
      }
    } finally {
      await _location.cancel();
      if (mounted) setState(() => _working = false);
    }
  }

  void _openActivity(int activityId) {
    ref.read(nearbySignProvider.notifier).clear();
    context.push('${RouteNames.activity}/$activityId');
  }

  void _openSignOut(NearbySignActivity item, Object session) {
    final currentSession = ref.read(authProvider).asData?.value;
    final items = ref.read(nearbySignProvider)?.asData?.value;
    if (!mounted ||
        !_foreground ||
        !(ModalRoute.isCurrentOf(context) ?? true) ||
        !identical(session, currentSession) ||
        currentSession == null ||
        item.buttonType != 2 ||
        item.activityId <= 0 ||
        item.signId <= 0 ||
        items == null ||
        !items.any((candidate) => identical(candidate, item))) {
      return;
    }
    ref.read(nearbySignProvider.notifier).clear();
    context.push(
      '${RouteNames.activity}/${item.activityId}/evaluation-preview',
      extra: SignOutEvaluationRouteContext(
        query: SignOutEvaluationRuleQuery.checked(
          activityId: item.activityId,
          signId: item.signId,
        ),
        session: currentSession,
      ),
    );
  }

  /// 定位签到确认 sheet（08 `showPfSignConfirmSheet`；
  // 08 的「此处为模拟，不读取位置或提交签到。」是模拟免责，
  // 正式项目真实读位置并提交，不写这句）。
  Future<bool?> _confirmSignIn(NearbySignActivity item) {
    return showProtoDetailSheet<bool>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          protoSheetHeading(context, '定位签到'),
          ProtoPfSheetSub('${item.name} · 签到批次一'),
          const ProtoPfInfoBox(icon: 'pin', text: '继续后将重新定位并确认当前批次是否可签到。'),
          protoSheetActions(
            context: context,
            secondaryLabel: '取消',
            onSecondary: () => Navigator.pop(context, false),
            primaryLabel: '确认签到',
            onPrimary: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).asData?.value;
    ref.watch(privacyChoicesProvider);
    final nearby = ref.watch(nearbySignProvider);
    ref.listen(authProvider, (previous, next) {
      if (_working && !identical(previous?.asData?.value, next.asData?.value)) {
        _location.cancel();
      }
    });
    final tokens = context.protoTokens;
    final supported = _location.supported;
    // 只在 provider 真正查询时转圈：同意弹窗/定位准备阶段不转圈
    //（旧页同款；否则 pumpAndSettle 会因转圈永不停而超时）。
    // _working 只用来禁用按钮。
    final loading = nearby?.isLoading == true;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(RouteNames.profile),
        ),
        title: const Text(
          '定位签到',
          style: TextStyle(
            fontFamily: ProtoTokens.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.32,
          ),
        ),
      ),
      body: Container(
        color: tokens.pfBg,
        child: ContentWidth(
          maxWidth: 580,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (nearby?.asData?.value.isNotEmpty == true)
                  Padding(
                    padding: const EdgeInsets.only(top: 19, bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: tokens.pfResultDot,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  '查询完成 · ${nearby!.asData!.value.length} 个批次',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: ProtoTokens.fontFamily,
                                    fontSize: 10,
                                    color: tokens.pfMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _working ? null : () => _search(),
                          icon: ProtoIcon(
                            'refresh',
                            size: 13,
                            color: tokens.pfAccent,
                          ),
                          label: Text(
                            '重新查找',
                            style: TextStyle(
                              fontFamily: ProtoTokens.fontFamily,
                              fontSize: 11,
                              color: tokens.pfAccent,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (nearby == null && !loading)
                  ProtoPfEmptyState(
                    icon: 'radar',
                    heading: '准备查找附近活动',
                    description: supported
                        ? '使用当前位置发现可签到的活动。'
                        : '当前设备不支持定位签到，请使用扫码签到。',
                    actionLabel: '查找附近活动',
                    // U12：非 Android 上按钮禁用，入口明确显示不可用。
                    // 查询进行中（_working）同样禁用，避免重复触发。
                    onAction: (supported && !_working) ? () => _search() : null,
                  )
                else if (loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 70,
                      horizontal: 20,
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 25,
                          height: 25,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: tokens.pfPrimary,
                            backgroundColor: tokens.pfSpinnerTrack,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '正在查找附近活动',
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tokens.pfText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '正在获取位置并查询附近活动',
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 11,
                            color: tokens.pfMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  nearby!.when(
                    loading: () => const SizedBox.shrink(),
                    error: (error, _) => AppErrorState(
                      message: error is ApiException
                          ? error.message
                          : '附近活动加载失败。',
                      onRetry: _working ? null : () => _search(),
                    ),
                    data: (items) => items.isEmpty
                        ? ProtoPfEmptyState(
                            icon: 'pin',
                            heading: '附近暂无可签到活动',
                            description: '换个时间再来看看。',
                            actionLabel: '重新查找',
                            onAction: (supported && !_working)
                                ? () => _search()
                                : null,
                          )
                        : Column(
                            children: [
                              for (final item in items)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _NearbyCard(
                                    item: item,
                                    session: session,
                                    working: _working,
                                    onSignIn: () async {
                                      final confirmed = await _confirmSignIn(
                                        item,
                                      );
                                      if (confirmed == true) {
                                        await _search(item);
                                      }
                                    },
                                    // 预览打不开（非签退项或 id 无效）时按钮
                                    // 禁用，与旧页一致；可点无反应是回归。
                                    onSignOut:
                                        session == null ||
                                            item.buttonType != 2 ||
                                            item.activityId <= 0 ||
                                            item.signId <= 0
                                        ? null
                                        : () => _openSignOut(item, session),
                                    onOpenActivity: () =>
                                        _openActivity(item.activityId),
                                  ),
                                ),
                            ],
                          ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 附近活动卡片（08 `_NearbyCard`：圆角 11 卡片 + 圆形图标 +
// 标题/标签·类型/开始时间 + 右侧动作）。
class _NearbyCard extends StatelessWidget {
  const _NearbyCard({
    required this.item,
    required this.session,
    required this.working,
    required this.onSignIn,
    required this.onSignOut,
    required this.onOpenActivity,
  });

  final NearbySignActivity item;
  final Object? session;
  final bool working;
  final Future<void> Function() onSignIn;
  final VoidCallback? onSignOut;
  final VoidCallback onOpenActivity;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 11 `profile-features.css` @media(max-width:350px)：卡片 padding 12、
    // gap 6、动作按钮字 10。阈值按视口宽（与 CSS media query 同口径）。
    final narrow = MediaQuery.sizeOf(context).width < 350;
    final gap = narrow ? 6.0 : 10.0;
    final typeText = switch (item.buttonType) {
      1 => '签到中',
      2 => '签退中',
      _ => '类型待确认',
    };
    final actionText = switch (item.buttonType) {
      1 => '开始签到',
      2 => '开始签退',
      _ => '批次开始',
    };
    final labelLine = item.buttonName.isEmpty
        ? typeText
        : '${item.buttonName} · $typeText';
    return Container(
      decoration: BoxDecoration(
        color: tokens.pfCard,
        border: Border.all(color: tokens.pfLine),
        borderRadius: BorderRadius.circular(11),
        boxShadow: [
          BoxShadow(
            color: tokens.pfShadow,
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: onOpenActivity,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: EdgeInsets.all(narrow ? 12 : 14),
          // 大字号 + 窄屏时右侧动作（预览按钮 8 字）会把文字列挤到 0，
          // 连时钟图标都放不下：给动作限宽，始终给文字列留 60px，
          // 按钮文案自身省略（正常尺寸下限宽不起作用）。
          child: LayoutBuilder(
            builder: (context, constraints) {
              final actionMaxWidth = math.max(
                0.0,
                constraints.maxWidth - 36 - gap - gap - 60,
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ProtoPfRoundIcon(item.buttonType == 1 ? 'pin' : 'calendar'),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name.isEmpty ? '活动' : item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 13,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: tokens.pfText,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          labelLine,
                          style: TextStyle(
                            fontFamily: ProtoTokens.fontFamily,
                            fontSize: 10,
                            height: 1.5,
                            color: tokens.pfMuted,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            ProtoIcon('clock', size: 12, color: tokens.pfMuted),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '$actionText ${item.beginTime.isEmpty ? '时间待定' : item.beginTime}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: ProtoTokens.fontFamily,
                                  fontSize: 10,
                                  height: 1.5,
                                  color: tokens.pfMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: gap),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: actionMaxWidth),
                    child: _NearbyAction(
                      item: item,
                      working: working,
                      onSignIn: onSignIn,
                      onSignOut: onSignOut,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NearbyAction extends StatelessWidget {
  const _NearbyAction({
    required this.item,
    required this.working,
    required this.onSignIn,
    required this.onSignOut,
  });

  final NearbySignActivity item;
  final bool working;
  final Future<void> Function() onSignIn;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    // 与 _NearbyCard 同口径的 <350px 窄屏规则：按钮字 10、横向内边距 7。
    final narrow = MediaQuery.sizeOf(context).width < 350;
    switch (item.buttonType) {
      case 1:
        return SizedBox(
          height: 35,
          child: TextButton(
            onPressed: working ? null : onSignIn,
            style: TextButton.styleFrom(
              backgroundColor: tokens.pfPrimary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: tokens.pfPrimaryDisabledFill,
              disabledForegroundColor: tokens.pfPrimaryDisabledText,
              padding: EdgeInsets.symmetric(horizontal: narrow ? 7 : 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: TextStyle(
                fontSize: narrow ? 10 : 11,
                fontFamily: ProtoTokens.fontFamily,
              ),
            ),
            child: const Text(
              '定位签到',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      case 2:
        return SizedBox(
          height: 35,
          child: TextButton(
            onPressed: onSignOut,
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: narrow ? 7 : 10),
              side: BorderSide(color: tokens.pfOutlineBorder),
              foregroundColor: tokens.pfAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: TextStyle(
                fontSize: narrow ? 10 : 11,
                fontFamily: ProtoTokens.fontFamily,
              ),
            ),
            child: const Text(
              '评价并签退',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      default:
        return ProtoIcon('arrow', size: 15, color: tokens.pfArrow);
    }
  }
}
