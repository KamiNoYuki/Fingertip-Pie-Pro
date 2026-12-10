import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../auth/data/models/auth_session.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../privacy/data/privacy_repository.dart';
import '../../data/models/activity_sign_status.dart';
import '../../data/models/sign_out_evaluation_rule.dart';
import '../../domain/activity_sign_in.dart';
import '../providers/activity_sign_in_provider.dart';
import '../providers/activity_sign_status_provider.dart';
import '../providers/android_location_service.dart';
import '../providers/direct_sign_in_runner.dart';
import '../providers/direct_sign_out_runner.dart';
import '../pages/sign_out_evaluation_page.dart';
import 'sign_location_permission.dart';
import 'sign_in_feedback.dart';
import 'sign_identity_dialog.dart';
import 'missing_sign_confirmation_dialog.dart';
import 'my_sign_out_evaluation_dialog.dart';
import '../providers/sign_out_evaluation_provider.dart';

class ActivitySignStatusSection extends ConsumerStatefulWidget {
  const ActivitySignStatusSection({super.key, required this.activityId});
  final String activityId;
  @override
  ConsumerState<ActivitySignStatusSection> createState() =>
      _ActivitySignStatusSectionState();
}

class _ActivitySignStatusSectionState
    extends ConsumerState<ActivitySignStatusSection>
    with WidgetsBindingObserver {
  bool _preparing = false;
  bool _locating = false;
  bool _checkingAuthorized = false;
  bool _foreground = true;
  int _operationGeneration = 0;
  late final AndroidLocationService _locationService;
  @override
  void initState() {
    super.initState();
    _locationService = ref.read(androidLocationServiceProvider);
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _operationGeneration++;
    if (!_foreground && _locating) _locationService.cancel();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if ((_locating || _checkingAuthorized) &&
        (!(ModalRoute.isCurrentOf(context) ?? true) ||
            !TickerMode.valuesOf(context).enabled)) {
      _operationGeneration++;
      _locationService.cancel();
    }
  }

  @override
  void didUpdateWidget(covariant ActivitySignStatusSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activityId != widget.activityId) {
      _operationGeneration++;
      if (_locating) _locationService.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_locating) _locationService.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (_preparing) return;
    final service = _locationService;
    if (!service.supported) {
      _notice('当前设备尚不支持定位签到。');
      return;
    }
    final session = ref.read(authProvider).asData?.value;
    if (session == null) {
      _notice('登录状态不可用。');
      return;
    }
    setState(() => _preparing = true);
    bool stillActive() =>
        mounted &&
        _foreground &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled &&
        identical(session, ref.read(authProvider).asData?.value);
    try {
      if (!await ensureSignLocationPermission(
        context: context,
        ref: ref,
        service: service,
        isActive: stillActive,
      )) {
        return;
      }
      final id = int.tryParse(widget.activityId);
      if (id == null) {
        _notice('活动信息不可用。');
        return;
      }
      _locating = true;
      final result = await ref
          .read(directSignInRunnerProvider)
          .begin(
            activityId: id,
            isActive: () {
              final privacy = ref.read(privacyChoicesProvider).asData?.value;
              return stillActive() &&
                  privacy?.policy == true &&
                  privacy?.location == true;
            },
          );
      if (!mounted || !stillActive()) return;
      final currentSignId = ref
          .read(activitySignButtonProvider(widget.activityId))
          .asData
          ?.value
          .id;
      ref.invalidate(activitySignButtonProvider(widget.activityId));
      final missing = result.missingNames;
      if (result.kind == SignInResultKind.locationRejected &&
          currentSignId != null &&
          currentSignId > 0) {
        _noticeLocationFailure(
          session,
          currentSignId,
          signInFeedbackMessage(result),
          signOut: false,
        );
      } else if (result.kind == SignInResultKind.succeeded &&
          missing != null &&
          missing.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (_) =>
              _SignInSuccessDialog(session: session, missing: missing),
        );
      } else {
        _notice(signInFeedbackMessage(result));
      }
    } catch (_) {
      if (mounted) _notice('无法准备定位签到，请检查权限后重试。');
    } finally {
      if (_locating) await service.cancel();
      _locating = false;
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _startSignOut() async {
    if (!mounted || _preparing) return;
    final service = _locationService;
    final session = ref.read(authProvider).asData?.value;
    final activityId = int.tryParse(widget.activityId);
    if (!service.supported) {
      _notice('当前设备尚不支持定位签退检查。');
      return;
    }
    if (session == null || activityId == null || activityId <= 0) {
      _notice('登录状态或活动信息不可用。');
      return;
    }
    final generation = _operationGeneration;
    setState(() => _preparing = true);
    bool stillActive() =>
        mounted &&
        generation == _operationGeneration &&
        _foreground &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled &&
        identical(session, ref.read(authProvider).asData?.value);
    try {
      if (!await ensureSignLocationPermission(
        context: context,
        ref: ref,
        service: service,
        isActive: stillActive,
        use: SignLocationUse.signOut,
      )) {
        return;
      }

      MissingSignConfirmation? confirmed;
      while (stillActive()) {
        _locating = true;
        final result = await ref
            .read(directSignOutRunnerProvider)
            .begin(
              activityId: activityId,
              confirmedMissing: confirmed,
              isActive: () {
                final privacy = ref.read(privacyChoicesProvider).asData?.value;
                return stillActive() &&
                    privacy?.policy == true &&
                    privacy?.location == true;
              },
            );
        await service.cancel();
        _locating = false;
        if (!mounted || !stillActive()) return;
        if (result.kind == DirectSignOutCheckKind.needsConfirmation) {
          final confirmation = result.confirmation;
          if (confirmation == null) return;
          final route = DialogRoute<bool>(
            context: context,
            builder: (_) => MissingSignConfirmationDialog(
              session: session,
              names: confirmation.names,
              expectedReduceScore: confirmation.expectedReduceScore,
              continuation: '继续后仅检查位置，尚未完成签退。',
              actionLabel: '继续检查',
            ),
          );
          final accepted = await Navigator.of(context).push(route);
          await route.completed;
          if (accepted != true || !stillActive()) return;
          confirmed = confirmation;
          continue;
        }
        if (result.kind == DirectSignOutCheckKind.mayContinue &&
            result.signId != null) {
          context.push(
            '${RouteNames.activity}/$activityId/evaluation-preview',
            extra: SignOutEvaluationRouteContext(
              query: SignOutEvaluationRuleQuery.checked(
                activityId: activityId,
                signId: result.signId!,
                initialType: 1,
              ),
              session: session,
            ),
          );
        } else if (result.kind == DirectSignOutCheckKind.locationRejected &&
            result.signId != null) {
          _noticeLocationFailure(
            session,
            result.signId!,
            result.message?.trim().isNotEmpty == true
                ? result.message!
                : '签退位置检查未通过。',
            signOut: true,
          );
        } else {
          _notice(
            result.message?.isNotEmpty == true
                ? result.message!
                : '签退位置检查未通过，请查看签退情况。',
          );
        }
        return;
      }
    } catch (_) {
      if (mounted && stillActive()) _notice('无法准备签退检查，请重试。');
    } finally {
      if (_locating) await service.cancel();
      _locating = false;
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _showIdentity(
    AuthSession session,
    int signId,
    String message, {
    required bool signOut,
  }) async {
    final generation = _operationGeneration;
    final activityId = int.tryParse(widget.activityId);
    final observation = await showDialog<SignAuthorizationObservation>(
      context: context,
      builder: (_) => SignIdentityDialog(
        session: session,
        signId: signId,
        message: message,
      ),
    );
    if (!mounted ||
        !_foreground ||
        generation != _operationGeneration ||
        !identical(session, ref.read(authProvider).asData?.value)) {
      return;
    }
    if (observation?.authorizedBranch == true) {
      ref.invalidate(activitySignButtonProvider(widget.activityId));
      if (signOut && activityId != null && activityId > 0) {
        context.push(
          '${RouteNames.activity}/$activityId/evaluation-preview',
          extra: SignOutEvaluationRouteContext(
            query: SignOutEvaluationRuleQuery.checked(
              activityId: activityId,
              signId: signId,
            ),
            session: session,
          ),
        );
      } else if (!signOut && observation!.missingNames?.isNotEmpty == true) {
        await showDialog<void>(
          context: context,
          builder: (_) => _SignInSuccessDialog(
            session: session,
            missing: observation.missingNames!,
          ),
        );
      } else if (!signOut) {
        _notice('签到成功。');
      }
    }
  }

  void _noticeLocationFailure(
    AuthSession session,
    int signId,
    String message, {
    required bool signOut,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: '处理',
          onPressed: () async {
            final generation = _operationGeneration;
            bool current() =>
                mounted &&
                _foreground &&
                generation == _operationGeneration &&
                (ModalRoute.isCurrentOf(context) ?? true) &&
                identical(session, ref.read(authProvider).asData?.value);
            if (!current()) return;
            final action = await showDialog<bool>(
              context: context,
              builder: (dialog) => AlertDialog(
                title: const Text('位置校验未通过'),
                content: Text(message),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: const Text('重新定位'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text('出示身份码'),
                  ),
                ],
              ),
            );
            if (!current()) return;
            if (action == true) {
              await (signOut ? _startSignOut() : _start());
            } else if (action == false) {
              await _showIdentity(session, signId, message, signOut: signOut);
            }
          },
        ),
      ),
    );
  }

  Future<void> _startAuthorizedSignOut() async {
    if (!mounted || _preparing) return;
    final session = ref.read(authProvider).asData?.value;
    final activityId = int.tryParse(widget.activityId);
    if (session == null || activityId == null || activityId <= 0) {
      _notice('登录状态或活动信息不可用。');
      return;
    }
    final generation = _operationGeneration;
    bool current() =>
        mounted &&
        generation == _operationGeneration &&
        _foreground &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled &&
        identical(session, ref.read(authProvider).asData?.value);
    setState(() => _preparing = true);
    try {
      _checkingAuthorized = true;
      final result = await ref
          .read(directSignOutRunnerProvider)
          .authorizedPreview(activityId: activityId, isActive: current);
      if (!mounted || !current()) return;
      if (result.kind == DirectSignOutCheckKind.mayContinue &&
          result.signId != null) {
        context.push(
          '${RouteNames.activity}/$activityId/evaluation-preview',
          extra: SignOutEvaluationRouteContext(
            query: SignOutEvaluationRuleQuery.checked(
              activityId: activityId,
              signId: result.signId!,
            ),
            session: session,
          ),
        );
      } else {
        _notice(result.message ?? '无法检查签退授权，请重试。');
      }
    } finally {
      _checkingAuthorized = false;
      if (mounted) setState(() => _preparing = false);
    }
  }

  void _notice(String message) {
    if (!mounted) return;
    showAppToast(context, message);
  }

  /// 08 签到面板容器（panelFill 底 + panelBorder 边，圆角 10，
  /// padding 13/13/13/2，上边距 14）。
  Widget _signPanel({required Widget child}) {
    final tokens = context.protoTokens;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(13, 13, 13, 2),
      decoration: BoxDecoration(
        color: tokens.detailPanelFill,
        border: Border.all(color: tokens.detailPanelBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: child,
    );
  }

  /// 08 面板头（eyebrow「我的参与」10px + 「签到与签退」14px w600 + 状态 chip）。
  Widget _panelHeader({String? chipText, ProtoDetailChipTone? chipTone}) {
    final tokens = context.protoTokens;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '我的参与',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 10,
                    color: tokens.detailEyebrow,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '签到与签退',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.detailTitle,
                  ),
                ),
              ],
            ),
            if (chipText != null)
              ProtoDetailChip(label: chipText, tone: chipTone),
          ],
        ),
        const SizedBox(height: 5),
      ],
    );
  }

  /// 08 签到行（minHeight 51；首行无顶边，其余顶边 signRowDivider；
  /// 标题 12px w600 + 副信息 10px；整行可点时包 InkWell，
  /// 与尾部小按钮同行为——点标题与点按钮效果一致）。
  Widget _signRow({
    required bool first,
    required String title,
    String? sub,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    final tokens = context.protoTokens;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 51),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(top: BorderSide(color: tokens.detailSignRowDivider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.detailTitle,
                  ),
                ),
                if (sub != null && sub.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    sub,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 10,
                      color: tokens.detailSignSub,
                    ),
                  ),
                ],
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
    final tap = onTap;
    if (tap == null) return row;
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(7),
      child: row,
    );
  }

  String _statusText(ActivitySignButton button) {
    if (button.buttonType == 2 && button.handleStatus == 1) return '签退已处理';
    return switch (button.displayButtonStatus ?? button.buttonStatus) {
      1 => '未开始',
      2 => '已开放',
      3 => '已停止',
      _ => '状态待确认',
    };
  }

  (String, ProtoDetailChipTone?) _chipState(ActivitySignButton button) {
    if (button.buttonType == 2 && button.handleStatus == 1) {
      return ('已完成', ProtoDetailChipTone.green);
    }
    if (button.buttonType == 1 &&
        button.buttonStatus == 2 &&
        button.isHide == 0) {
      return ('签到开放', ProtoDetailChipTone.gold);
    }
    if (button.buttonType == 2 &&
        button.buttonStatus == 2 &&
        button.handleStatus == 0) {
      return ('签退开放', ProtoDetailChipTone.gold);
    }
    return ('暂未开放', ProtoDetailChipTone.gold);
  }

  @override
  Widget build(BuildContext context) {
    final activityId = widget.activityId;
    final session = ref.watch(authProvider).asData?.value;
    final guarded = ref.watch(activitySignInProvider);
    final parsedActivityId = int.tryParse(activityId);
    ref.listen(authProvider, (previous, next) {
      if (!identical(previous?.asData?.value, next.asData?.value)) {
        _operationGeneration++;
        if (_locating) _locationService.cancel();
      }
    });
    final result = ref.watch(activitySignButtonProvider(activityId));
    return result.when(
      skipLoadingOnRefresh: false,
      skipError: false,
      loading: () => _signPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_panelHeader(), const AppText('正在读取签到状态…')],
        ),
      ),
      error: (error, _) => _signPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _panelHeader(),
            AppErrorState(
              message: error is ApiException ? error.message : '签到状态加载失败。',
              onRetry: () =>
                  ref.invalidate(activitySignButtonProvider(activityId)),
            ),
          ],
        ),
      ),
      data: (button) {
        final signId = button.id;
        final guard =
            session == null || parsedActivityId == null || signId == null
            ? null
            : guarded[(session.openId, parsedActivityId, signId)];
        var rowIndex = 0;
        Widget signRow({
          required String title,
          String? sub,
          required Widget trailing,
          VoidCallback? onTap,
        }) {
          final first = rowIndex == 0;
          rowIndex++;
          return _signRow(
            first: first,
            title: title,
            sub: sub,
            trailing: trailing,
            onTap: onTap,
          );
        }

        final statusText = _statusText(button);
        final missNote = button.missSignNum != null && button.missSignNum! > 0
            ? ' · 缺签 ${button.missSignNum} 次'
            : '';
        final signInAvailable =
            button.buttonType == 1 &&
            button.buttonStatus == 2 &&
            button.isHide == 0 &&
            button.id != null &&
            button.id! > 0;
        // 2-3 A（用户 2026-11-20 决定）：完成态批次行行尾改绿色文字
        // 代替按钮，未完成时保持现有按钮/状态不变。签退完成以服务端
        // handleStatus 为准（接口文档：buttonType=2 且 handleStatus=1
        // 已处理）；签到完成以本会话签到守卫为准——服务端未确认
        // type=1 的 handleStatus 含义，不据此断言。
        final signedIn =
            button.buttonType == 1 && guard == SignInResultKind.succeeded;
        final signedOut = button.buttonType == 2 && button.handleStatus == 1;
        final Widget batchTrailing;
        if (signedIn || signedOut) {
          batchTrailing = Text(
            signedOut ? '已签退' : '已签到',
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 11,
              color: context.protoTokens.detailInlineOk,
            ),
          );
        } else {
          final String signInLabel;
          if (_preparing) {
            signInLabel = '正在准备签到…';
          } else {
            signInLabel = switch (guard) {
              SignInResultKind.uncertain => '签到结果待确认',
              SignInResultKind.inFlight => '签到处理中…',
              _ => '定位签到',
            };
          }
          batchTrailing = signInAvailable
              ? ProtoSmallButton(
                  label: signInLabel,
                  onPressed: _preparing || guard != null ? null : _start,
                )
              : const SizedBox.shrink();
        }
        final signInPressed = _preparing || guard != null ? null : _start;

        void openScan() => context.push(RouteNames.scanSign, extra: activityId);

        void showSignOutCheck() {
          ref.invalidate(activitySignOutCheckProvider(activityId));
          // 08 签退前检查 sheet（`detail_page.dart` 的
          // `_showSignoutCheckSheet`）：弹窗改 bottom sheet。
          showProtoDetailSheet<void>(
            context,
            _SignOutCheckSheet(
              activityId: activityId,
              onAuthorized:
                  !_preparing &&
                      button.authorizedBranch &&
                      session != null &&
                      parsedActivityId != null &&
                      parsedActivityId > 0
                  ? () {
                      if (mounted &&
                          identical(
                            session,
                            ref.read(authProvider).asData?.value,
                          )) {
                        _startAuthorizedSignOut();
                      }
                    }
                  : null,
              onLocate:
                  !_preparing &&
                      !button.authorizedBranch &&
                      session != null &&
                      parsedActivityId != null &&
                      parsedActivityId > 0
                  ? () {
                      if (mounted &&
                          identical(
                            session,
                            ref.read(authProvider).asData?.value,
                          )) {
                        _startSignOut();
                      }
                    }
                  : null,
              onScan: !_preparing && session != null
                  ? () {
                      if (mounted &&
                          identical(
                            session,
                            ref.read(authProvider).asData?.value,
                          )) {
                        openScan();
                      }
                    }
                  : null,
              onPreview:
                  parsedActivityId != null &&
                      parsedActivityId > 0 &&
                      signId != null &&
                      signId > 0 &&
                      session != null
                  ? () {
                      if (!mounted ||
                          !identical(
                            session,
                            ref.read(authProvider).asData?.value,
                          )) {
                        return;
                      }
                      context.push(
                        '${RouteNames.activity}/$parsedActivityId/evaluation-preview',
                        extra: SignOutEvaluationRouteContext(
                          query: SignOutEvaluationRuleQuery.preview(
                            activityId: parsedActivityId,
                            signId: signId,
                          ),
                          session: session,
                        ),
                      );
                    }
                  : null,
            ),
          );
        }

        void showMyEvaluation() {
          ref.invalidate(mySignOutEvaluationProvider(parsedActivityId!));
          showDialog<void>(
            context: context,
            builder: (_) => MySignOutEvaluationDialog(
              activityId: parsedActivityId,
              session: session!,
            ),
          );
        }

        // 08 批次 sheet（`pf_sheets.dart` 的 `showPfBatchSheet`）：
        // 弹窗改 bottom sheet（G8 同款）。
        void showRecords() => showProtoDetailSheet<void>(
          context,
          _ActivitySignRecordsSheet(activityId: activityId),
        );

        final (chipText, chipTone) = _chipState(button);
        final rows = <Widget>[
          signRow(
            title: button.name?.isNotEmpty == true
                ? button.name!
                : '当前签到批次信息暂不可用',
            sub: '$statusText$missNote',
            trailing: batchTrailing,
            onTap: signInAvailable && !signedIn && !signedOut
                ? signInPressed
                : null,
          ),
          if (button.buttonType == 2 &&
              button.buttonStatus == 2 &&
              button.handleStatus == 0)
            signRow(
              title: '查看签退情况',
              trailing: ProtoSmallButton(
                label: '查看',
                onPressed: showSignOutCheck,
              ),
              onTap: showSignOutCheck,
            ),
          if (button.buttonType == 2 &&
              button.handleStatus == 1 &&
              parsedActivityId != null &&
              parsedActivityId > 0 &&
              session != null)
            signRow(
              title: '查看我的评价',
              trailing: ProtoSmallButton(
                label: '查看',
                onPressed: showMyEvaluation,
              ),
              onTap: showMyEvaluation,
            ),
          if (button.buttonStatus == 2 &&
              ((button.buttonType == 1 && [1, 2].contains(button.isHide)) ||
                  (button.buttonType == 2 && button.handleStatus == 0)))
            signRow(
              title: '扫描活动二维码',
              trailing: ProtoSmallButton(
                label: '扫码',
                onPressed: _preparing ? null : openScan,
              ),
              onTap: _preparing ? null : openScan,
            ),
          signRow(
            title: '查看本活动签到记录',
            trailing: ProtoSmallButton(label: '查看', onPressed: showRecords),
            onTap: showRecords,
          ),
        ];
        return _signPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _panelHeader(chipText: chipText, chipTone: chipTone),
              ...rows,
            ],
          ),
        );
      },
    );
  }
}

class _SignInSuccessDialog extends ConsumerWidget {
  const _SignInSuccessDialog({required this.session, required this.missing});
  final Object session;
  final List<String> missing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void closeIfActive() {
      if (!context.mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    }

    ref.listen(authProvider, (_, next) {
      if (!identical(session, next.asData?.value)) {
        closeIfActive();
      }
    });
    if (!identical(session, ref.watch(authProvider).asData?.value)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => closeIfActive());
    }
    return AlertDialog(
      title: const Text('签到成功'),
      content: SingleChildScrollView(
        child: Text('尚未完成的签到：${missing.join('、')}'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('知道了'),
        ),
      ],
    );
  }
}

/// 签退情况 bottom sheet（08 详情页签退前检查 sheet 的正式项目版：
// 标题 + 状态说明 + 条件动作；原为 AlertDialog，改 bottom sheet）。
class _SignOutCheckSheet extends ConsumerStatefulWidget {
  const _SignOutCheckSheet({
    required this.activityId,
    this.onPreview,
    this.onLocate,
    this.onScan,
    this.onAuthorized,
  });
  final String activityId;
  final VoidCallback? onPreview;
  final VoidCallback? onLocate;
  final VoidCallback? onScan;
  final VoidCallback? onAuthorized;

  @override
  ConsumerState<_SignOutCheckSheet> createState() => _SignOutCheckSheetState();
}

class _SignOutCheckSheetState extends ConsumerState<_SignOutCheckSheet>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(activitySignOutCheckProvider(widget.activityId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final check = ref.watch(activitySignOutCheckProvider(widget.activityId));
    void closeAndContinue(VoidCallback next) {
      final route = ModalRoute.of(context);
      Navigator.pop(context);
      if (route == null) {
        next();
      } else {
        route.completed.then((_) => next());
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        protoSheetHeading(context, '签退情况'),
        check.when(
          skipLoadingOnRefresh: false,
          skipError: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: error is ApiException ? error.message : '签退情况查询失败。',
            onRetry: () =>
                ref.invalidate(activitySignOutCheckProvider(widget.activityId)),
          ),
          data: (result) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result.judgeSignOut == 1)
                protoSheetText(context, '你已成功签退。')
              else if (result.judgeSignOut == 3)
                protoSheetText(context, '签退已关闭。')
              else ...[
                protoSheetText(
                  context,
                  result.missingNames == null
                      ? '漏签情况暂无法确认。'
                      : result.missingNames!.isEmpty
                      ? '当前未查询到漏签批次。'
                      : '尚未完成的签到：${result.missingNames!.join('、')}',
                ),
                if (widget.onAuthorized != null) ...[
                  const SizedBox(height: 8),
                  ProtoDetailButton.secondary(
                    flex: false,
                    label: '评价并签退（已授权）',
                    onPressed: () => closeAndContinue(widget.onAuthorized!),
                  ),
                ],
                if (result.checkOutType == 0 && widget.onLocate != null) ...[
                  protoSheetText(context, '可先检查位置；此步骤不会完成签退。'),
                  const SizedBox(height: 8),
                  ProtoDetailButton.secondary(
                    flex: false,
                    label: '定位检查',
                    onPressed: () => closeAndContinue(widget.onLocate!),
                  ),
                ],
                if ((result.checkOutType == 1 || result.checkOutType == 2) &&
                    widget.onAuthorized == null &&
                    widget.onScan != null) ...[
                  const SizedBox(height: 8),
                  ProtoDetailButton.secondary(
                    flex: false,
                    label: '扫描签退二维码',
                    onPressed: () => closeAndContinue(widget.onScan!),
                  ),
                ],
                if (result.judgeSignOut == 2 &&
                    widget.onPreview != null &&
                    widget.onAuthorized == null) ...[
                  const SizedBox(height: 8),
                  ProtoDetailButton.secondary(
                    flex: false,
                    label: '查看评价项目（预览）',
                    onPressed: () => closeAndContinue(widget.onPreview!),
                  ),
                ],
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 15),
          child: ProtoDetailButton.secondary(
            flex: false,
            label: '关闭',
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }
}

/// 本活动签到记录 bottom sheet（08 `showPfBatchSheet` 的行样式：
// 圆点 + 名称 + 时间 + 状态标签；原为 AlertDialog，改 bottom sheet）。
class _ActivitySignRecordsSheet extends ConsumerWidget {
  const _ActivitySignRecordsSheet({required this.activityId});
  final String activityId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.protoTokens;
    final records = ref.watch(activitySignRecordsProvider(activityId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        protoSheetHeading(context, '本活动签到记录'),
        records.when(
          skipLoadingOnRefresh: false,
          skipError: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: error is ApiException ? error.message : '签到记录加载失败。',
            onRetry: () =>
                ref.invalidate(activitySignRecordsProvider(activityId)),
          ),
          data: (items) => items.isEmpty
              ? protoSheetText(context, '暂无签到记录')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in items)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: tokens.pfLine),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: tokens.pfBatchDot,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name.isEmpty ? '签到批次' : item.name,
                                    style: TextStyle(
                                      fontFamily: ProtoTokens.fontFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.pfText,
                                    ),
                                  ),
                                  if (item.date.isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    Text(
                                      item.date,
                                      style: TextStyle(
                                        fontFamily: ProtoTokens.fontFamily,
                                        fontSize: 10,
                                        color: tokens.pfMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            ProtoPfTag(
                              label: switch (item.status) {
                                1 => '未开始',
                                2 => '未签到',
                                3 => '已完成',
                                _ => '签到失败',
                              },
                              tone: item.status == 3
                                  ? ProtoPfTagTone.positive
                                  : ProtoPfTagTone.muted,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 15),
          child: ProtoDetailButton.secondary(
            flex: false,
            label: '关闭',
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }
}
