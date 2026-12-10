import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/activity_sign_in.dart';
import 'activity_provider.dart';
import 'activity_sign_status_provider.dart';
import 'pending_sign_out_provider.dart';
import 'sign_history_provider.dart';

final activitySignInProvider =
    NotifierProvider<
      ActivitySignInController,
      Map<(String, int, int), SignInResultKind>
    >(ActivitySignInController.new);

/// Keeps write guards in memory across page disposal and account changes.
class ActivitySignInController
    extends Notifier<Map<(String, int, int), SignInResultKind>> {
  final _queries = <(String, int, int)>{};
  @override
  Map<(String, int, int), SignInResultKind> build() => const {};

  /// A matching record is evidence, not proof that this attempt succeeded.
  Future<SignInResult> queryUncertain({
    required int activityId,
    required int signId,
  }) async {
    final session = ref.read(authProvider).asData?.value;
    if (session == null ||
        session.jwtToken.isEmpty ||
        activityId <= 0 ||
        signId <= 0) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '登录状态或签到批次不可用。',
      );
    }
    final key = (session.openId, activityId, signId);
    if (state[key] != SignInResultKind.uncertain || !_queries.add(key)) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '当前没有可查询的待确认结果。',
      );
    }
    try {
      final records = await ref
          .read(signHistoryRepositoryProvider)
          .batches(
            activityId,
            1,
            tokenGuard: (token) =>
                ref.mounted &&
                identical(session, ref.read(authProvider).asData?.value) &&
                token == session.jwtToken,
          );
      if (!ref.mounted ||
          !identical(session, ref.read(authProvider).asData?.value)) {
        return const SignInResult(
          SignInResultKind.blocked,
          message: '登录状态已改变，请重新查询。',
        );
      }
      final matches = records
          .where((record) => record.id == signId)
          .toList(growable: false);
      if (state[key] == SignInResultKind.uncertain &&
          matches.length == 1 &&
          matches.single.signStatus == 1) {
        return const SignInResult(
          SignInResultKind.recordObserved,
          message: '查询到相同编号的已签到记录，本次提交结果仍需核实。',
        );
      }
      return const SignInResult(
        SignInResultKind.uncertain,
        message: '签到结果仍未确认，请稍后查询或联系活动负责人。',
      );
    } catch (_) {
      return const SignInResult(
        SignInResultKind.uncertain,
        message: '签到记录查询失败，结果仍待确认。',
      );
    } finally {
      _queries.remove(key);
    }
  }

  Future<SignInResult> submit(
    SignInRequest request, {
    bool Function()? canSend,
  }) async {
    if (request is QrSignInRequest && canSend == null) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '二维码时效无法确认，请重新扫码。',
      );
    }
    final session = ref.read(authProvider).asData?.value;
    if (session == null || session.jwtToken.isEmpty) {
      return const SignInResult(SignInResultKind.blocked, message: '登录状态不可用。');
    }
    final key = (session.openId, request.activityId, request.signId);
    if (state.containsKey(key)) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '该签到正在处理或结果待确认，请先查询记录。',
      );
    }
    state = Map.unmodifiable({...state, key: SignInResultKind.inFlight});
    final repository = ref.read(activityRepositoryProvider);
    final result = await repository.submitSignIn(
      request,
      tokenGuard: (token) =>
          ref.mounted &&
          identical(session, ref.read(authProvider).asData?.value) &&
          (canSend?.call() ?? true) &&
          token == session.jwtToken,
    );
    if (!ref.mounted) {
      return const SignInResult(
        SignInResultKind.uncertain,
        message: '签到结果待确认，请先查询记录。',
      );
    }
    final next = {...state};
    switch (result.kind) {
      case SignInResultKind.succeeded:
      case SignInResultKind.uncertain:
        next[key] = result.kind;
      case SignInResultKind.locationRejected:
      case SignInResultKind.rejected:
      case SignInResultKind.blocked:
        next.remove(key);
      case SignInResultKind.inFlight:
      case SignInResultKind.recordObserved:
        next[key] = SignInResultKind.uncertain;
    }
    state = Map.unmodifiable(next);
    if (result.kind == SignInResultKind.succeeded ||
        result.kind == SignInResultKind.uncertain) {
      ref.invalidate(activitySignButtonProvider('${request.activityId}'));
      ref.invalidate(activitySignRecordsProvider('${request.activityId}'));
      ref.invalidate(pendingSignOutProvider);
      ref.invalidate(signHistoryPageProvider);
      ref.invalidate(signBatchesProvider);
    }
    if (!identical(session, ref.read(authProvider).asData?.value)) {
      return const SignInResult(
        SignInResultKind.blocked,
        message: '登录状态已改变，请重新查询签到记录。',
      );
    }
    return result;
  }
}
