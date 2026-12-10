// 扫码签到签退页（08 `scan_page.dart` 1:1）。
//
// 顶部说明 + 取景框（高 clamp(190, 30dvh, 265)；光晕圆环 + 112
// 取景框 + 四角标 + 扫描线 2.8s ease-in-out alternate 动画）+
// 「打开相机扫码/关闭相机」46px 金按钮 + 底部提示
// 「相机仅用于识别活动二维码」。08 的是模拟取景框，正式项目在
// 取景框内放真实相机（MobileScanner）：未打开时为 08 的待机
// 取景框（渐变 + 光晕 + 框 + 图标 + 文案），打开后相机预览铺满
// 取景框，四角标 + 扫描线浮在预览上方。底部「模拟二维码」演示区
// 已按用户要求删除（08 注释），不移植。
// S7：解码/时效/权限/网络错误一律底部纯文本 _message，无弹窗。
// S9：相机不可用（MobileScanner errorBuilder）/ 非移动平台
// （supported 为 false）显示对应文案。

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../app/providers/core_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../privacy/data/privacy_repository.dart';
import '../../data/models/activity_sign_status.dart';
import '../../data/models/sign_out_evaluation_rule.dart';
import '../../domain/activity_sign_qr.dart';
import '../../domain/activity_sign_in.dart';
import '../providers/activity_sign_status_provider.dart';
import '../../domain/site_registration_qr.dart';
import '../../../../core/network/api_result.dart';
import '../providers/activity_provider.dart';
import '../providers/android_location_service.dart';
import '../providers/qr_sign_in_runner.dart';
import '../providers/qr_sign_out_runner.dart';
import 'sign_out_evaluation_page.dart';
import 'site_registration_page.dart';
import '../widgets/sign_in_feedback.dart';
import '../widgets/sign_location_permission.dart';
import '../widgets/sign_identity_dialog.dart';
import '../widgets/missing_sign_confirmation_dialog.dart';

typedef SignScannerBuilder = Widget Function(void Function(String) onScan);

class SignScanPage extends ConsumerStatefulWidget {
  const SignScanPage({super.key, this.activityId, this.scannerBuilder});
  final String? activityId;
  @visibleForTesting
  final SignScannerBuilder? scannerBuilder;
  @override
  ConsumerState<SignScanPage> createState() => _SignScanPageState();
}

class _SignScanPageState extends ConsumerState<SignScanPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  bool _scanning = false;
  bool _processing = false;
  bool _foreground = true;
  bool _ownDialog = false;
  int _generation = 0;
  String? _message;
  // _message 成功/失败：签到成功反馈为 soft，扫码失败/签退检查为 error。
  bool _messageIsError = true;
  int? _resultActivityId;
  ({int signId, bool signOut})? _authorizationTarget;
  late AndroidLocationService _location;

  late final AnimationController _scanController = AnimationController(
    vsync: this,
    // 原型 .pf-scan-line：2.8s ease-in-out infinite alternate。
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void initState() {
    super.initState();
    _location = ref.read(androidLocationServiceProvider);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final routeIsCurrent = ModalRoute.isCurrentOf(context) ?? true;
    if ((_scanning || (_processing && !_ownDialog)) && !routeIsCurrent) {
      _generation++;
      _scanning = false;
      _scanController.stop();
      _location.cancel();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _generation++;
      _location.cancel();
      if (mounted) {
        setState(() {
          _scanning = false;
          _authorizationTarget = null;
          _scanController.stop();
        });
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    _scanController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _location.cancel();
    super.dispose();
  }

  Future<void> _scan(String raw) async {
    if (!_scanning || _processing) return;
    final session = ref.read(authProvider).asData?.value;
    if (session == null) return;
    final generation = _generation;
    var needsLocationConsent = false;
    setState(() {
      _scanning = false;
      _scanController.stop();
      _processing = true;
      _message = null;
      _messageIsError = true;
      _resultActivityId = null;
      _authorizationTarget = null;
    });
    bool current() =>
        mounted &&
        _foreground &&
        generation == _generation &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        identical(session, ref.read(authProvider).asData?.value) &&
        (!needsLocationConsent ||
            (ref.read(privacyChoicesProvider).asData?.value.policy == true &&
                ref.read(privacyChoicesProvider).asData?.value.location ==
                    true));
    Future<bool> requestLocation(SignLocationUse use) async {
      _ownDialog = true;
      try {
        final allowed = await ensureSignLocationPermission(
          context: context,
          ref: ref,
          service: _location,
          isActive: current,
          use: use,
        );
        if (allowed) needsLocationConsent = true;
        return allowed && current();
      } finally {
        _ownDialog = false;
      }
    }

    final entry = widget.activityId == null
        ? ActivityQrEntry.scanner
        : ActivityQrEntry.detail;
    final offset = ref.read(dioClientProvider).activityServerClock.offsetMs;
    try {
      final payload = ActivitySignQrDecoder().decodePayload(raw, entry: entry);
      final rawType = payload['type'];
      final qrType = rawType is int
          ? rawType
          : rawType is String
          ? int.tryParse(rawType.trim())
          : null;
      if (entry == ActivityQrEntry.scanner && qrType == 2) {
        final site = SiteRegistrationQr.decode(raw);
        final result = await ref
            .read(activityRepositoryProvider)
            .checkSiteRegistration(
              site.payload,
              tokenGuard: (token) => current() && token == session.jwtToken,
            );
        if (!current()) return;
        switch (result) {
          case Success(:final data):
            if (data && mounted) {
              context.push(
                RouteNames.siteRegistration,
                extra: SiteRegistrationContext(site, session),
              );
            } else if (mounted) {
              setState(() => _message = '现场报名已关闭，请联系组织者。');
            }
          case Failure(:final exception):
            setState(() => _message = exception.message);
        }
        return;
      }
      final qr = ActivitySignQrDecoder().decode(
        raw,
        entry: entry,
        expectedActivityId: widget.activityId,
        nowMs: DateTime.now().millisecondsSinceEpoch,
        timeDistanceMs: offset,
      );
      if (!qr.freshness.permitsAttempt) {
        throw FormatException(
          qr.freshness == ActivityQrFreshness.expired
              ? '二维码已失效，请重新扫码。'
              : '二维码时效无法确认，请重新扫码。',
        );
      }
      if (qr.buttonType == 2) {
        QrMissingConfirmation? confirmed;
        while (current()) {
          final result = await ref
              .read(qrSignOutRunnerProvider)
              .begin(
                scan: raw,
                entry: entry,
                expectedActivityId: widget.activityId,
                timeDistanceMs: offset,
                isActive: current,
                confirmed: confirmed,
                requestLocationPermission: () =>
                    requestLocation(SignLocationUse.signOut),
              );
          if (!mounted || !current()) return;
          if (result.kind == QrSignOutKind.confirm &&
              result.confirmation != null) {
            final confirmation = result.confirmation!;
            final route = DialogRoute<bool>(
              context: context,
              builder: (_) => MissingSignConfirmationDialog(
                session: session,
                names: confirmation.names,
                expectedReduceScore: confirmation.score,
                continuation: '继续后仍需完成签退。',
                actionLabel: '继续',
              ),
            );
            _ownDialog = true;
            bool? accepted;
            try {
              accepted = await Navigator.of(context).push(route);
              await route.completed;
            } finally {
              _ownDialog = false;
            }
            if (accepted != true || !current()) return;
            confirmed = confirmation;
            continue;
          }
          if (result.kind == QrSignOutKind.mayContinue &&
              result.activityId != null &&
              result.signId != null) {
            context.push(
              '${RouteNames.activity}/${result.activityId}/evaluation-preview',
              extra: SignOutEvaluationRouteContext(
                query: SignOutEvaluationRuleQuery.checked(
                  activityId: result.activityId!,
                  signId: result.signId!,
                  initialType: result.initialEvaluationType,
                ),
                session: session,
              ),
            );
          } else {
            setState(() {
              _resultActivityId = result.activityId;
              final signId = result.signId;
              if (result.kind == QrSignOutKind.locationRejected &&
                  signId != null) {
                _authorizationTarget = (signId: signId, signOut: true);
              }
              _message = result.message ?? '签退检查未通过，请查看活动详情。';
            });
          }
          break;
        }
        return;
      }
      final result = await ref
          .read(qrSignInRunnerProvider)
          .begin(
            scan: raw,
            entry: entry,
            expectedActivityId: widget.activityId,
            timeDistanceMs: offset,
            isActive: current,
            requestLocationPermission: () =>
                requestLocation(SignLocationUse.signIn),
          );
      if (current()) {
        setState(() {
          _message = signInFeedbackMessage(result);
          _messageIsError = result.kind != SignInResultKind.succeeded;
          if (result.kind == SignInResultKind.locationRejected) {
            _resultActivityId = int.parse(qr.activityId);
            _authorizationTarget = (
              signId: int.parse(qr.signId),
              signOut: false,
            );
          }
        });
      }
    } on FormatException catch (error) {
      if (current()) setState(() => _message = error.message);
    } catch (_) {
      if (current()) setState(() => _message = '无法处理二维码，请重试。');
    } finally {
      await _location.cancel();
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _requestOrganizerAuthorization() async {
    final session = ref.read(authProvider).asData?.value;
    final target = _authorizationTarget;
    final activityId = _resultActivityId;
    final generation = _generation;
    if (session == null || target == null || activityId == null) return;
    final authorized = await showDialog<SignAuthorizationObservation>(
      context: context,
      builder: (_) => SignIdentityDialog(
        session: session,
        signId: target.signId,
        message: _message ?? '',
      ),
    );
    if (!mounted ||
        authorized?.authorizedBranch != true ||
        generation != _generation ||
        !_foreground ||
        !identical(session, ref.read(authProvider).asData?.value)) {
      return;
    }
    if (!target.signOut) {
      ref.invalidate(activitySignButtonProvider('$activityId'));
      ref.invalidate(activitySignRecordsProvider('$activityId'));
      setState(() {
        _authorizationTarget = null;
        _message = signInFeedbackMessage(
          SignInResult(
            SignInResultKind.succeeded,
            missingNames: authorized!.missingNames,
          ),
        );
        _messageIsError = false;
      });
      return;
    }
    setState(() => _authorizationTarget = null);
    context.push(
      '${RouteNames.activity}/$activityId/evaluation-preview',
      extra: SignOutEvaluationRouteContext(
        query: SignOutEvaluationRuleQuery.checked(
          activityId: activityId,
          signId: target.signId,
        ),
        session: session,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (!identical(previous?.asData?.value, next.asData?.value)) {
        _generation++;
        _location.cancel();
        setState(() {
          _authorizationTarget = null;
          _resultActivityId = null;
          _message = null;
        });
        if (_scanning) {
          setState(() {
            _scanning = false;
            _scanController.stop();
          });
        }
      }
    });
    final supported =
        widget.scannerBuilder != null ||
        (!kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS));
    final tokens = context.protoTokens;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '扫码签到签退',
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const ProtoPfRoundIcon('scan', size: 44, iconSize: 23),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '扫描活动二维码',
                            style: TextStyle(
                              fontFamily: ProtoTokens.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: tokens.pfText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '用于签到、签退或现场报名',
                            style: TextStyle(
                              fontFamily: ProtoTokens.fontFamily,
                              fontSize: 11,
                              height: 1.5,
                              color: tokens.pfMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                _ScanViewfinder(
                  scanning: _scanning,
                  controller: _scanController,
                  camera:
                      widget.scannerBuilder?.call(_scan) ??
                      _CameraView(onScan: _scan),
                ),
                const SizedBox(height: 14),
                if (_message != null)
                  ProtoPfInfoBox(
                    icon: _messageIsError ? 'info' : 'check',
                    text: _message!,
                    error: _messageIsError,
                  ),
                if (!supported)
                  const Text('当前平台尚不支持相机扫码。')
                else
                  SizedBox(
                    height: 46,
                    child: TextButton.icon(
                      onPressed: _processing || !_foreground
                          ? null
                          : () {
                              if (_scanning) {
                                setState(() {
                                  _scanning = false;
                                  _scanController.stop();
                                });
                              } else {
                                setState(() {
                                  _message = null;
                                  _resultActivityId = null;
                                  _authorizationTarget = null;
                                  _scanning = true;
                                  _scanController.repeat(reverse: true);
                                });
                              }
                            },
                      icon: ProtoIcon(
                        _scanning ? 'close' : 'camera',
                        size: 18,
                        color: Colors.white,
                      ),
                      label: Text(
                        _scanning
                            ? '关闭相机'
                            : _processing
                            ? '正在处理…'
                            : '打开相机扫码',
                        style: const TextStyle(
                          fontFamily: ProtoTokens.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: tokens.pfPrimary,
                        disabledBackgroundColor: tokens.pfPrimaryDisabledFill,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    ),
                  ),
                const ProtoPfFooterNote('相机仅用于识别活动二维码', icon: 'shield'),
                if (_resultActivityId != null)
                  TextButton(
                    onPressed: () => context.push(
                      '${RouteNames.activity}/$_resultActivityId',
                    ),
                    child: const Text('查看活动详情'),
                  ),
                if (_authorizationTarget != null)
                  TextButton(
                    onPressed: _requestOrganizerAuthorization,
                    child: const Text('向负责人出示身份码'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 取景框（08 `scan_page.dart` 的 `_Scanner`：高 clamp(190, 30dvh, 265)；
// 光晕圆环 + 112 取景框 + 四角标 + 中间图标 + 扫描线动画）。
// 正式项目：打开相机后真实预览铺满取景框，四角标 + 扫描线浮在上方，
// 底部文案区加深色渐变罩以保证可读；未打开时为 08 的待机取景框。
class _ScanViewfinder extends StatelessWidget {
  const _ScanViewfinder({
    required this.scanning,
    required this.controller,
    required this.camera,
  });

  final bool scanning;
  final AnimationController controller;
  final Widget camera;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return RepaintBoundary(
      child: Container(
        clipBehavior: Clip.antiAlias,
        height: (MediaQuery.of(context).size.height * 0.30).clamp(190.0, 265.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tokens.pfScannerFrom, tokens.pfScannerTo],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (scanning) Positioned.fill(child: camera),
            if (scanning)
              // 底部文案罩：相机预览上方保证文字可读。
              // 装饰层不吃点击（IgnorePointer），点按透传到下方相机。
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 110,
                child: IgnorePointer(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0x80000000)],
                      ),
                    ),
                  ),
                ),
              ),
            if (!scanning)
              // 光晕：240 圆环 + 两层扩散影（原型 box-shadow 0 0 0 35/70；
              // Flutter BoxShadow 后画的盖住先画的，必须反着列）。
              Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.pfHaloBorder),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.pfHaloRing70,
                      blurRadius: 0,
                      spreadRadius: 70,
                    ),
                    BoxShadow(
                      color: tokens.pfHaloRing35,
                      blurRadius: 0,
                      spreadRadius: 35,
                    ),
                  ],
                ),
              ),
            // 取景框 + 文案是纯装饰（IgnorePointer），不挡下方相机手势。
            IgnorePointer(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        for (final corner in _corners())
                          Positioned(
                            left: corner.$1,
                            top: corner.$2,
                            right: corner.$3,
                            bottom: corner.$4,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                border: Border(
                                  left: corner.$1 != null
                                      ? BorderSide(
                                          color: tokens.pfFrameCorner,
                                          width: 2,
                                        )
                                      : BorderSide.none,
                                  top: corner.$2 != null
                                      ? BorderSide(
                                          color: tokens.pfFrameCorner,
                                          width: 2,
                                        )
                                      : BorderSide.none,
                                  right: corner.$3 != null
                                      ? BorderSide(
                                          color: tokens.pfFrameCorner,
                                          width: 2,
                                        )
                                      : BorderSide.none,
                                  bottom: corner.$4 != null
                                      ? BorderSide(
                                          color: tokens.pfFrameCorner,
                                          width: 2,
                                        )
                                      : BorderSide.none,
                                ),
                                borderRadius: BorderRadius.only(
                                  topLeft:
                                      corner.$1 != null && corner.$2 != null
                                      ? const Radius.circular(5)
                                      : Radius.zero,
                                  topRight:
                                      corner.$3 != null && corner.$2 != null
                                      ? const Radius.circular(5)
                                      : Radius.zero,
                                  bottomLeft:
                                      corner.$1 != null && corner.$4 != null
                                      ? const Radius.circular(5)
                                      : Radius.zero,
                                  bottomRight:
                                      corner.$3 != null && corner.$4 != null
                                      ? const Radius.circular(5)
                                      : Radius.zero,
                                ),
                              ),
                            ),
                          ),
                        if (!scanning)
                          ProtoIcon(
                            'camera',
                            size: 31,
                            strokeWidth: 1.15,
                            color: tokens.pfGlyph,
                          ),
                        if (scanning)
                          AnimatedBuilder(
                            animation: controller,
                            builder: (context, _) {
                              final eased = Curves.easeInOut.transform(
                                controller.value,
                              );
                              return Positioned(
                                left: 6,
                                right: 6,
                                top: 13 + 75 * eased,
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    color: tokens.pfScanLine,
                                    borderRadius: BorderRadius.circular(1),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x80D9902D),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    scanning ? '正在识别活动二维码' : '准备好后打开相机',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scanning ? Colors.white : tokens.pfScannerStrong,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    scanning ? '将二维码放入框内' : '对准活动现场提供的二维码',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 10,
                      color: scanning
                          ? const Color(0xFFD8D8D8)
                          : tokens.pfScannerSpan,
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

  /// 四角标的位置（left, top, right, bottom），其余为 null。
  List<(double?, double?, double?, double?)> _corners() {
    return const [
      (0, 0, null, null),
      (null, 0, 0, null),
      (0, null, null, 0),
      (null, null, 0, 0),
    ];
  }
}

class _CameraView extends StatefulWidget {
  const _CameraView({required this.onScan});
  final void Function(String) onScan;
  @override
  State<_CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<_CameraView> {
  final _controller = MobileScannerController(formats: [BarcodeFormat.qrCode]);
  bool _detected = false;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
    controller: _controller,
    onDetect: (capture) {
      if (_detected) return;
      for (final barcode in capture.barcodes) {
        final value = barcode.rawValue;
        if (value != null && value.isNotEmpty) {
          _detected = true;
          widget.onScan(value);
          return;
        }
      }
    },
    errorBuilder: (_, _) => const Center(child: Text('相机不可用，请检查系统相机权限。')),
  );
}
