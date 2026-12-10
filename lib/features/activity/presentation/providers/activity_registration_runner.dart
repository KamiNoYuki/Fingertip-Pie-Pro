import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/data/models/user_model.dart';
import '../../../profile/presentation/providers/user_provider.dart';
import '../../data/models/activity_detail_snapshot.dart';
import '../../data/models/activity_team.dart';
import '../../data/models/enrollment_type.dart';
import '../../domain/activity_business_state.dart';
import '../../domain/activity_ranking_service.dart';
import '../../domain/activity_registration_choices.dart';
import '../../domain/activity_registration_draft.dart';
import 'activity_provider.dart';
import 'activity_registration_draft_provider.dart';
import 'activity_registration_submission_provider.dart';

final activityRegistrationRunnerProvider = Provider(
  ActivityRegistrationRunner.new,
);

class RegistrationRunResult {
  const RegistrationRunResult(this.result, {this.sent = false});
  final ApiResult<String> result;
  final bool sent;
}

/// One write path for both interactive signup and process-local queued tasks.
class ActivityRegistrationRunner {
  ActivityRegistrationRunner(this.ref);
  final Ref ref;

  Future<RegistrationRunResult?> run({
    required String activityId,
    required UserModel user,
    required Future<ActivityDetailSnapshot?> Function() loadSnapshot,
    required void Function() checkContext,
    ActivityRegistrationDraft? automaticDraft,
    Future<EnrollmentChoice?> Function(List<EnrollmentChoice>)? selectChoice,
    Future<ActivityTeam?> Function(List<ActivityTeam>, EnrollmentOption)?
    selectTeam,
    Future<bool> Function(String, ActivityTeam?, bool)? confirm,
    void Function(String)? onMessage,
    void Function(String)? onProgress,
    void Function(List<dynamic>)? onScopeErrors,
    void Function(void Function()?)? onValidationRelease,
  }) async {
    final session = ref.read(authProvider).asData?.value;
    final accountId = session?.openId;
    final userId = user.userId;
    if (accountId == null ||
        userId == null ||
        ref.read(currentUserProvider).asData?.value?.userId != userId) {
      return const RegistrationRunResult(
        Failure(ApiException('登录状态暂不可用，请稍后重试。')),
      );
    }
    final automatic = automaticDraft != null;
    DateTime now() => ref.read(activityRegistrationNowProvider)();
    bool currentSession() =>
        ref.mounted && identical(ref.read(authProvider).asData?.value, session);
    final submissions = ref.read(
      activityRegistrationSubmissionProvider.notifier,
    );
    var operation = submissions.acquire(
      accountId,
      activityId,
      automatic: automatic,
    );
    if (operation == null) return null;
    final initial = operation;
    void releaseValidation() =>
        submissions.update(accountId, activityId, initial, null);
    onValidationRelease?.call(releaseValidation);
    void update(RegistrationSubmissionPhase? phase) {
      if (operation != null) {
        operation = submissions.update(
          accountId,
          activityId,
          operation!,
          phase,
        );
      }
    }

    var sent = false;
    ProviderSubscription<AsyncValue<EnrollmentTypeInfo>>? subscription;
    void checkSession() {
      if (!currentSession()) throw const ApiException('登录会话已变化，请重新发起操作。');
      checkContext();
    }

    try {
      checkSession();
      final liveSnapshot = await loadSnapshot();
      checkSession();
      if (liveSnapshot == null) return null;
      if (liveSnapshot.activity.id != activityId) {
        throw const ApiException('活动信息不匹配，请刷新后重试。');
      }
      void check() {
        checkSession();
        final state = const ActivityRankingService().evaluate(
          liveSnapshot.activity.copyWith(
            canEnroll: liveSnapshot.enrollment.isEnroll,
          ),
          now(),
          enrollment: liveSnapshot.enrollment,
          allowLiveEnrollmentEntry: true,
        );
        // U5: a manual attempt before signup opens is allowed. The
        // configureEnrollment action may proceed only for a manual tap;
        // the automatic pre-registration queue still requires enroll.
        final actionAllowed =
            state.action == ActivityAction.enroll ||
            (!automatic &&
                state.action == ActivityAction.configureEnrollment);
        if (!actionAllowed) {
          throw ApiException(state.actionLabel);
        }
        if (state.remainingSlots == 0) throw const ApiException('名额已满');
        if (automatic &&
            (automaticDraft.isExpired(now()) ||
                !identical(
                  ref.read(
                    activityRegistrationDraftStoreProvider,
                  )['$accountId::$activityId'],
                  automaticDraft,
                ))) {
          throw const ApiException('报名配置已失效，请重新配置。');
        }
      }

      check();
      final activity = liveSnapshot.activity;
      final repository = ref.read(activityRepositoryProvider);
      final typeProvider = activityEnrollmentAvailabilityProvider(activityId);
      subscription = ref.listen(typeProvider, (_, _) {});
      final generation = ref.read(typeProvider.notifier).generation;
      if (automatic && ref.read(typeProvider).hasError) {
        throw ref.read(typeProvider).error!;
      }
      final typeResult = ApiResult.success(
        await ref.read(typeProvider.notifier).ensureForEnrollment(),
      );
      check();
      void checkType() {
        check();
        if (!ref.read(typeProvider.exists) ||
            ref.read(typeProvider.notifier).generation != generation) {
          throw const ApiException('活动信息已更新，请重新发起报名。');
        }
      }

      checkType();
      final typeInfo = switch (typeResult) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      final plate = typeInfo.plate ?? activity.plate;
      if (plate == null) throw const ApiException('活动板块信息不完整，暂无法报名。');
      final choices = registrationChoices(typeInfo.ruleVoList);
      final draftStore = ref.read(
        activityRegistrationDraftStoreProvider.notifier,
      );
      draftStore.synchronizeAccount(accountId);
      var draft = draftStore.read(
        activityId: activityId,
        currentUserId: accountId,
        now: now(),
      );
      if (draft != null &&
          ((draft.ruleFingerprint != null &&
                  draft.ruleFingerprint !=
                      registrationRuleFingerprint(activity)) ||
              !sameRegistrationChoiceRules(
                registrationChoices(registrationDetailOptions(activity)),
                choices,
              ))) {
        draftStore.invalidate(activityId: activityId, currentUserId: accountId);
        draft = null;
      }
      var choice = registrationChoiceFromDraft(choices, draft);
      if (draft != null && choice == null) {
        draftStore.invalidate(activityId: activityId, currentUserId: accountId);
        draft = null;
      }
      final changed = draftStore.requiresConfirmation(activityId, accountId);
      if (automatic && (changed || choice == null)) {
        throw const ApiException('报名配置已失效，请重新选择并开启自动报名。');
      }
      if (changed) onMessage?.call('报名规则或配置已变化，请重新选择并确认。');
      final selectedNow = choice == null && choices.length > 1;
      choice ??= await selectChoice?.call(choices);
      checkType();
      if (choice == null) return null;
      final option = choice.option;
      if ((option.enrolled ?? 0) != 0) {
        throw const ApiException('该报名类型需要补充附件，请通过官方入口完成报名。');
      }
      var needsConfirmation =
          choice.enrollWay == 2 || (changed && !selectedNow);
      onProgress?.call('正在以${registrationRoleLabel(option.role)}身份报名');
      ActivityTeam? team;
      if (choice.enrollWay == 2) {
        final teamsResult = await repository.fetchCreatedTeams();
        checkType();
        switch (teamsResult) {
          case Success(:final data):
            final savedTeam = data
                .where((item) => item.teamId == draft?.teamId)
                .firstOrNull;
            if (draft?.teamId != null && savedTeam == null) {
              draftStore.invalidate(
                activityId: activityId,
                currentUserId: accountId,
              );
              onMessage?.call('已选团队已不可用，请重新选择。');
            }
            if (automatic && savedTeam == null) {
              throw const ApiException('已配置团队不可用，请重新选择团队。');
            }
            if (data.isEmpty) throw const ApiException('请先创建团队~');
            if (savedTeam != null && !changed) needsConfirmation = false;
            team = savedTeam ?? await selectTeam?.call(data, option);
          case Failure(:final exception):
            throw exception;
        }
        checkType();
        if (team == null) return null;
      }
      final availabilityError = _availabilityError(
        typeInfo,
        option,
        choice.enrollWay,
        user,
        team,
      );
      if (availabilityError != null) {
        if (team != null && draft?.teamId == team.teamId) {
          draftStore.invalidate(
            activityId: activityId,
            currentUserId: accountId,
          );
        }
        throw ApiException(availabilityError);
      }
      checkType();
      if (team != null) {
        final scope = await repository.verifyTeamScope(
          teamId: team.teamId,
          activityId: activityId,
        );
        checkType();
        switch (scope) {
          case Success(:final data) when data.isNotEmpty:
            if (draft?.teamId == team.teamId) {
              draftStore.invalidate(
                activityId: activityId,
                currentUserId: accountId,
              );
            }
            onScopeErrors?.call(data);
            throw ApiException(
              automatic
                  ? '团队成员不符合报名条件：${data.join('；')}'
                  : '团队成员不符合报名条件，请查看报名信息。',
            );
          case Failure(:final exception):
            throw exception;
          case Success():
            break;
        }
      }
      if (!needsConfirmation) {
        onMessage?.call(
          draft != null
              ? '正在按已配置的信息报名'
              : '正在以${registrationRoleLabel(option.role)}身份报名',
        );
      }
      final verify = await repository.verifyEnroll(
        activityId: activityId,
        userId: userId,
        role: option.role,
        enrollWay: choice.enrollWay,
        plate: plate,
        teamId: team?.teamId,
      );
      checkType();
      final verification = switch (verify) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      final roleName = verification.roleName?.trim().isNotEmpty == true
          ? verification.roleName!.trim()
          : registrationRoleLabel(option.role);
      if (roleName != registrationRoleLabel(option.role)) {
        throw const ApiException('校验返回的报名角色与选择不一致，请刷新后重试。');
      }
      if (needsConfirmation) {
        if (automatic) {
          throw const ApiException('报名配置需要重新确认，请手动报名。');
        }
        final confirmed = await confirm?.call(roleName, team, changed) ?? false;
        checkType();
        if (!confirmed) return null;
      }
      final maleNumber = option.role == 3
          ? 0
          : team?.boysNum ?? (user.sex == 1 ? 1 : 0);
      final femaleNumber = option.role == 3
          ? 0
          : team?.girlsNum ?? (user.sex == 2 ? 1 : 0);
      if (option.role == 2 && team == null && maleNumber + femaleNumber != 1) {
        throw const ApiException('用户资料未提供可用于报名的性别信息。');
      }
      checkType();
      ref.read(typeProvider.notifier).invalidateData();
      update(RegistrationSubmissionPhase.submitting);
      onValidationRelease?.call(null);
      sent = true;
      onProgress?.call('正在以$roleName身份提交报名');
      var result = await repository.confirmEnroll(
        activityId: activityId,
        userId: team?.captainId ?? userId,
        roleName: roleName,
        role: option.role,
        countNumber: team?.memberNum ?? 1,
        femaleNumber: femaleNumber,
        maleNumber: maleNumber,
        personalNumber: team == null && option.role == 2 ? 1 : 0,
        teamNumber: team == null ? 0 : 1,
        teamTotalNumber: team?.memberNum ?? 0,
        attendNumber: option.role == 2 ? team?.memberNum ?? 1 : 0,
        viewNumber: option.role == 3 ? 1 : 0,
        enrollWay: choice.enrollWay,
        plate: plate,
        teamId: team?.teamId,
      );

      switch (result) {
        case Success(data: '报名成功'):
          update(RegistrationSubmissionPhase.succeeded);
        case Success():
          update(RegistrationSubmissionPhase.processing);
        case Failure(:final exception):
          update(
            exception.code != null && exception.code != 0
                ? null
                : RegistrationSubmissionPhase.uncertain,
          );
      }
      if (currentSession() &&
          result is Success<String> &&
          result.data == '报名请求已接收，正在处理中') {
        result = await poll(activityId, accountId, isCurrent: currentSession);
        switch (result) {
          case Success(data: '报名成功'):
            update(RegistrationSubmissionPhase.succeeded);
          case Success():
            update(RegistrationSubmissionPhase.processing);
          case Failure():
            update(RegistrationSubmissionPhase.uncertain);
        }
      }
      if (currentSession() &&
          result is Success<String> &&
          result.data == '报名成功') {
        draftStore.clear(activityId: activityId, currentUserId: accountId);
      }
      return RegistrationRunResult(result, sent: true);
    } catch (error) {
      if (!sent && currentSession()) {
        final provider = activityEnrollmentAvailabilityProvider(activityId);
        if (ref.read(provider.exists)) {
          ref.read(provider.notifier).invalidateData();
        }
      }
      if (sent && operation?.phase != RegistrationSubmissionPhase.succeeded) {
        update(RegistrationSubmissionPhase.uncertain);
      }
      return RegistrationRunResult(
        Failure(
          error is ApiException
              ? error
              : ApiException(
                  error is FormatException ? error.message : '报名信息处理失败，请刷新后重试。',
                ),
        ),
        sent: sent,
      );
    } finally {
      subscription?.close();
      if (!sent) update(null);
      onValidationRelease?.call(null);
    }
  }

  Future<ApiResult<String>> poll(
    String activityId,
    String accountId, {
    required bool Function() isCurrent,
  }) async {
    final submissions = ref.read(
      activityRegistrationSubmissionProvider.notifier,
    );
    if (!submissions.beginQuery(accountId, activityId)) {
      return const Failure(ApiException('报名结果正在查询，请稍候再试。'));
    }
    try {
      const pending = '报名请求已接收，正在处理中';
      await Future<void>.delayed(const Duration(milliseconds: 500));
      for (var attempt = 0; attempt < 4; attempt++) {
        if (!isCurrent()) return const Failure(ApiException('报名结果查询已取消。'));
        final result = await ref
            .read(activityRepositoryProvider)
            .fetchEnrollResult(activityId);
        if (!isCurrent()) return const Failure(ApiException('报名结果查询已取消。'));
        if (result is Failure<String> ||
            result is Success<String> && result.data != pending) {
          return result;
        }
        if (attempt < 3) await Future<void>.delayed(const Duration(seconds: 2));
      }
      return const Success(pending);
    } finally {
      submissions.finishQuery(accountId, activityId);
    }
  }

  static String? _availabilityError(
    EnrollmentTypeInfo info,
    EnrollmentOption option,
    int enrollWay,
    UserModel user,
    ActivityTeam? team,
  ) {
    const full = '人数已满,请先看看其他活动~';
    if ((info.countNumber ?? 0) <= 0) return '活动$full';
    if (option.role == 2 && enrollWay == 1 && (info.attendNumber ?? 0) <= 0) {
      return '参加者个人$full';
    }
    if (option.role == 2 && enrollWay == 2 && (info.teamNumber ?? 0) <= 0) {
      return '参加者团队$full';
    }
    if (option.role == 3 && (info.viewNumber ?? 0) <= 0) return '观摩者$full';
    if (enrollWay == 1 && option.role == 2) {
      if (user.sex == 1 && (info.maleNumber ?? 0) <= 0) return '男生$full';
      if (user.sex == 2 && (info.femaleNumber ?? 0) <= 0) return '女生$full';
    }
    if (team == null) return null;
    final members = team.memberNum;
    final captainId = team.captainId;
    final boys = team.boysNum;
    final girls = team.girlsNum;
    if (members == null || captainId == null || boys == null || girls == null) {
      return '团队人数或队长信息不完整，无法报名。';
    }
    if (members <= 0 || boys < 0 || girls < 0 || boys + girls != members) {
      return '团队人数统计异常，请刷新团队后重试。';
    }
    if (captainId != user.userId) return '当前用户已不是该团队队长，请重新选择。';
    final maximum = registrationTeamMemberLimit(option);
    if (maximum != null && maximum > 0 && members > maximum) {
      return '人员数量不能超过$maximum人';
    }
    if (info.teamTotalNumber case final remaining? when remaining < members) {
      return '团队成员名额不足$members人';
    }
    if (user.sex == 1) {
      if (info.maleNumber case final remaining? when boys > remaining) {
        return '男生名额不足$remaining人';
      }
    }
    if (user.sex == 2) {
      if (info.femaleNumber case final remaining? when girls > remaining) {
        return '女生名额不足$remaining人';
      }
    }
    return null;
  }
}
