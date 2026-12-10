import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/proto_tokens.dart';
import '../../../../core/image/app_network_image.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/services/external_link_service.dart';
import '../../../../core/widgets/content_width.dart';
import '../../../../shared/widgets/auto_link_text.dart';
import '../../../../shared/widgets/escape_pop.dart';
import '../../../../shared/widgets/foundation/foundation.dart';
import '../../../../shared/widgets/proto_icon.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/data/models/user_model.dart';
import '../../../profile/presentation/providers/user_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../data/models/activity.dart';
import '../../data/models/activity_detail_metadata.dart';
import '../../data/models/activity_detail_snapshot.dart';
import '../../data/models/activity_team.dart';
import '../../data/models/enrollment_info.dart';
import '../../data/models/enrollment_type.dart';
import '../../data/repositories/activity_repository.dart';
import '../../domain/activity_business_state.dart';
import '../../domain/activity_registration_draft.dart';
import '../../domain/activity_registration_choices.dart';
import '../../domain/activity_ranking_service.dart';
import '../providers/activity_registration_draft_provider.dart';
import '../providers/activity_registration_submission_provider.dart';
import '../providers/activity_registration_runner.dart';
import '../providers/activity_registration_queue_provider.dart';
import '../providers/activity_provider.dart';
import '../providers/my_activities_provider.dart';
import '../providers/activity_sign_status_provider.dart';
import '../widgets/activity_sign_status_section.dart';
import '../widgets/pending_sign_in_section.dart';
import '../widgets/capacity_indicator.dart';
import '../widgets/registration_countdown.dart';
import '../widgets/signup/signup_action_bar.dart';
import '../widgets/signup/signup_action_panel.dart';
import '../widgets/signup_button.dart';

class ActivityDetailPage extends ConsumerStatefulWidget {
  const ActivityDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ActivityDetailPage> createState() => _ActivityDetailPageState();
}

class _ActivityDetailPageState extends ConsumerState<ActivityDetailPage>
    with WidgetsBindingObserver {
  static const _rankingService = ActivityRankingService();
  bool _submitting = false;
  bool _descriptionExpanded = false;
  ActivityDetailSnapshot? _latestSnapshot;
  Future<ActivityDetailSnapshot?>? _detailReloadInFlight;
  Timer? _detailReuseTimer;
  bool _canReuseDetail = false;
  Timer? _transitionTimer;
  DateTime? _scheduledTransition;
  int _sessionGeneration = 0;
  int _detailVersion = 0;
  String? _progressLabel;
  List<String> _teamScopeErrors = const [];
  VoidCallback? _releaseValidation;
  final _signupKey = GlobalKey();
  bool _foreground = true;
  bool _routeActive = true;
  late DateTime _enteredAt;
  bool? _enteredBeforeRegistration;

  /// 快速定位的 4 个锚点（08 wayfinder：报名/内容/规则/组织）。
  final _enrollKey = GlobalKey();
  final _contentKey = GlobalKey();
  final _rulesKey = GlobalKey();
  final _organizersKey = GlobalKey();

  /// 预报名提示（08 `_buildStickyFooter` / `_buildPreNotice`）：
  /// 每次打开页面重置；出现时下一帧淡入，点关闭先淡出、动画结束后再卸载。
  bool _preNoticeDismissed = false;
  bool _preNoticeVisible = false;
  bool _preNoticeFadeInArmed = false;

  void _jumpTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 300),
      alignment: 0,
    );
  }

  DateTime _now() => ref.read(activityRegistrationNowProvider)();

  @override
  void initState() {
    super.initState();
    ref.read(currentUserProvider);
    _enteredAt = _now();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled;
    if (!_routeActive && active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _routeActive) {
          ref.invalidate(activitySignButtonProvider(widget.id));
        }
      });
    }
    _routeActive = active;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _transitionTimer?.cancel();
      _scheduledTransition = null;
      return;
    }
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(activitySignButtonProvider(widget.id));
      _scheduledTransition = null;
      final snapshot = _latestSnapshot;
      if (snapshot != null) _expireDraftIfNoLongerUsable(snapshot);
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final release = _releaseValidation;
    if (release != null) scheduleMicrotask(release);
    _transitionTimer?.cancel();
    _detailReuseTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ActivityDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id == widget.id) return;
    _enteredAt = _now();
    _enteredBeforeRegistration = null;
    _preNoticeDismissed = false;
    _preNoticeVisible = false;
    _preNoticeFadeInArmed = false;
    final release = _releaseValidation;
    if (release != null) scheduleMicrotask(release);
    _releaseValidation = null;
    _transitionTimer?.cancel();
    _transitionTimer = null;
    _scheduledTransition = null;
    _latestSnapshot = null;
    _detailReloadInFlight = null;
    _forgetRecentDetail();
    _submitting = false;
    _progressLabel = null;
    _teamScopeErrors = const [];
    _detailVersion++;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(activityRegistrationQueueProvider);
    ref.watch(authProvider);
    ref.listen(authProvider, (previous, next) {
      if (!identical(previous, next)) {
        _enteredAt = _now();
        _enteredBeforeRegistration = null;
        _preNoticeDismissed = false;
        _preNoticeVisible = false;
        _preNoticeFadeInArmed = false;
        _releaseValidation?.call();
        _releaseValidation = null;
        _sessionGeneration++;
        _submitting = false;
        _progressLabel = null;
        _teamScopeErrors = const [];
        _latestSnapshot = null;
        _detailReloadInFlight = null;
        _forgetRecentDetail();
      }
    });
    ref.listen(activityDetailSnapshotProvider(widget.id), (_, next) {
      if (next.isLoading || next.hasError) {
        _detailVersion++;
        _forgetRecentDetail();
      } else if (next.asData?.value case final snapshot?) {
        if (!identical(snapshot, _latestSnapshot)) _detailVersion++;
        _rememberSnapshot(snapshot);
        _expireDraftIfNoLongerUsable(snapshot);
      }
    });
    final detail = ref.watch(activityDetailSnapshotProvider(widget.id));
    ref.watch(activityRegistrationDraftStoreProvider);
    ref.watch(activityRegistrationSubmissionProvider);
    final providerSnapshot = detail.asData?.value;
    if (!detail.isLoading &&
        !detail.hasError &&
        providerSnapshot != null &&
        !identical(providerSnapshot, _latestSnapshot)) {
      _rememberSnapshot(providerSnapshot);
    }
    final snapshot = _latestSnapshot;
    if (snapshot == null) {
      return detail.when(
        skipLoadingOnRefresh: false,
        loading: () => _loadingScaffold(),
        error: (error, _) => _errorScaffold(error),
        data: (_) => _loadingScaffold(),
      );
    }
    return _detailScaffold(
      snapshot,
      signStatusCurrent:
          !detail.isLoading &&
          !detail.hasError &&
          identical(snapshot, providerSnapshot),
    );
  }

  // 自定义头部（无 AppBar）须顶开状态栏：SafeArea 包在 body 外层，
  // 脚手架底色与详情底色一致，留白不断色。
  Scaffold _loadingScaffold() => Scaffold(
    backgroundColor: context.protoTokens.detailView,
    body: SafeArea(
      top: true,
      child: EscapePop(
        child: Container(
          color: context.protoTokens.detailView,
          child: Column(
            children: [
              _buildDetailHeader(context),
              const Expanded(child: Center(child: AppLoading())),
            ],
          ),
        ),
      ),
    ),
  );

  Scaffold _errorScaffold(Object error) => Scaffold(
    backgroundColor: context.protoTokens.detailView,
    body: SafeArea(
      top: true,
      child: EscapePop(
        child: Container(
          color: context.protoTokens.detailView,
          child: Column(
            children: [
              _buildDetailHeader(context),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
                  children: [
                    PendingSignInSection(activityId: widget.id),
                    AppErrorState(
                      message: error is ApiException
                          ? error.message
                          : '活动详情加载失败。',
                      onRetry: () => unawaited(_reloadDetailSnapshot()),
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

  /// 08 顶栏（48px：返回 + 居中「活动详情」+ 44 宽占位）。
  Widget _buildDetailHeader(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: tokens.detailView,
        border: Border(bottom: BorderSide(color: tokens.detailHeadBorder)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            height: 42,
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const ProtoIcon('back', size: 18, strokeWidth: 1.8),
              color: tokens.detailHeadText,
              padding: EdgeInsets.zero,
              tooltip: '返回活动列表',
            ),
          ),
          Expanded(
            child: Text(
              '活动详情',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.02 * 16,
                color: tokens.detailHeadText,
              ),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  /// 08 预报名浮动提示（底部栏上方 8px；卡片见公共组件
  /// [ProtoFloatingNotice]，本页只留何时出现的状态机）。
  Widget _buildPreNotice() {
    return ProtoFloatingNotice(
      text: '预报名不占名额，关闭应用后无法发起报名！',
      visible: _preNoticeVisible,
      onClose: () => setState(() => _preNoticeVisible = false),
      onHidden: () {
        if (mounted) setState(() => _preNoticeDismissed = true);
      },
    );
  }

  Widget _detailScaffold(
    ActivityDetailSnapshot snapshot, {
    required bool signStatusCurrent,
  }) {
    final activity = snapshot.activity;
    _scheduleTransition(activity);
    final now = _now();
    final enrollment = snapshot.enrollment;
    final preliminary = _rankingService.evaluate(
      activity.copyWith(canEnroll: enrollment.isEnroll),
      now,
      enrollment: enrollment,
      allowLiveEnrollmentEntry: true,
    );
    final cancellation =
        preliminary.cancelEnrollmentState == CancelEnrollmentState.checking
        ? ref.watch(cancellationCheckProvider(widget.id)).asData?.value
        : null;
    final state = _rankingService.evaluate(
      activity.copyWith(canEnroll: enrollment.isEnroll),
      now,
      enrollment: enrollment,
      cancellation: cancellation,
      allowLiveEnrollmentEntry: true,
    );
    final desktop = AppBreakpoints.isDesktop(context);
    final accountId = _currentAccountId();
    final submission = ref.read(
      activityRegistrationSubmissionProvider,
    )[(accountId, activity.id)];
    final automaticTask = ref
        .read(activityRegistrationQueueProvider.notifier)
        .taskFor(widget.id);
    final automaticAttempted =
        automaticTask != null &&
        automaticTask.status != RegistrationTaskStatus.waiting &&
        automaticTask.status != RegistrationTaskStatus.canceled;
    final availability =
        _isRegistrationWindowOpen(activity, state, enrollment) &&
            !automaticAttempted
        ? ref.watch(activityEnrollmentAvailabilityProvider(widget.id))
        : null;
    final awaitingResult =
        submission != null &&
        submission.phase != RegistrationSubmissionPhase.validating;
    final draft = accountId == null
        ? null
        : ref.read(
            activityRegistrationDraftStoreProvider,
          )['$accountId::${activity.id}'];
    final validDraft =
        draft != null &&
        !draft.isExpired(_now()) &&
        draft.ruleFingerprint == registrationRuleFingerprint(activity) &&
        !state.isRegistered &&
        activity.enrollEndAt?.isBefore(_now()) != true;
    final onSignupPressed = awaitingResult
        ? () => _queryRegistrationResult()
        : switch (state.action) {
            ActivityAction.enroll ||
            ActivityAction.configureEnrollment when accountId != null =>
              _enroll,
            ActivityAction.cancelEnrollment => () => _cancel(
              activity,
              enrollment,
              cancellation?.messageList ?? const [],
            ),
            _ => null,
          };
    final signup = SignupButton(
      key: _signupKey,
      state: state,
      loading:
          _submitting ||
          submission?.phase == RegistrationSubmissionPhase.validating ||
          submission?.phase == RegistrationSubmissionPhase.submitting,
      onPressed: onSignupPressed,
      registrationOpensAt: activity.enrollBeginAt,
      retainConfiguration: _enteredBeforeRegistration ?? false,
      now: _now,
      onCancelAutomatic:
          ref
                  .read(activityRegistrationQueueProvider.notifier)
                  .taskFor(widget.id)
                  ?.cancellable ==
              true
          ? () => _stopAutomaticRegistration('自动报名已取消，已保存配置仍可用于手动报名。')
          : null,
      onConfigure:
          !awaitingResult &&
              state.action == ActivityAction.configureEnrollment &&
              accountId != null
          ? () => _configureEnrollment(activity)
          : null,
      isQueued: automaticTask?.cancellable == true,
      resultPending: awaitingResult,
    );
    // #25（用户 2026-11-21 定）：脚上方两行文字收进浮动提示组件
    // [ProtoFloatingNotice]，不再由 SignupButton 在脚栏里画 plain
    // text。优先级：提交进度/结果 > 已配置草稿 > 预报名提示——
    // 同一时刻只出一张卡，取最相关的一条。summary 与 progressLabel
    // 是持久状态/实时进度，不是「看一次就够的说明」，故不设关闭
    // 按钮（onClose 为空）；progressLabel 保留 liveRegion，读屏
    // 实时播报提交进度。
    final String? progressLabel =
        _progressLabel ??
        (awaitingResult
            ? submission.phase == RegistrationSubmissionPhase.succeeded
                  ? '报名成功，请刷新同步状态。'
                  : submission.phase == RegistrationSubmissionPhase.processing
                  ? '报名请求已受理，仍在处理中，请查询结果。'
                  : '报名结果待确认，请先查询状态；持续未明请联系活动负责人，勿重复提交。'
            : null);
    final queued = automaticTask?.cancellable == true;
    final String? summary = queued
        ? '已参与预报名：${_registrationRoleAndWay(automaticTask!.draft.role, automaticTask.draft.enrollWay)}'
        : validDraft
        ? '已配置：${draft.enrollWay == 1 ? '个人报名' : '团队报名'} · ${draft.teamName ?? _roleLabel(draft.role)}'
        : null;
    // 08 `_buildStickyFooter` 的脚注：只在已报名且活动待开始时出现。
    final String? footerNote =
        state.isRegistered &&
            state.activityTimeState == ActivityTimeState.upcoming
        ? state.action == ActivityAction.cancelPending
              ? '取消申请已提交 · 等待审核'
              : null
        : null;
    // 08 预报名提示：未报名分支（已预报名 / 未加入预报名）且报名未开始时出现。
    final showNotice =
        !_preNoticeDismissed &&
        (state.registrationTimeState == RegistrationTimeState.upcoming ||
            state.registrationTimeState ==
                RegistrationTimeState.upcomingSoon) &&
        (queued || !state.isRegistered);
    if (showNotice && !_preNoticeVisible && !_preNoticeFadeInArmed) {
      _preNoticeFadeInArmed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_preNoticeDismissed) {
          setState(() => _preNoticeVisible = true);
        }
      });
    }
    // 状态类提示不可关闭，提交进度保留 liveRegion。
    final Widget? floatingNotice = switch ((progressLabel, footerNote, summary)) {
      (final progress?, final note, _) => Semantics(
        liveRegion: true,
        child: ProtoFloatingNotice(
          text: [progress, ?note].join('\n'),
          visible: true,
        ),
      ),
      (_, final note?, _) => ProtoFloatingNotice(text: note, visible: true),
      (_, _, final summaryText?) => ProtoFloatingNotice(
        text: summaryText,
        visible: true,
      ),
      _ => showNotice ? _buildPreNotice() : null,
    };
    final scaffold = Scaffold(
      backgroundColor: context.protoTokens.detailView,
      body: SafeArea(
        top: true,
        child: EscapePop(
          child: Container(
            color: context.protoTokens.detailView,
            child: Column(
              children: [
                _buildDetailHeader(context),
                Expanded(
                  child: _buildContent(
                    activity,
                    enrollment,
                    state,
                    availability,
                    onRefresh: () async {
                      ref.invalidate(activitySignButtonProvider(widget.id));
                      ref.invalidate(activitySignRecordsProvider(widget.id));
                      await _refreshDetail();
                    },
                    showSignStatus:
                        signStatusCurrent &&
                        (enrollment.status == 2 || enrollment.status == '2'),
                    desktopAction: desktop
                        ? SignupActionPanel(
                            state: state,
                            loading: _submitting,
                            onPressed: onSignupPressed,
                            action: signup,
                          )
                        : null,
                    floatingNotice: floatingNotice,
                  ),
                ),
                if (!desktop)
                  SignupActionBar(
                    state: state,
                    loading: _submitting,
                    onPressed: onSignupPressed,
                    action: signup,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final opensNext =
        state.registrationTimeState == RegistrationTimeState.upcoming ||
        state.registrationTimeState == RegistrationTimeState.upcomingSoon;
    return RegistrationCountdownClock(
      target: opensNext
          ? activity.enrollBeginAt
          : state.registrationTimeState == RegistrationTimeState.open &&
                state.action == ActivityAction.enroll
          ? activity.enrollEndAt
          : null,
      now: _now,
      onElapsed: opensNext
          ? () {
              // Update the action in the frame that removes the opening label.
              if (_foreground && _routeActive) setState(() {});
            }
          : null,
      child: scaffold,
    );
  }

  Widget _buildContent(
    Activity activity,
    EnrollmentInfo enrollment,
    ActivityBusinessState state,
    AsyncValue<EnrollmentTypeInfo>? availability, {
    required RefreshCallback onRefresh,
    required bool showSignStatus,
    Widget? desktopAction,
    // 用户 2026-11-20 22:49：预报名提示改为真正悬浮——叠在内容区底部、
    // 栏上方 8px，卡片之外透明、露出其下的滚动内容（不再占一整条
    // 不透明带）。提示在 Stack 边界内，手势可达（关闭按钮可点）。
    Widget? floatingNotice,
  }) {
    final scope = _scopeText(activity);
    final participation = _participationText(activity.participationType);
    final siteRegistration = _yesNo(activity.siteRegistrationEnabled);
    final habitEducation = _yesNo(activity.habitEducation);
    final signInMethod = _signInText(activity.signInHidden);
    final checkOutMethod = _checkOutText(activity.checkOutType);
    final siteCheckOut = _yesNo(activity.signOuted);
    final cancelEnabled = _yesNo(activity.cancellationEnabled);
    final cancelReview = _cancelReviewText(activity.cancellationReviewRequired);
    final description = activity.description?.trim();
    final descriptionCollapsible = (description?.length ?? 0) > 280;
    final coOrganizers = (activity.coOrganizer ?? '')
        .split(RegExp(r'[,，]'))
        .map((name) => name.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((name) => name.isNotEmpty)
        .join('、');
    final organizationItems = <(String, String)>[
      if (activity.mainOrganizers.isNotEmpty)
        ('主办单位', activity.mainOrganizers.join('、')),
      if (_present(activity.underOrganizer)) ('承办单位', activity.underOrganizer!),
      if (coOrganizers.isNotEmpty) ('协办单位', coOrganizers),
      if (activity.teachers.isNotEmpty) ('指导教师', activity.teachers.join('、')),
    ];
    final capacity =
        enrollment.isEnrollNotes?.trim() != '活动人数已满' &&
            activity.applicantsNumber != null &&
            activity.totalNumber != null
        ? CapacityIndicator(
            current: activity.applicantsNumber!,
            total: activity.totalNumber!,
            remaining: state.remainingSlots,
            warningLevel: state.slotWarningLevel,
          )
        : null;

    final overview = _buildOverview(activity, state, capacity);
    final signBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PendingSignInSection(activityId: widget.id),
        if (showSignStatus) ActivitySignStatusSection(activityId: widget.id),
      ],
    );
    final quickInfo = _buildQuickInfo(activity);
    final heading = _buildDetailHeading();

    final enrollmentRows = <Widget>[
      if (scope != null) _detailReadRow(context, '报名范围', scope),
      if (participation != null) _detailReadRow(context, '参加方式', participation),
      if (siteRegistration != null)
        _detailReadRow(context, '是否现场报名', siteRegistration),
      if (_present(enrollment.statusName))
        _detailReadRow(context, '我的状态', enrollment.statusName!),
      if (_present(enrollment.isEnrollNotes))
        _detailReadRow(context, '报名提示', enrollment.isEnrollNotes!),
      if (_teamScopeErrors.isNotEmpty)
        _detailReadRow(context, '上次团队检查', _teamScopeErrors.join('\n')),
      ..._remainingCapacitySection(availability),
      if (activity.enrollmentRules.isNotEmpty) ...[
        const _DetailMiniHeading('活动名额'),
        _RoleRules(rules: activity.enrollmentRules, showScore: false),
        const SizedBox(height: 3),
      ],
    ];
    final enrollGroup = enrollmentRows.isEmpty
        ? null
        : _DetailReadGroup(
            key: _enrollKey,
            title: '报名与名额',
            first: true,
            body: _DetailSection(
              first: true,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: enrollmentRows,
              ),
            ),
          );

    final contentSpecs = <({String? title, String? note, Widget body})>[
      if (activity.courses.isNotEmpty)
        (
          title: '课程列表',
          note: null,
          body: Column(
            children: [
              for (final course in activity.courses) _buildCourseCard(course),
            ],
          ),
        ),
      if (_present(activity.activityCode) ||
          _present(activity.levelName) ||
          activity.category.trim().isNotEmpty)
        (
          title: '活动信息',
          note: null,
          body: Column(
            children: [
              if (_present(activity.activityCode))
                _detailReadRow(context, '活动编号', activity.activityCode!),
              if (_present(activity.levelName))
                _detailReadRow(context, '活动级别', activity.levelName!),
              if (activity.category.trim().isNotEmpty)
                _detailReadRow(context, '活动类别', activity.category.trim()),
            ],
          ),
        ),
      if (_present(description))
        (
          title: '活动简介',
          note: null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AutoLinkText(
                text: description!,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 12,
                  height: 1.75,
                  color: context.protoTokens.detailParagraph,
                ),
                maxLines: descriptionCollapsible && !_descriptionExpanded
                    ? 8
                    : null,
                overflow: descriptionCollapsible && !_descriptionExpanded
                    ? TextOverflow.ellipsis
                    : null,
                onOpenFailed: _showLinkFailure,
              ),
              if (descriptionCollapsible)
                TextButton.icon(
                  onPressed: () => setState(
                    () => _descriptionExpanded = !_descriptionExpanded,
                  ),
                  icon: Icon(
                    _descriptionExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                  ),
                  label: Text(_descriptionExpanded ? '收起' : '展开'),
                ),
            ],
          ),
        ),
    ];
    final contentGroup = _DetailReadGroup(
      key: _contentKey,
      title: '活动内容',
      first: enrollGroup == null,
      body: Column(children: _detailSections(contentSpecs)),
    );

    final ruleSpecs = <({String? title, String? note, Widget body})>[
      if (habitEducation != null)
        (
          title: '活动规则',
          note: null,
          body: Column(
            children: [_detailReadRow(context, '是否养成教育', habitEducation)],
          ),
        ),
      if (activity.scoreRules.any((rule) => rule.score != null))
        (
          title: '获分规则',
          note: null,
          body: _RoleRules(rules: activity.scoreRules, showScore: true),
        ),
      if (signInMethod != null ||
          checkOutMethod != null ||
          siteCheckOut != null ||
          activity.signInCount != null)
        (
          title: '签到与签退',
          note: null,
          body: Column(
            children: [
              if (signInMethod != null)
                _detailReadRow(context, '签到方式', signInMethod),
              if (activity.signInCount != null)
                _detailReadRow(context, '签到次数', '${activity.signInCount} 次'),
              if (checkOutMethod != null)
                _detailReadRow(context, '签退方式', checkOutMethod),
              if (siteCheckOut != null)
                _detailReadRow(context, '是否现场签退', siteCheckOut),
            ],
          ),
        ),
      if (cancelEnabled != null ||
          activity.cancellationTimeLimitHours != null ||
          cancelReview != null)
        (
          title: '取消报名规则',
          note: null,
          body: Column(
            children: [
              if (cancelEnabled != null)
                _detailReadRow(context, '能否取消报名', cancelEnabled),
              if (activity.cancellationTimeLimitHours != null)
                _detailReadRow(
                  context,
                  '取消报名时限',
                  '活动开始前${activity.cancellationTimeLimitHours}小时',
                ),
              if (cancelReview != null)
                _detailReadRow(context, '取消报名审核', cancelReview),
            ],
          ),
        ),
    ];
    final rulesGroup = ruleSpecs.isEmpty
        ? null
        : _DetailReadGroup(
            key: _rulesKey,
            title: '规则与说明',
            body: Column(children: _detailSections(ruleSpecs)),
          );

    final organizerSpecs = <({String? title, String? note, Widget body})>[
      if (organizationItems.isNotEmpty || activity.organizers.isNotEmpty)
        (
          title: '组织信息',
          note: null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in organizationItems)
                _detailReadRow(context, item.$1, item.$2),
              if (activity.organizers.isNotEmpty)
                _OrganizerList(
                  contacts: activity.organizers,
                  onOpenFailed: _showLinkFailure,
                ),
            ],
          ),
        ),
      if (_present(activity.channel))
        (
          title: '反馈渠道',
          note: null,
          body: AutoLinkText(
            text: activity.channel!,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 12,
              height: 1.75,
              color: context.protoTokens.detailParagraph,
            ),
            onOpenFailed: _showLinkFailure,
          ),
        ),
    ];
    final organizersGroup = organizerSpecs.isEmpty
        ? null
        : _DetailReadGroup(
            key: _organizersKey,
            title: '组织与反馈',
            body: Column(children: _detailSections(organizerSpecs)),
          );

    final mobileSections = <Widget>[
      _buildBanner(activity),
      overview,
      signBlock,
      quickInfo,
      _buildWayfinder(
        hasEnrollment: enrollGroup != null,
        hasRules: rulesGroup != null,
        hasOrganizers: organizersGroup != null,
      ),
      heading,
      ?enrollGroup,
      contentGroup,
      ?rulesGroup,
      ?organizersGroup,
    ];
    final leftSections = <Widget>[
      _buildBanner(activity),
      contentGroup,
      ?rulesGroup,
      ?organizersGroup,
      signBlock,
    ];
    final rightSections = <Widget>[
      overview,
      quickInfo,
      ?enrollGroup,
      ?desktopAction,
    ];

    return ContentWidth(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= AppBreakpoints.medium;
          final horizontalPadding = desktop ? AppSpacing.pageDesktop : 20.0;
          final list = AppPullRefresh(
            onRefresh: onRefresh,
            // 页内定位的锚点在首次布局时就需要可测量。
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                12,
                horizontalPadding,
                // 浮动提示出现时，底部多留提示高度（卡片约 44~47 + 上方 8
                // 间距），让末尾内容能滚到提示上方、不被卡片盖住。
                25 + (floatingNotice != null ? 60 : 0),
              ),
              child: desktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(children: leftSections),
                        ),
                        const SizedBox(width: AppSpacing.space8),
                        Expanded(
                          flex: 2,
                          child: Column(children: rightSections),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: mobileSections,
                    ),
            ),
          );
          if (floatingNotice == null) return list;
          return Stack(
            fit: StackFit.expand,
            children: [
              list,
              Positioned(
                left: constraints.maxWidth <= 360 ? 16 : horizontalPadding,
                right: constraints.maxWidth <= 360 ? 16 : horizontalPadding,
                bottom: 8,
                child: floatingNotice,
              ),
            ],
          );
        },
      ),
    );
  }

  /// 按顺序构建组内小节，首个小节无顶距。
  List<Widget> _detailSections(
    List<({String? title, String? note, Widget body})> specs,
  ) => [
    for (var i = 0; i < specs.length; i++)
      _DetailSection(
        title: specs[i].title,
        note: specs[i].note,
        first: i == 0,
        body: specs[i].body,
      ),
  ];

  /// 08 阅读行（`.dt-row`；行内图标被 CSS 隐藏，故不渲染）。
  Widget _detailReadRow(BuildContext context, String key, String value) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              key,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                height: 1.55,
                color: tokens.detailRowKey,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                height: 1.55,
                fontWeight: FontWeight.w500,
                color: tokens.detailRowVal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _remainingRow(String key, String value) {
    final tokens = context.protoTokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            key,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 11,
              color: tokens.detailRowKey,
            ),
          ),
          const SizedBox(width: 7),
          // 320px 下「参加者（个人）」+ 两位数名额会超列宽 0.75px：
          // 值只在不够宽时等比缩小（正常宽度无变化），不截断、不换行。
          Flexible(
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 12,
                  color: tokens.detailRemainingVal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 剩余名额明细（仅报名进行中时才有数据；08 的演示拆分算法不用，
  /// 直接用 `_remainingCapacityValues` 的真实数据）。
  List<Widget> _remainingCapacitySection(
    AsyncValue<EnrollmentTypeInfo>? availability,
  ) {
    final values = _remainingCapacityValues(availability);
    if (values == null || values.isEmpty) return const [];
    String? byLabel(String label) =>
        values.where((value) => value.label == label).firstOrNull?.value;
    final total = byLabel('剩余总名额');
    final personal = byLabel('参加者（个人）') ?? byLabel('参加者');
    final team = byLabel('参加者（团队）');
    final observer = byLabel('观摩者');
    return [
      const _DetailMiniHeading('剩余名额'),
      if (total != null || personal != null)
        Row(
          children: [
            if (total != null) Expanded(child: _remainingRow('总名额', total)),
            if (total != null && personal != null) const SizedBox(width: 12),
            if (personal != null)
              Expanded(child: _remainingRow('参加者（个人）', personal)),
          ],
        ),
      if (team != null) _remainingRow('参加者（团队）', team),
      if (observer != null)
        Row(
          children: [
            Expanded(child: _remainingRow('观摩者', observer)),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      const SizedBox(height: 4),
    ];
  }

  Widget _buildCourseCard(ActivityCourse course) {
    final tokens = context.protoTokens;
    final timeText = course.startsAt != null && course.endsAt != null
        ? _detailRange(course.startsAt, course.endsAt)
        : '时间待定';
    return Container(
      margin: const EdgeInsets.only(top: 5),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.detailCourseFill,
        border: Border.all(color: tokens.detailCourseBorder),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              color: tokens.detailCourseIconFill,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: ProtoIcon(
              'calendar',
              size: 16,
              color: tokens.detailCourseIcon,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.name.isEmpty ? '未命名课程' : course.name,
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.detailTitle,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$timeText\n${course.location.isEmpty ? '地点待定' : course.location}',
                  style: TextStyle(
                    fontFamily: ProtoTokens.fontFamily,
                    fontSize: 11,
                    height: 1.5,
                    color: tokens.detailCourseSmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -- 快捷信息行 -------------------------------------------------------------
  // 活动时间、活动地点下方的分割线去掉（08 验收要求；原型
  // `.dt-quick-row` 是每行都有底边、仅最后一行无边，本次是有意偏离）。
  Widget _buildQuickInfo(Activity activity) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          _quickRow(
            'calendar',
            '活动时间',
            _detailRange(activity.startsAt, activity.endsAt),
          ),
          _quickRow(
            'pin',
            '活动地点',
            activity.location.trim().isEmpty ? '待完善' : activity.location.trim(),
          ),
          _quickRow(
            'clock',
            '报名时间',
            _detailRange(activity.enrollBeginAt, activity.enrollEndAt),
          ),
        ],
      ),
    );
  }

  Widget _quickRow(String icon, String label, String value) {
    final tokens = context.protoTokens;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: Center(
              child: ProtoIcon(icon, size: 16, color: tokens.detailQuickIcon),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                color: tokens.detailQuickLabel,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: tokens.detailQuickStrong,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -- 快速定位 ---------------------------------------------------------------
  Widget _buildWayfinder({
    required bool hasEnrollment,
    required bool hasRules,
    required bool hasOrganizers,
  }) {
    final tokens = context.protoTokens;
    return Container(
      margin: const EdgeInsets.only(top: 22),
      padding: const EdgeInsets.fromLTRB(6, 9, 6, 3),
      decoration: BoxDecoration(
        color: tokens.detailWayfinderFill,
        border: Border.all(color: tokens.detailWayfinderBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            spacing: 2,
            children: [
              if (hasEnrollment) _jumpButton('people', '报名', _enrollKey),
              _jumpButton('file', '内容', _contentKey),
              if (hasRules) _jumpButton('check', '规则', _rulesKey),
              if (hasOrganizers) _jumpButton('layers', '组织', _organizersKey),
            ],
          ),
          Positioned(
            top: -16,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              color: tokens.detailWayfinderLabelFill,
              child: Text(
                '快速定位',
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 10,
                  height: 14 / 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.04 * 10,
                  color: tokens.detailWayfinderLabel,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _jumpButton(String icon, String label, GlobalKey key) {
    final tokens = context.protoTokens;
    return Expanded(
      child: InkWell(
        onTap: () => _jumpTo(key),
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: tokens.detailJumpIconFill,
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: ProtoIcon(icon, size: 14, color: tokens.detailJumpIcon),
              ),
              const SizedBox(width: 4),
              // At 320px + text scale 2.0 the 2-char label needs 44px but
              // the button is only ~65px wide (22 icon + 4 gap + label);
              // scale the label down instead of overflowing, same pattern
              // as the capacity bar. At normal widths nothing scales.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: tokens.detailJumpBtn,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailHeading() {
    return Padding(
      padding: const EdgeInsets.only(top: 21),
      child: Text(
        '活动详情',
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: context.protoTokens.detailReadTitle,
        ),
      ),
    );
  }

  /// 08 日期格式（`M月d日 HH:mm`，如「11月20日 16:56」）。
  static String _detailDate(DateTime value) {
    final local = value.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${local.month}月${local.day}日 ${two(local.hour)}:${two(local.minute)}';
  }

  static String _detailRange(DateTime? start, DateTime? end) {
    if (start == null && end == null) return '时间待完善';
    if (start == null) return '截至 ${_detailDate(end!)}';
    return _detailDate(start) + (end == null ? '' : ' — ${_detailDate(end)}');
  }

  Widget _buildBanner(Activity activity) {
    if (!_present(activity.coverUrl)) return const SizedBox.shrink();
    // 08 `_buildPhoto`：高 clamp(118, 18dvh, 158)，圆角 11，左上板块 chip。
    // 封面用真实 coverUrl（08 的 sprite 图是演示占位，不用）。
    final height = (MediaQuery.sizeOf(context).height * 0.18).clamp(
      118.0,
      158.0,
    );
    final plate = activity.plate;
    final tokens = context.protoTokens;
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final pixelRatio = MediaQuery.devicePixelRatioOf(context);
                  final cacheWidth = (constraints.maxWidth * pixelRatio)
                      .round();
                  final cacheHeight = (constraints.maxHeight * pixelRatio)
                      .round();
                  return AppNetworkImage(
                    imageUrl: activity.coverUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: cacheWidth,
                    memCacheHeight: cacheHeight,
                    maxWidthDiskCache: cacheWidth,
                    maxHeightDiskCache: cacheHeight,
                    fallbackIcon: Icons.local_activity_outlined,
                  );
                },
              ),
            ),
            if (plate != null && plate >= 1 && plate <= sidePlateNames.length)
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.detailPlateFill,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    sidePlateNames[plate - 1],
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: tokens.detailPlateText,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverview(
    Activity activity,
    ActivityBusinessState state,
    Widget? capacity,
  ) {
    final countdown = _buildCountdown(activity, state);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            activity.title,
            style: TextStyle(
              fontFamily: ProtoTokens.fontFamily,
              fontSize: 15.2,
              fontWeight: FontWeight.w600,
              height: 1.35,
              letterSpacing: 0.01 * 15.2,
              color: context.protoTokens.detailTitle,
            ),
          ),
          const SizedBox(height: 8),
          _buildDetailChips(activity, state),
          ?countdown,
          ?capacity,
        ],
      ),
    );
  }

  /// 08 三枚状态 chip（10px，minHeight 21，圆角 6，无图标）。
  Widget _buildDetailChips(Activity activity, ActivityBusinessState state) {
    final (phase, tone, showPersonal) = switch ((
      state.activityTimeState,
      state.registrationTimeState,
    )) {
      (ActivityTimeState.ended, _) => ('活动已结束', null, true),
      (ActivityTimeState.inProgress, _) => ('活动进行中', null, true),
      (
        _,
        RegistrationTimeState.upcoming || RegistrationTimeState.upcomingSoon,
      ) =>
        ('报名未开启', ProtoDetailChipTone.gold, false),
      (_, RegistrationTimeState.open) => (
        '报名进行中',
        ProtoDetailChipTone.blue,
        true,
      ),
      (ActivityTimeState.upcoming, RegistrationTimeState.ended) => (
        '活动待开始',
        null,
        true,
      ),
      _ => ('活动状态待确认', null, true),
    };
    final personal = switch (state.enrollmentStatus) {
      EnrollmentStatus.registered => '已报名',
      EnrollmentStatus.notRegistered => '未报名',
      EnrollmentStatus.unknown => '报名状态待确认',
    };
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ProtoDetailChip(
          label: activity.category.trim().isEmpty
              ? '类别待确认'
              : activity.category.trim(),
          tone: ProtoDetailChipTone.primary,
        ),
        if (showPersonal)
          ProtoDetailChip(
            label: personal,
            tone: state.isRegistered ? ProtoDetailChipTone.green : null,
          ),
        ProtoDetailChip(label: phase, tone: tone),
      ],
    );
  }

  Widget? _buildCountdown(Activity activity, ActivityBusinessState state) {
    if ((state.registrationTimeState == RegistrationTimeState.upcoming ||
            state.registrationTimeState ==
                RegistrationTimeState.upcomingSoon) &&
        activity.enrollBeginAt != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: RegistrationCountdown(
          now: _now,
          target: activity.enrollBeginAt!.toLocal(),
          phase: RegistrationCountdownPhase.beforeRegistration,
          foregroundColor: context.protoTokens.detailOpenNote,
          plain: true,
        ),
      );
    }
    if (state.registrationTimeState == RegistrationTimeState.open &&
        state.action == ActivityAction.enroll &&
        activity.enrollEndAt != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: RegistrationCountdown(
          now: _now,
          target: activity.enrollEndAt!.toLocal(),
          phase:
              activity.enrollEndAt!.difference(_now()) <=
                  ActivityRankingService.countdownWindow
              ? RegistrationCountdownPhase.endingSoon
              : RegistrationCountdownPhase.registering,
          foregroundColor: context.protoTokens.detailOpenNote,
          plain: true,
        ),
      );
    }
    return null;
  }

  static List<_InfoValue>? _remainingCapacityValues(
    AsyncValue<EnrollmentTypeInfo>? availability,
  ) => availability?.when(
    loading: () => const [_InfoValue('剩余名额', '加载中…')],
    error: (_, _) => const [_InfoValue('剩余名额', '暂时无法加载')],
    data: (info) {
      final values = <_InfoValue>[
        if (info.countNumber case final value? when value >= 0)
          _InfoValue('剩余总名额', '$value 人'),
      ];
      final participant = info.ruleVoList
          .where((rule) => rule.role == 2)
          .firstOrNull;
      if (participant?.type == 1 || participant?.type == 3) {
        if (info.attendNumber case final value? when value >= 0) {
          values.add(
            _InfoValue(participant!.type == 3 ? '参加者（个人）' : '参加者', '$value 人'),
          );
        }
      }
      if (participant?.type == 2 || participant?.type == 3) {
        final teams = info.teamNumber;
        final people = info.teamTotalNumber;
        if ((teams != null && teams >= 0) || (people != null && people >= 0)) {
          values.add(
            _InfoValue(
              '参加者（团队）',
              [
                if (people != null && people >= 0) '$people 人',
                if (teams != null && teams >= 0) '$teams 队',
              ].join(' / '),
            ),
          );
        }
      }
      final observer = info.ruleVoList
          .where((rule) => rule.role == 3)
          .firstOrNull;
      if (observer != null) {
        if (info.viewNumber case final value? when value >= 0) {
          values.add(_InfoValue('观摩者', '$value 人'));
        }
      }
      return values;
    },
  );

  bool _isRegistrationWindowOpen(
    Activity activity,
    ActivityBusinessState state,
    EnrollmentInfo enrollment,
  ) {
    final begin = activity.enrollBeginAt?.toLocal();
    final end = activity.enrollEndAt?.toLocal();
    // U7：报名窗口开着的进行中活动（status==5/active）也能报名——
    // 与 ranking service 的 open 准入一致（pending/active + 窗口内）。
    final statusOpen =
        state.activityStatus == ActivityStatus.pending ||
        state.activityStatus == ActivityStatus.active;
    final timeOpen =
        state.activityTimeState == ActivityTimeState.upcoming ||
        state.activityTimeState == ActivityTimeState.inProgress;
    if (!statusOpen ||
        !timeOpen ||
        enrollment.isEnrollNotes?.trim() == '活动人数已满' ||
        begin == null ||
        end == null) {
      return false;
    }
    final now = _now();
    return !now.isBefore(begin) && !now.isAfter(end);
  }

  void _forgetRecentDetail() {
    _detailReuseTimer?.cancel();
    _canReuseDetail = false;
  }

  void _rememberSnapshot(ActivityDetailSnapshot snapshot) {
    // 首屏加载跨过开启时间时，仍按进入本页的时间决定是否保留预报名。
    _enteredBeforeRegistration ??=
        _rankingService
            .evaluate(
              snapshot.activity.copyWith(
                canEnroll: snapshot.enrollment.isEnroll,
              ),
              _enteredAt,
              enrollment: snapshot.enrollment,
              allowLiveEnrollmentEntry: true,
            )
            .action ==
        ActivityAction.configureEnrollment;
    _latestSnapshot = snapshot;
    _detailReuseTimer?.cancel();
    _canReuseDetail = true;
    _detailReuseTimer = Timer(const Duration(seconds: 5), () {
      _canReuseDetail = false;
    });
  }

  Future<bool> _refreshDetail({
    bool showFailure = true,
    bool afterMutation = false,
  }) async {
    if (!afterMutation) {
      _stopAutomaticRegistration('活动信息已刷新，自动报名已取消，请重新配置后开启。');
    }
    final activityId = widget.id;
    final accountId = _currentAccountId();
    final sessionGeneration = _sessionGeneration;
    if (afterMutation || _detailReloadInFlight == null) {
      _detailVersion++;
      _invalidateEnrollmentType();
    }
    final snapshot = await _reloadDetailSnapshot(
      showFailure: showFailure,
      afterMutation: afterMutation,
    );
    if (snapshot == null ||
        !mounted ||
        widget.id != activityId ||
        sessionGeneration != _sessionGeneration ||
        _currentAccountId() != accountId) {
      return false;
    }
    ref.invalidate(cancellationCheckProvider(widget.id));
    final activity = snapshot.activity;
    final state = _rankingService.evaluate(
      activity.copyWith(canEnroll: snapshot.enrollment.isEnroll),
      _now(),
      enrollment: snapshot.enrollment,
      allowLiveEnrollmentEntry: true,
    );
    if (accountId != null &&
        _isRegistrationWindowOpen(activity, state, snapshot.enrollment)) {
      try {
        await ref
            .read(activityEnrollmentAvailabilityProvider(activityId).notifier)
            .ensureForEnrollment();
      } on ApiException catch (error) {
        if (mounted &&
            widget.id == activityId &&
            _currentAccountId() == accountId &&
            showFailure) {
          _showFailure(error);
        }
        return false;
      } catch (_) {
        if (mounted &&
            widget.id == activityId &&
            _currentAccountId() == accountId &&
            showFailure) {
          _showMessage('报名类型加载失败，请稍后重试。');
        }
        return false;
      }
    }
    return mounted &&
        widget.id == activityId &&
        _currentAccountId() == accountId;
  }

  void _invalidateEnrollmentType() {
    final provider = activityEnrollmentAvailabilityProvider(widget.id);
    if (ref.read(provider.exists)) {
      ref.read(provider.notifier).invalidateData();
    }
  }

  Future<ActivityDetailSnapshot?> _reloadDetailSnapshot({
    bool showFailure = true,
    bool reuseRecent = false,
    bool afterMutation = false,
  }) {
    final inFlight = _detailReloadInFlight;
    if (!afterMutation && inFlight != null) return inFlight;
    if (reuseRecent && _canReuseDetail && _latestSnapshot != null) {
      return Future.value(_latestSnapshot);
    }
    _forgetRecentDetail();
    late final Future<ActivityDetailSnapshot?> request;
    request =
        _performDetailReload(
          showFailure: showFailure,
          afterMutation: afterMutation,
          previous: inFlight,
        ).whenComplete(() {
          if (identical(_detailReloadInFlight, request)) {
            _detailReloadInFlight = null;
          }
        });
    _detailReloadInFlight = request;
    return request;
  }

  Future<ActivityDetailSnapshot?> _performDetailReload({
    required bool showFailure,
    required bool afterMutation,
    Future<ActivityDetailSnapshot?>? previous,
  }) async {
    final activityId = widget.id;
    final accountId = _currentAccountId();
    final sessionGeneration = _sessionGeneration;
    bool isCurrent() =>
        mounted &&
        widget.id == activityId &&
        _currentAccountId() == accountId &&
        sessionGeneration == _sessionGeneration;
    try {
      final provider = activityDetailSnapshotProvider(activityId);
      // A read begun before the write cannot confirm its result.
      if (afterMutation) {
        if (previous != null) await previous;
        if (!isCurrent()) return null;
        if (ref.read(provider).isLoading) {
          try {
            await ref.read(provider.future);
          } catch (_) {
            /* Read again below. */
          }
        }
        if (!isCurrent()) return null;
      }
      final snapshot = await (!afterMutation && ref.read(provider).isLoading
          ? ref.read(provider.future)
          : ref.refresh(provider.future));
      if (!isCurrent()) return null;
      setState(() => _rememberSnapshot(snapshot));
      _expireDraftIfNoLongerUsable(snapshot);
      return snapshot;
    } on ApiException catch (exception) {
      if (showFailure && isCurrent()) _showFailure(exception);
    } catch (_) {
      if (showFailure && isCurrent()) _showMessage('活动详情加载失败。');
    }
    return null;
  }

  String? _currentAccountId() {
    final openId = ref.read(authProvider).asData?.value?.openId.trim();
    return openId?.isNotEmpty == true ? openId : null;
  }

  bool _ensureCurrentAccount(String accountId, String activityId) {
    if (widget.id != activityId) return false;
    if (_currentAccountId() == accountId) return true;
    _showMessage('登录账号已变化，请重新发起报名。');
    if (mounted) setState(() => _submitting = false);
    return false;
  }

  ActivityRegistrationDraftStore _draftStore(String accountId) {
    final store = ref.read(activityRegistrationDraftStoreProvider.notifier);
    store.synchronizeAccount(accountId);
    return store;
  }

  Future<void> _configureEnrollment(Activity activity) async {
    final opens = activity.enrollBeginAt;
    if (_submitting || opens == null || !_now().isBefore(opens)) return;
    if (_registrationUser() == null) return;
    _stopAutomaticRegistration('正在重新配置，原自动报名已取消。');
    final accountId = _currentAccountId();
    if (accountId == null) {
      _showMessage('登录状态暂不可用，无法保存报名配置。');
      return;
    }
    final session = _sessionGeneration;
    final version = _detailVersion;
    setState(() => _submitting = true);
    try {
      void check() =>
          _assertRegistrationFlow(accountId, activity.id, session, version);
      check();
      final choices = registrationChoices(registrationDetailOptions(activity));
      final settings = ref.read(settingsRepositoryProvider);
      final needsGuide =
          activity.enrollBeginAt!.difference(_now()) >
          const Duration(minutes: 3);
      if (needsGuide && !await settings.hasReadRegistrationGuide(accountId)) {
        check();
        // A slow preference read must not show a blocking guide near opening.
        if (activity.enrollBeginAt!.difference(_now()) >
            const Duration(minutes: 3)) {
          if (!mounted) return;
          final accepted = await showProtoDetailSheet<bool>(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                protoSheetHeading(context, '预报名说明'),
                protoSheetText(
                  context,
                  '开启预报名，系统会自动在报名开启的瞬间参与报名。但最终报名结果受网络等各种因素影响，并不保证报名成功性，预报名仅在应用运行期间生效。',
                ),
                protoSheetActions(
                  context: context,
                  secondaryLabel: '稍后配置',
                  onSecondary: () =>
                      Navigator.of(context, rootNavigator: true).pop(false),
                  primaryLabel: '开始配置',
                  onPrimary: () =>
                      Navigator.of(context, rootNavigator: true).pop(true),
                ),
              ],
            ),
          );
          check();
          if (accepted != true) return;
          unawaited(settings.markRegistrationGuideRead(accountId));
        }
      } else if (!needsGuide) {
        _showMessage(
          _now().isBefore(activity.enrollBeginAt!)
              ? '选好信息后，可保存并开启一次自动报名。'
              : '选好报名信息后，请点击立即报名。',
        );
      }
      check();
      final choice = await _selectEnrollmentOption(choices);
      check();
      if (choice == null) return;
      ActivityTeam? team;
      if (choice.enrollWay == 2) {
        final teamsResult = await ref
            .read(activityRepositoryProvider)
            .fetchCreatedTeams();
        check();
        switch (teamsResult) {
          case Success(:final data):
            if (data.isEmpty) throw const ApiException('请先创建团队~');
            team = await _selectTeam(
              data,
              choice.option,
              configurationOnly: true,
            );
          case Failure(:final exception):
            throw exception;
        }
        check();
        if (team == null) return;
      }
      if (_now().isBefore(activity.enrollBeginAt!)) {
        if (!mounted) return;
        final accepted = await showProtoDetailSheet<bool>(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              protoSheetHeading(context, '开启预报名'),
              protoSheetTitleLine(
                context,
                _registrationRoleAndWay(choice.option.role, choice.enrollWay),
                '确定要以上述角色参与预报名吗？参与预报名后也可重新修改。',
                titleColor: context.protoTokens.gold,
              ),
              if (team != null) protoSheetText(context, team.name),
              protoSheetActions(
                context: context,
                secondaryLabel: '取消',
                onSecondary: () =>
                    Navigator.of(context, rootNavigator: true).pop(false),
                primaryLabel: '确定',
                onPrimary: () =>
                    Navigator.of(context, rootNavigator: true).pop(true),
              ),
            ],
          ),
        );
        check();
        if (accepted != true) return;
      }
      final draft = ActivityRegistrationDraft(
        activityId: activity.id,
        currentUserId: accountId,
        role: choice.option.role,
        enrollWay: choice.enrollWay,
        teamId: team?.teamId,
        teamName: team?.name,
        updatedAt: _now(),
        ruleFingerprint: registrationRuleFingerprint(activity),
      );
      _draftStore(accountId).save(draft);
      final canArm = _now().isBefore(activity.enrollBeginAt!) && _foreground;
      if (canArm) {
        ref
            .read(activityRegistrationQueueProvider.notifier)
            .arm(draft, activity);
      }
      _showMessage(
        canArm
            ? '配置已保存，已加入自动报名队列，可离开此页面。'
            : _now().isBefore(activity.enrollBeginAt!)
            ? '配置已保存，自动报名未开启，请在前台重新配置。'
            : '配置已保存，报名已开启，请点击立即报名。',
      );
    } catch (error) {
      if (mounted &&
          session == _sessionGeneration &&
          widget.id == activity.id) {
        _showMessage(
          error is FormatException
              ? error.message
              : error is ApiException
              ? error.message
              : '预报名配置失败，请稍后重试。',
        );
      }
    } finally {
      if (mounted &&
          session == _sessionGeneration &&
          widget.id == activity.id) {
        setState(() => _submitting = false);
      }
    }
  }

  void _assertRegistrationFlow(
    String accountId,
    String activityId,
    int session,
    int version, {
    bool requireOpen = false,
  }) {
    if (!mounted ||
        widget.id != activityId ||
        session != _sessionGeneration ||
        _currentAccountId() != accountId) {
      throw const ApiException('登录或活动已变化，请重新发起操作。');
    }
    if (_detailVersion != version || _latestSnapshot == null) {
      throw const ApiException('活动信息已更新，请重新发起报名。');
    }
    final snapshot = _latestSnapshot!;
    final state = _rankingService.evaluate(
      snapshot.activity.copyWith(canEnroll: snapshot.enrollment.isEnroll),
      _now(),
      enrollment: snapshot.enrollment,
      allowLiveEnrollmentEntry: true,
    );
    if (requireOpen && state.remainingSlots == 0 && !state.isRegistered) {
      throw const ApiException('名额已满');
    }
    if (state.action != ActivityAction.enroll &&
        (requireOpen || state.action != ActivityAction.configureEnrollment)) {
      throw ApiException(
        state.action == ActivityAction.configureEnrollment
            ? '报名未开启'
            : state.actionLabel,
      );
    }
  }

  void _expireDraftIfNoLongerUsable(ActivityDetailSnapshot snapshot) {
    final accountId = _currentAccountId();
    if (accountId != null) {
      _draftStore(accountId).read(
        activityId: snapshot.activity.id,
        currentUserId: accountId,
        now: _now(),
      );
    }
    final cutoff = snapshot.activity.enrollEndAt?.toLocal();
    if (_hasConfirmedEnrollment(snapshot) ||
        (cutoff != null && _now().isAfter(cutoff))) {
      ref
          .read(activityRegistrationDraftStoreProvider.notifier)
          .clearActivity(snapshot.activity.id);
    }
    if (_hasConfirmedEnrollment(snapshot)) {
      if (accountId == null) return;
      final submissions = ref.read(
        activityRegistrationSubmissionProvider.notifier,
      );
      final pending = ref.read(
        activityRegistrationSubmissionProvider,
      )[(accountId, snapshot.activity.id)];
      if (pending != null) {
        submissions.update(accountId, snapshot.activity.id, pending, null);
      }
    }
  }

  Future<void> _cancel(
    Activity activity,
    EnrollmentInfo enrollment,
    List<dynamic> impacts,
  ) async {
    if (_submitting) return;
    final accountId = _currentAccountId();
    if (accountId == null) {
      _showMessage('登录状态暂不可用，请稍后重试。');
      return;
    }
    setState(() => _submitting = true);
    final reasonRequired = _rankingService.requiresCancellationReason(
      activity,
      enrollment,
    );
    final reason = await showProtoDetailSheet<String>(
      context,
      _CancelEnrollmentSheet(reasonRequired: reasonRequired, impacts: impacts),
    );
    if (!mounted) return;
    if (reason == null) {
      setState(() => _submitting = false);
      return;
    }
    final activityIdNumber = int.tryParse(activity.id);
    if (activityIdNumber == null) {
      _showMessage('活动编号格式异常，无法取消报名。');
      setState(() => _submitting = false);
      return;
    }
    if (!_ensureCurrentAccount(accountId, activity.id)) return;
    _invalidateEnrollmentType();
    final result = await ref
        .read(activityRepositoryProvider)
        .cancelEnroll(activityId: activityIdNumber, cancelReason: reason);
    if (!mounted) return;
    if (!_ensureCurrentAccount(accountId, activity.id)) return;
    switch (result) {
      case Success(:final data):
        final synchronized = await _synchronize();
        if (!mounted || !_ensureCurrentAccount(accountId, activity.id)) return;
        if (mounted) {
          _showMessage(synchronized ? data : '$data，但最新活动信息同步失败，请稍后刷新。');
        }
      case Failure(:final exception):
        _showFailure(exception);
    }
    if (mounted) setState(() => _submitting = false);
  }

  void _stopAutomaticRegistration(String? notice) {
    final queue = ref.read(activityRegistrationQueueProvider.notifier);
    final task = queue.taskFor(widget.id);
    if (task != null && task.cancellable) {
      if (queue.cancel([task], message: notice ?? '已转为手动报名。') > 0) {
        // 取消确实发生时才提示：提示信息走 Toast，不再用脚上方文案块
        // （用户 2026-11-20：脚上方文字加按钮全部去掉）。
        if (notice != null) _showMessage(notice);
      }
    }
  }

  void _scheduleTransition(Activity activity) {
    if (!_foreground || !_routeActive) {
      _transitionTimer?.cancel();
      _scheduledTransition = null;
      return;
    }
    final now = _now();
    final next = _rankingService.nextRefreshAt([activity], now);
    if (next == _scheduledTransition) return;
    _transitionTimer?.cancel();
    _scheduledTransition = next;
    if (next == null) return;
    final untilNext = next.difference(now);
    var interval = untilNext < const Duration(seconds: 1)
        ? untilNext
        : const Duration(seconds: 1);
    final untilOpening = activity.enrollBeginAt?.difference(now);
    if (untilOpening != null && untilOpening > Duration.zero) {
      // Recheck clock changes in the final second, but never schedule the
      // next check later than the actual opening.
      final checkInterval = untilOpening <= const Duration(seconds: 1)
          ? (untilOpening < const Duration(milliseconds: 10)
                ? untilOpening
                : const Duration(milliseconds: 10))
          : untilOpening - const Duration(seconds: 1);
      if (checkInterval < interval) interval = checkInterval;
    }
    final previous = _rankingService.evaluate(
      activity,
      now,
      allowLiveEnrollmentEntry: true,
    );
    _transitionTimer = Timer(interval, () {
      if (!mounted) return;
      _scheduledTransition = null;
      final snapshot = _latestSnapshot;
      if (snapshot != null) {
        _expireDraftIfNoLongerUsable(snapshot);
      }
      final current = _rankingService.evaluate(
        snapshot?.activity ?? activity,
        _now(),
        allowLiveEnrollmentEntry: true,
      );
      if (current.action != previous.action ||
          current.registrationTimeState != previous.registrationTimeState ||
          current.activityTimeState != previous.activityTimeState) {
        setState(() {});
      } else {
        _scheduleTransition(snapshot?.activity ?? activity);
      }
    });
  }

  UserModel? _registrationUser() {
    final profile = ref.read(currentUserProvider);
    final user = profile.asData?.value;
    if (user?.userId != null) return user;
    _showMessage(
      profile.isLoading
          ? '正在加载个人资料，请稍后再试。'
          : '个人资料暂不可用，请在「我的」刷新后再试。',
    );
    return null;
  }

  Future<void> _enroll() async {
    if (_submitting ||
        ref.read(activityRegistrationSubmissionProvider).containsKey((
          _currentAccountId(),
          widget.id,
        ))) {
      return;
    }
    final user = _registrationUser();
    if (user == null) return;
    _stopAutomaticRegistration(null);
    final accountId = _currentAccountId();
    if (accountId == null) return;
    final activityId = widget.id;
    final session = _sessionGeneration;
    var version = _detailVersion;
    bool isCurrent() =>
        mounted &&
        widget.id == activityId &&
        session == _sessionGeneration &&
        _currentAccountId() == accountId;
    setState(() {
      _submitting = true;
      _progressLabel = '正在校验报名信息';
      _teamScopeErrors = const [];
    });
    try {
      final outcome = await ref
          .read(activityRegistrationRunnerProvider)
          .run(
            activityId: activityId,
            user: user,
            loadSnapshot: () async {
              final snapshot = await _reloadDetailSnapshot(reuseRecent: true);
              version = _detailVersion;
              return snapshot;
            },
            checkContext: () => _assertRegistrationFlow(
              accountId,
              activityId,
              session,
              version,
              // U5: no requireOpen — a manual attempt before signup opens
              // is allowed; the live server response still decides.
            ),
            selectChoice: (choices) =>
                _selectEnrollmentOption(choices, submitting: true),
            selectTeam: (teams, option) => _selectTeam(teams, option),
            confirm: (role, team, changed) =>
                _confirm(role, team, changed: changed),
            onMessage: (message) {
              if (isCurrent()) _showMessage(message);
            },
            onProgress: (message) {
              if (isCurrent()) setState(() => _progressLabel = message);
            },
            onScopeErrors: (errors) {
              if (isCurrent()) _showTeamScopeErrors(errors);
            },
            onValidationRelease: (release) {
              if (isCurrent()) _releaseValidation = release;
            },
          );
      if (!isCurrent() || outcome == null) return;
      switch (outcome.result) {
        case Success(data: '报名成功'):
          final synchronized = await _synchronize();
          if (isCurrent()) {
            _showMessage(synchronized ? '报名成功' : '报名成功，但最新活动信息同步失败，请稍后刷新。');
          }
        case Success():
          _showMessage('报名请求已受理，仍在处理中，请稍后查询结果。');
        case Failure(:final exception):
          _showFailure(exception);
      }
    } finally {
      if (isCurrent()) {
        setState(() {
          _submitting = false;
          _progressLabel = null;
        });
      }
    }
  }

  Future<void> _queryRegistrationResult() async {
    if (_submitting) return;
    final accountId = _currentAccountId();
    final activityId = widget.id;
    final session = _sessionGeneration;
    if (accountId == null) return;
    final submissions = ref.read(
      activityRegistrationSubmissionProvider.notifier,
    );
    var pending = ref.read(
      activityRegistrationSubmissionProvider,
    )[(accountId, activityId)];
    if (pending == null) return;
    bool isCurrent() =>
        mounted &&
        widget.id == activityId &&
        _currentAccountId() == accountId &&
        session == _sessionGeneration;
    setState(() {
      _submitting = true;
      _progressLabel = '正在查询报名结果';
    });
    try {
      final result = pending.phase == RegistrationSubmissionPhase.succeeded
          ? const ApiResult<String>.success('报名成功')
          : await _pollEnrollResult(
              ref.read(activityRepositoryProvider),
              activityId,
              accountId,
              session,
            );
      if (!isCurrent()) return;
      if (result case Success(data: '报名成功')) {
        pending = submissions.update(
          accountId,
          activityId,
          pending,
          RegistrationSubmissionPhase.succeeded,
        );
        _draftStore(accountId)
            .clear(activityId: activityId, currentUserId: accountId);
      }
      final synchronized = await _synchronize();
      if (!isCurrent()) return;
      final confirmed = _hasConfirmedEnrollment(_latestSnapshot);
      if (confirmed || (result is Success<String> && result.data == '报名成功')) {
        _showMessage(synchronized ? '报名已提交，状态已同步。' : '报名已提交，但最新状态同步失败，请稍后刷新。');
      } else {
        if (pending != null) {
          submissions.update(
            accountId,
            activityId,
            pending,
            result is Success
                ? RegistrationSubmissionPhase.processing
                : RegistrationSubmissionPhase.uncertain,
          );
        }
        _showMessage(
          result is Failure<String>
              ? result.exception.message
              : '报名仍在处理中，请稍后查询；持续未明请联系活动负责人。',
        );
      }
    } catch (error) {
      if (isCurrent()) {
        _showMessage(
          error is ApiException ? error.message : '报名结果查询失败，请稍后再查询。',
        );
      }
    } finally {
      if (isCurrent()) {
        setState(() {
          _submitting = false;
          _progressLabel = null;
        });
      }
    }
  }

  Future<bool> _synchronize() async {
    final activityId = widget.id;
    final accountId = _currentAccountId();
    var synchronized = await _refreshDetail(
      showFailure: false,
      afterMutation: true,
    );
    if (!mounted ||
        widget.id != activityId ||
        _currentAccountId() != accountId) {
      return false;
    }
    // 变异后刷新我的活动列表：唯一数据源是 myActivitiesProvider，只
    // invalidate(activityProvider) 不会重新请求（它派生自前者的 future）。
    ref.invalidate(myActivitiesProvider);
    ref.invalidate(activityProvider);
    ref.invalidate(activityPageProvider);
    try {
      await ref.read(currentUserProvider.notifier).refresh(force: true);
    } catch (_) {
      synchronized = false;
    }
    return synchronized;
  }

  static bool _hasConfirmedEnrollment(ActivityDetailSnapshot? snapshot) {
    final status = snapshot?.enrollment.status;
    return status == 1 ||
        status == '1' ||
        status == 2 ||
        status == '2' ||
        snapshot?.activity.participates == true;
  }

  Future<EnrollmentChoice?> _selectEnrollmentOption(
    List<EnrollmentChoice> supported, {
    bool submitting = false,
  }) async {
    if (supported.isEmpty) {
      _showMessage('服务器未返回可用的报名类型。');
      return null;
    }
    if (supported.length == 1) return supported.single;
    return showProtoDetailSheet<({EnrollmentOption option, int enrollWay})>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          protoSheetHeading(context, submitting ? '选择并报名' : '选择报名类型'),
          for (final option in supported) ...[
            _DetailChoiceRow(
              label:
                  '${_roleLabel(option.option.role)} · ${option.enrollWay == 1 ? '个人报名' : '团队报名'}${submitting && option.enrollWay == 1 ? ' · 选择后直接报名' : ''}',
              onTap: () =>
                  Navigator.of(context, rootNavigator: true).pop(option),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Future<ActivityTeam?> _selectTeam(
    List<ActivityTeam> teams,
    EnrollmentOption option, {
    bool configurationOnly = false,
  }) {
    final maximum = configurationOnly
        ? null
        : registrationTeamMemberLimit(option);
    return showProtoDetailSheet<ActivityTeam>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          protoSheetHeading(context, '选择报名团队'),
          for (final team in teams) ...[
            _DetailTeamRow(
              team: team,
              onTap: () {
                final members = team.memberNum;
                if (maximum != null &&
                    maximum > 0 &&
                    members != null &&
                    members > maximum) {
                  _showMessage('人员数量不能超过$maximum人');
                  return;
                }
                Navigator.of(context, rootNavigator: true).pop(team);
              },
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  void _showTeamScopeErrors(List<dynamic> errors) {
    setState(() {
      _teamScopeErrors = errors.map(_scopeErrorText).toList(growable: false);
    });
    _showMessage('团队成员不符合报名条件，请查看报名信息。');
  }

  static String _scopeErrorText(dynamic error) {
    if (error is String) return error;
    try {
      return jsonEncode(error);
    } catch (_) {
      return '$error';
    }
  }

  Future<ApiResult<String>> _pollEnrollResult(
    ActivityRepository repository,
    String activityId,
    String accountId,
    int session,
  ) => ref
      .read(activityRegistrationRunnerProvider)
      .poll(
        activityId,
        accountId,
        isCurrent: () =>
            mounted &&
            widget.id == activityId &&
            session == _sessionGeneration &&
            _currentAccountId() == accountId,
      );

  Future<bool> _confirm(
    String roleName,
    ActivityTeam? team, {
    bool changed = false,
  }) async =>
      await showProtoDetailSheet<bool>(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            protoSheetHeading(context, '确认报名'),
            protoSheetText(
              context,
              '${changed ? '原报名配置已失效，请确认本次选择。\n' : ''}${team == null ? '确认以$roleName身份报名该活动？' : '确认使用团队“${team.name}”报名该活动？'}',
            ),
            protoSheetActions(
              context: context,
              secondaryLabel: '返回',
              onSecondary: () =>
                  Navigator.of(context, rootNavigator: true).pop(false),
              primaryLabel: '确认报名',
              onPrimary: () =>
                  Navigator.of(context, rootNavigator: true).pop(true),
            ),
          ],
        ),
      ) ??
      false;

  void _showLinkFailure(ExternalLinkType type) {
    final target = switch (type) {
      ExternalLinkType.phone => '拨号应用',
      ExternalLinkType.qqGroup => 'QQ 群页面',
      ExternalLinkType.url => '浏览器',
      ExternalLinkType.email => '邮件应用',
    };
    _showMessage('无法打开$target，请确认系统已安装可用应用。');
  }

  void _showFailure(ApiException exception) => _showMessage(exception.message);

  void _showMessage(String message) {
    if (!mounted) return;
    showAppToast(context, message);
  }

  static String _roleLabel(int role) => switch (role) {
    2 => '参加者',
    3 => '观摩者',
    _ => '未知角色',
  };

  static String _registrationRoleAndWay(int role, int way) =>
      '${_roleLabel(role)}·${way == 1 ? '个人报名' : '团队报名'}';

  static bool _present(String? value) => value?.trim().isNotEmpty == true;

  static String? _scopeText(Activity activity) => switch (activity.scope) {
    1 => '全校学生',
    2 when activity.enrollmentScopes.isNotEmpty =>
      activity.enrollmentScopes.join('、'),
    3 => '基层组织机构名单',
    null when activity.enrollmentScopes.isNotEmpty =>
      activity.enrollmentScopes.join('、'),
    _ => null,
  };

  static String? _yesNo(int? value) => switch (value) {
    0 => '否',
    1 => '是',
    _ => null,
  };

  static String? _participationText(int? value) => switch (value) {
    1 => '自行前往参加',
    2 => '报名参加',
    _ => null,
  };

  static String? _signInText(int? value) => switch (value) {
    0 => '雷达/扫码',
    1 => '扫码',
    _ => null,
  };

  static String? _checkOutText(int? value) => switch (value) {
    0 => '雷达（可扫码）',
    1 => '扫码（无需定位）',
    2 => '扫码（必须定位）',
    _ => null,
  };

  static String? _cancelReviewText(int? value) => switch (value) {
    0 => '不需要审核',
    1 => '需要审核',
    _ => null,
  };
}

class _CancelEnrollmentSheet extends StatefulWidget {
  const _CancelEnrollmentSheet({
    required this.reasonRequired,
    required this.impacts,
  });

  final bool reasonRequired;
  final List<dynamic> impacts;

  @override
  State<_CancelEnrollmentSheet> createState() => _CancelEnrollmentSheetState();
}

class _CancelEnrollmentSheetState extends State<_CancelEnrollmentSheet> {
  final _reasonController = TextEditingController();
  bool _showReasonError = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        protoSheetHeading(context, '取消报名'),
        for (final impact in widget.impacts)
          if (impact is Map &&
              impact['message'] is String &&
              (impact['message'] as String).trim().isNotEmpty)
            protoSheetText(
              context,
              '${impact['name'] is String && (impact['name'] as String).trim().isNotEmpty ? impact['name'] : '你'}：${impact['message']}',
            ),
        protoSheetText(
          context,
          widget.reasonRequired ? '取消原因（必填）' : '取消原因（选填）',
        ),
        ProtoSheetTextField(controller: _reasonController, hint: '填写取消原因'),
        if (_showReasonError)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '请填写取消原因',
              style: TextStyle(
                fontFamily: ProtoTokens.fontFamily,
                fontSize: 11,
                color: context.protoTokens.detailError,
              ),
            ),
          ),
        protoSheetActions(
          context: context,
          secondaryLabel: '返回',
          onSecondary: () => Navigator.of(context, rootNavigator: true).pop(),
          primaryLabel: '确认取消',
          onPrimary: () {
            final value = _reasonController.text.trim();
            if (widget.reasonRequired && value.isEmpty) {
              setState(() => _showReasonError = true);
              return;
            }
            Navigator.of(context, rootNavigator: true).pop(value);
          },
        ),
      ],
    );
  }
}

class _InfoValue {
  const _InfoValue(this.label, this.value);

  final String label;
  final String value;
}

/// 08 阅读分组（`.dt-read-group`；首个上 padding 13，其余 17，
/// 分组间顶边只出现在后一组）。
class _DetailReadGroup extends StatelessWidget {
  const _DetailReadGroup({
    super.key,
    required this.title,
    required this.body,
    this.first = false,
  });

  final String title;
  final Widget body;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Container(
      padding: EdgeInsets.only(top: first ? 13 : 17, bottom: 3),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: tokens.detailReadDivider)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 12,
                decoration: BoxDecoration(
                  color: tokens.detailReadTitleMark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                title,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: tokens.detailReadTitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          body,
        ],
      ),
    );
  }
}

/// 大类中的小节通过留白区分。
class _DetailSection extends StatelessWidget {
  const _DetailSection({
    this.title,
    this.note,
    required this.body,
    this.first = false,
  });

  final String? title;
  final String? note;
  final Widget body;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                title!,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: tokens.detailSecHead,
                ),
              ),
            ),
          body,
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                note!,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  height: 1.6,
                  color: tokens.detailSecNote,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 08 section 内小标题（`.dt-mini-heading`：11px w500）。
class _DetailMiniHeading extends StatelessWidget {
  const _DetailMiniHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 13, bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: ProtoTokens.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: context.protoTokens.detailMiniHeading,
        ),
      ),
    );
  }
}

/// 08 名额/获分规则 chips（padding 9/6，圆角 6，11px，数字 w600）。
class _RoleRules extends StatelessWidget {
  const _RoleRules({required this.rules, required this.showScore});

  final List<ActivityRoleRule> rules;
  final bool showScore;

  @override
  Widget build(BuildContext context) {
    final visible = rules
        .where(
          (rule) =>
              rule.roleName != null &&
              (showScore ? rule.score != null : rule.totalNumber != null),
        )
        .toList(growable: false);
    if (visible.isEmpty) return const SizedBox.shrink();
    final tokens = context.protoTokens;
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (final rule in visible)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: tokens.detailRuleFill,
              borderRadius: BorderRadius.circular(6),
            ),
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 11,
                  color: tokens.detailRuleText,
                ),
                children: [
                  TextSpan(text: '${rule.roleName} '),
                  TextSpan(
                    text: showScore ? '${rule.score}' : '${rule.totalNumber}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: showScore ? ' 分' : ' 人'),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 组织者行（08 用阅读行；电话可点，phoneHidden 时只显示姓名——S30）。
class _OrganizerList extends StatelessWidget {
  const _OrganizerList({required this.contacts, required this.onOpenFailed});

  final List<ActivityContact> contacts;
  final ValueChanged<ExternalLinkType> onOpenFailed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < contacts.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 88,
                  child: Text(
                    i == 0 ? '活动组织者' : '',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 12,
                      height: 1.55,
                      color: tokens.detailRowKey,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AutoLinkText(
                    text:
                        contacts[i].phoneHidden ||
                            contacts[i].phoneNumber == null
                        ? contacts[i].name
                        : '${contacts[i].name}  电话：${contacts[i].phoneNumber}',
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 12,
                      height: 1.55,
                      fontWeight: FontWeight.w500,
                      color: tokens.detailRowVal,
                    ),
                    onOpenFailed: onOpenFailed,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 08 预报名 sheet 的选择行（choiceFill 底 + choiceBorder 边，圆角 9，
/// padding 12；单选圆圈 16，边 1.5 choiceAccent）。
class _DetailChoiceRow extends StatelessWidget {
  const _DetailChoiceRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.detailChoiceFill,
          border: Border.all(color: tokens.detailChoiceBorder),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: tokens.detailChoiceAccent,
                  width: 1.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: ProtoTokens.fontFamily,
                  fontSize: 12,
                  color: tokens.detailChoiceText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 选择报名团队 sheet 的一行（同款容器；队名 12px w600 + 副信息 11px）。
class _DetailTeamRow extends StatelessWidget {
  const _DetailTeamRow({required this.team, required this.onTap});

  final ActivityTeam team;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    final subtitle = [
      if (_ActivityDetailPageState._present(team.captainName))
        '队长：${team.captainName}',
      if (team.memberNum != null) '${team.memberNum} 人',
      if (team.boysNum != null || team.girlsNum != null)
        '男 ${team.boysNum ?? 0} / 女 ${team.girlsNum ?? 0}',
    ].join('  ·  ');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.detailChoiceFill,
          border: Border.all(color: tokens.detailChoiceBorder),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: tokens.detailChoiceAccent,
                  width: 1.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    team.name,
                    style: TextStyle(
                      fontFamily: ProtoTokens.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.detailChoiceText,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: ProtoTokens.fontFamily,
                        fontSize: 11,
                        color: tokens.detailChoiceText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
