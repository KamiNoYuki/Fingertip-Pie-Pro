import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/sign_out_evaluation_rule.dart';
import '../../data/models/my_sign_out_evaluation.dart';
import 'activity_provider.dart';

final mySignOutEvaluationProvider = FutureProvider.autoDispose
    .family<MySignOutEvaluation?, int>((ref, activityId) async {
      final session = await ref.watch(authProvider.future);
      if (!ref.mounted || session == null || session.jwtToken.isEmpty) {
        throw const ApiException('登录状态不可用。');
      }
      final cancel = CancelToken();
      ref.onDispose(cancel.cancel);
      bool current() =>
          ref.mounted &&
          identical(session, ref.read(authProvider).asData?.value);
      final result = await ref
          .read(activityRepositoryProvider)
          .fetchMySignOutEvaluation(
            activityId,
            cancelToken: cancel,
            tokenGuard: (token) => current() && token == session.jwtToken,
          );
      if (!current()) throw const ApiException('登录状态已改变，请重新查询。');
      return switch (result) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
    }, retry: (count, error) => null);

/// Requests are scoped to the current session and cancelled when unused.
final signOutEvaluationRulesProvider = FutureProvider.autoDispose
    .family<SignOutEvaluationPreparation, SignOutEvaluationRuleQuery>((
      ref,
      query,
    ) async {
      final sessionFuture = ref.watch(authProvider.future);
      final repository = ref.watch(activityRepositoryProvider);
      final cancel = CancelToken();
      ref.onDispose(cancel.cancel);
      final session = await sessionFuture;
      if (!ref.mounted || session == null || session.jwtToken.isEmpty) {
        throw const ApiException('登录状态不可用。');
      }
      bool current() =>
          ref.mounted &&
          identical(session, ref.read(authProvider).asData?.value);
      bool guard(String? token) => current() && token == session.jwtToken;
      final activityResult = await repository.fetchSignOutActivityFields(
        query.activityId,
        cancelToken: cancel,
        tokenGuard: guard,
      );
      if (!current()) throw const ApiException('登录状态已改变，请重新加载。');
      final activityFields = switch (activityResult) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      final SignOutEvaluationRuleQuery? submissionQuery;
      try {
        submissionQuery = activityFields.prepareSubmission(query);
      } on FormatException {
        throw const ApiException('无法确认活动签退规则，请返回活动后重新检查。');
      }
      final result = await repository.fetchSignOutEvaluationRules(
        submissionQuery ?? query,
        cancelToken: cancel,
        tokenGuard: guard,
      );
      if (!current()) throw const ApiException('登录状态已改变，请重新加载。');
      return switch (result) {
        Success(:final data) => SignOutEvaluationPreparation(
          activityFields: activityFields,
          rules: data,
          submissionQuery: submissionQuery,
        ),
        Failure(:final exception) => throw exception,
      };
    }, retry: (count, error) => null);
