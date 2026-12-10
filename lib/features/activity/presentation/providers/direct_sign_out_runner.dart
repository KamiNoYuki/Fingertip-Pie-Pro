import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/activity_sign_status.dart';
import '../../domain/activity_sign_out.dart';
import 'activity_provider.dart';
import 'direct_sign_in_runner.dart';

enum DirectSignOutCheckKind {
  mayContinue,
  locationRejected,
  needsConfirmation,
  blocked,
}

/// A confirmation applies only to the exact batch and missing-sign list shown.
class MissingSignConfirmation {
  MissingSignConfirmation._({
    required this.signId,
    required this.expectedReduceScore,
    required this._session,
    required this._activityId,
    required List<String> names,
  }) : names = List.unmodifiable(names);
  final int signId;
  final int expectedReduceScore;
  final List<String> names;
  final Object _session;
  final int _activityId;
}

class DirectSignOutCheckResult {
  const DirectSignOutCheckResult(
    this.kind, {
    this.message,
    this.confirmation,
    this.signId,
  });
  final DirectSignOutCheckKind kind;
  final String? message;
  final MissingSignConfirmation? confirmation;
  final int? signId;
}

final directSignOutRunnerProvider = Provider<DirectSignOutRunner>(
  (ref) => DirectSignOutRunner(ref),
);

/// Performs only the detail page's direct-location pre-check, never sign-out.
class DirectSignOutRunner {
  DirectSignOutRunner(
    this._ref, {
    this.locationTimeout = const Duration(seconds: 9),
  });
  final Ref _ref;
  final Duration locationTimeout;
  final _preparing = <(String, int)>{};

  /// Original detail-page authorization branch, observed through fresh reads.
  /// Reaching the preview does not mean sign-out was submitted or completed.
  Future<DirectSignOutCheckResult> authorizedPreview({
    required int activityId,
    required bool Function() isActive,
  }) async {
    if (!_ref.mounted || activityId <= 0 || !isActive()) {
      return const DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: '当前无法检查签退。',
      );
    }
    final session = _ref.read(authProvider).asData?.value;
    if (session == null || session.jwtToken.isEmpty) {
      return const DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: '登录状态不可用。',
      );
    }
    final key = (session.openId, activityId);
    if (!_preparing.add(key)) {
      return const DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: '正在检查签退，请稍候。',
      );
    }
    bool current() =>
        _ref.mounted &&
        isActive() &&
        identical(session, _ref.read(authProvider).asData?.value);
    bool guard(String? token) => current() && token == session.jwtToken;
    try {
      final repository = _ref.read(activityRepositoryProvider);
      final buttonResult = await repository.fetchSignButton(
        '$activityId',
        tokenGuard: guard,
      );
      if (!current()) throw const ApiException('页面或登录状态已变化，请重新操作。');
      final button = switch (buttonResult) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      if (button.buttonType != 2 ||
          button.buttonStatus != 2 ||
          button.handleStatus != 0 ||
          button.id == null ||
          button.id! <= 0 ||
          !button.authorizedBranch) {
        throw const ApiException('当前签退授权或批次已变化，请刷新后重试。');
      }
      final checkResult = await repository.checkActivitySignOut(
        '$activityId',
        tokenGuard: guard,
      );
      if (!current()) throw const ApiException('页面或登录状态已变化，请重新操作。');
      final check = switch (checkResult) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      if (check.judgeSignOut == 1 || check.judgeSignOut == 3) {
        throw const ApiException('当前签退状态已变化，请查看签退情况。');
      }
      return DirectSignOutCheckResult(
        DirectSignOutCheckKind.mayContinue,
        signId: button.id,
      );
    } on ApiException catch (error) {
      return DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: error.message,
      );
    } catch (_) {
      return const DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: '无法检查签退授权，请重试。',
      );
    } finally {
      _preparing.remove(key);
    }
  }

  Future<DirectSignOutCheckResult> begin({
    required int activityId,
    required bool Function() isActive,
    MissingSignConfirmation? confirmedMissing,
  }) async {
    if (!_ref.mounted) {
      return const DirectSignOutCheckResult(DirectSignOutCheckKind.blocked);
    }
    final session = _ref.read(authProvider).asData?.value;
    if (session == null ||
        session.jwtToken.isEmpty ||
        activityId <= 0 ||
        !isActive()) {
      return const DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: '当前无法检查签退。',
      );
    }
    final key = (session.openId, activityId);
    if (!_preparing.add(key)) {
      return const DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: '正在检查签退，请稍候。',
      );
    }
    bool current() =>
        _ref.mounted &&
        isActive() &&
        identical(session, _ref.read(authProvider).asData?.value);
    bool guard(String? token) => current() && token == session.jwtToken;
    try {
      Future<(ActivitySignButton, ActivitySignOutCheck)> readState() async {
        final repository = _ref.read(activityRepositoryProvider);
        final buttonResult = await repository.fetchSignButton(
          '$activityId',
          tokenGuard: guard,
        );
        if (!current()) throw const ApiException('页面或登录状态已变化，请重新操作。');
        final button = switch (buttonResult) {
          Success(:final data) => data,
          Failure(:final exception) => throw exception,
        };
        if (button.buttonType != 2 ||
            button.buttonStatus != 2 ||
            button.handleStatus != 0 ||
            button.id == null ||
            button.id! <= 0) {
          throw const ApiException('当前签退批次不可用，请刷新活动信息。');
        }
        final checkResult = await repository.checkActivitySignOut(
          '$activityId',
          tokenGuard: guard,
        );
        if (!current()) throw const ApiException('页面或登录状态已变化，请重新操作。');
        final check = switch (checkResult) {
          Success(:final data) => data,
          Failure(:final exception) => throw exception,
        };
        // The original client stops at 1/3; other values continue these checks.
        if (check.judgeSignOut == 1 ||
            check.judgeSignOut == 3 ||
            check.checkOutType != 0 ||
            check.missingNames == null ||
            (check.missingNames!.isNotEmpty &&
                check.expectedReduceScore == null)) {
          throw const ApiException('当前签退状态或方式无法确认，请查看签退情况。');
        }
        return (button, check);
      }

      DirectSignOutCheckResult? confirmationFor(
        (ActivitySignButton, ActivitySignOutCheck) state,
      ) {
        final names = state.$2.missingNames!;
        if (names.isEmpty) return null;
        if (confirmedMissing != null &&
            identical(confirmedMissing._session, session) &&
            confirmedMissing._activityId == activityId &&
            confirmedMissing.signId == state.$1.id &&
            confirmedMissing.expectedReduceScore ==
                state.$2.expectedReduceScore &&
            listEquals(confirmedMissing.names, names)) {
          return null;
        }
        return DirectSignOutCheckResult(
          DirectSignOutCheckKind.needsConfirmation,
          confirmation: MissingSignConfirmation._(
            signId: state.$1.id!,
            expectedReduceScore: state.$2.expectedReduceScore!,
            session: session,
            activityId: activityId,
            names: names,
          ),
        );
      }

      final initial = await readState();
      final confirmation = confirmationFor(initial);
      if (confirmation != null) return confirmation;
      final location = await _ref
          .read(signInLocationSourceProvider)
          .current()
          .timeout(locationTimeout);
      if (!current()) throw const ApiException('页面或登录状态已变化，请重新操作。');
      final latest = await readState();
      if (latest.$1.id != initial.$1.id) {
        throw const ApiException('签退批次已变化，请重新操作。');
      }
      final latestConfirmation = confirmationFor(latest);
      if (latestConfirmation != null) return latestConfirmation;
      final result = await _ref
          .read(activityRepositoryProvider)
          .checkSignOutLocation(
            SignOutLocationRequest(
              activityId: activityId,
              signId: latest.$1.id!,
              location: location,
            ),
            tokenGuard: guard,
          );
      if (!current()) throw const ApiException('页面或登录状态已变化，请重新操作。');
      final check = switch (result) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      return DirectSignOutCheckResult(
        check.mayContinue
            ? DirectSignOutCheckKind.mayContinue
            : DirectSignOutCheckKind.locationRejected,
        message: check.message,
        signId: latest.$1.id,
      );
    } on TimeoutException {
      return const DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: '获取定位超时，请重试。',
      );
    } on ApiException catch (error) {
      return DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: error.message,
      );
    } catch (_) {
      return const DirectSignOutCheckResult(
        DirectSignOutCheckKind.blocked,
        message: '无法检查签退，请重试。',
      );
    } finally {
      _preparing.remove(key);
    }
  }
}
