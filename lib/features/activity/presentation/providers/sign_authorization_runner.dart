import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/activity_sign_status.dart';
import 'activity_provider.dart';

enum SignAuthorizationQueryKind { observed, blocked, failed }

class SignAuthorizationQueryResult {
  const SignAuthorizationQueryResult(
    this.kind, {
    this.observation,
    this.message,
  });
  final SignAuthorizationQueryKind kind;
  final SignAuthorizationObservation? observation;
  final String? message;
}

final signAuthorizationRunnerProvider = Provider<SignAuthorizationRunner>(
  (ref) => SignAuthorizationRunner(ref),
);

/// Performs one explicit read; the caller owns the page and cancellation.
/// isActive must remain false once the originating page/batch generation ends.
/// An observation does not establish a sign-in or sign-out result.
class SignAuthorizationRunner {
  SignAuthorizationRunner(this._ref);
  final Ref _ref;
  final _queries = <(String, int)>{};

  Future<SignAuthorizationQueryResult> query({
    required int signId,
    required bool Function() isActive,
    CancelToken? cancelToken,
  }) async {
    if (!_ref.mounted ||
        !isActive() ||
        signId <= 0 ||
        (cancelToken?.isCancelled ?? false)) {
      return const SignAuthorizationQueryResult(
        SignAuthorizationQueryKind.blocked,
        message: '当前无法查询授权状态。',
      );
    }
    final session = _ref.read(authProvider).asData?.value;
    if (session == null || session.jwtToken.isEmpty) {
      return const SignAuthorizationQueryResult(
        SignAuthorizationQueryKind.blocked,
        message: '登录状态不可用。',
      );
    }
    final key = (session.openId, signId);
    if (!_queries.add(key)) {
      return const SignAuthorizationQueryResult(
        SignAuthorizationQueryKind.blocked,
        message: '正在查询授权状态，请稍候。',
      );
    }
    bool current() =>
        _ref.mounted &&
        isActive() &&
        !(cancelToken?.isCancelled ?? false) &&
        identical(session, _ref.read(authProvider).asData?.value);
    try {
      final result = await _ref
          .read(activityRepositoryProvider)
          .fetchSignAuthorization(
            signId,
            cancelToken: cancelToken,
            tokenGuard: (token) => current() && token == session.jwtToken,
          );
      if (!current()) {
        return const SignAuthorizationQueryResult(
          SignAuthorizationQueryKind.blocked,
          message: '页面或登录状态已变化，请重新查询。',
        );
      }
      return switch (result) {
        Success(:final data) => SignAuthorizationQueryResult(
          SignAuthorizationQueryKind.observed,
          observation: data,
        ),
        Failure(:final exception) => SignAuthorizationQueryResult(
          SignAuthorizationQueryKind.failed,
          message: exception.message,
        ),
      };
    } finally {
      _queries.remove(key);
    }
  }
}
