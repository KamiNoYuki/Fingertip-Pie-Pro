import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_result.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/activity_sign_status.dart';
import '../../domain/activity_sign_out.dart';
import '../../domain/activity_sign_qr.dart';
import 'activity_provider.dart';
import 'direct_sign_in_runner.dart';

enum QrSignOutKind { mayContinue, confirm, locationRejected, blocked }

class QrMissingConfirmation {
  QrMissingConfirmation._(
    this._session,
    this.activityId,
    this.signId,
    List<String> names,
    this.score,
  ) : names = List.unmodifiable(names);
  final Object _session;
  final int activityId, signId, score;
  final List<String> names;
}

class QrSignOutResult {
  const QrSignOutResult(
    this.kind, {
    this.signId,
    this.activityId,
    this.confirmation,
    this.initialEvaluationType = 2,
    this.message,
  });
  final QrSignOutKind kind;
  final int? signId, activityId;
  final int initialEvaluationType;
  final QrMissingConfirmation? confirmation;
  final String? message;
}

final qrSignOutRunnerProvider = Provider<QrSignOutRunner>(
  (ref) => QrSignOutRunner(ref),
);

/// Checks the scanned sign-out batch before opening its evaluation.
class QrSignOutRunner {
  QrSignOutRunner(
    this._ref, {
    int Function()? nowMs,
    this.locationTimeout = const Duration(seconds: 9),
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);
  final Ref _ref;
  final int Function() _nowMs;
  final Duration locationTimeout;
  final _inFlight = <(String, int, int)>{};

  Future<QrSignOutResult> begin({
    required String scan,
    required ActivityQrEntry entry,
    required int timeDistanceMs,
    required bool Function() isActive,
    String? expectedActivityId,
    QrMissingConfirmation? confirmed,
    Future<bool> Function()? requestLocationPermission,
  }) async {
    if (!_ref.mounted || !isActive()) {
      return const QrSignOutResult(QrSignOutKind.blocked, message: '页面已不可用。');
    }
    final session = _ref.read(authProvider).asData?.value;
    if (session == null || session.jwtToken.isEmpty) {
      return const QrSignOutResult(QrSignOutKind.blocked, message: '登录状态不可用。');
    }
    ActivitySignQr decode() => ActivitySignQrDecoder().decode(
      scan,
      entry: entry,
      expectedActivityId: expectedActivityId,
      nowMs: _nowMs(),
      timeDistanceMs: timeDistanceMs,
    );
    final ActivitySignQr qr;
    try {
      qr = decode();
    } on FormatException catch (e) {
      return QrSignOutResult(QrSignOutKind.blocked, message: e.message);
    }
    if (qr.buttonType != 2 || !qr.freshness.permitsAttempt) {
      return const QrSignOutResult(
        QrSignOutKind.blocked,
        message: '签退二维码无效或已过期。',
      );
    }
    final activityId = int.parse(qr.activityId), signId = int.parse(qr.signId);
    final key = (session.openId, activityId, signId);
    if (!_inFlight.add(key)) {
      return const QrSignOutResult(
        QrSignOutKind.blocked,
        message: '正在检查签退，请稍候。',
      );
    }
    bool current() {
      if (!_ref.mounted ||
          !isActive() ||
          !identical(session, _ref.read(authProvider).asData?.value)) {
        return false;
      }
      try {
        return decode().freshness.permitsAttempt;
      } catch (_) {
        return false;
      }
    }

    bool guard(String? token) => current() && token == session.jwtToken;
    try {
      final repo = _ref.read(activityRepositoryProvider);
      Future<(ActivitySignOutCheck, bool)> readState() async {
        final buttonResult = await repo.fetchSignButton(
          '$activityId',
          tokenGuard: guard,
        );
        if (!current()) throw const ApiException('二维码或页面状态已变化，请重新扫码。');
        final button = switch (buttonResult) {
          Success(:final data) => data,
          Failure(:final exception) => throw exception,
        };
        if (button.id != signId ||
            button.buttonType != 2 ||
            button.buttonStatus != 2 ||
            button.handleStatus != 0) {
          throw const ApiException('签退批次已变化，请重新扫码。');
        }
        final checkResult = await repo.checkActivitySignOut(
          '$activityId',
          tokenGuard: guard,
        );
        if (!current()) throw const ApiException('二维码或页面状态已变化，请重新扫码。');
        final check = switch (checkResult) {
          Success(:final data) => data,
          Failure(:final exception) => throw exception,
        };
        if (check.judgeSignOut == 1 || check.judgeSignOut == 3) {
          throw const ApiException('签退已完成或已关闭，请查看活动详情。');
        }
        var authorized = button.authorizedBranch;
        if (entry == ActivityQrEntry.scanner) {
          final authResult = await repo.fetchSignAuthorization(
            signId,
            tokenGuard: guard,
            extraParameters: {
              ...qr.payload,
              'checkOutType': check.checkOutType,
            },
          );
          if (!current()) throw const ApiException('二维码或页面状态已变化，请重新扫码。');
          authorized = switch (authResult) {
            Success(:final data) => data.authorizedBranch,
            Failure(:final exception) => throw exception,
          };
        }
        if (!authorized &&
            (check.missingNames == null ||
                ![0, 1, 2].contains(check.checkOutType) ||
                (check.missingNames!.isNotEmpty &&
                    check.expectedReduceScore == null))) {
          throw const ApiException('当前签退方式或漏签情况无法确认。');
        }
        return (check, authorized);
      }

      QrSignOutResult? needsConfirmation(ActivitySignOutCheck check) {
        final names = check.missingNames!;
        if (names.isEmpty) return null;
        if (confirmed != null &&
            identical(confirmed._session, session) &&
            confirmed.activityId == activityId &&
            confirmed.signId == signId &&
            confirmed.score == check.expectedReduceScore &&
            listEquals(confirmed.names, names)) {
          return null;
        }
        return QrSignOutResult(
          QrSignOutKind.confirm,
          confirmation: QrMissingConfirmation._(
            session,
            activityId,
            signId,
            names,
            check.expectedReduceScore!,
          ),
        );
      }

      final first = await readState();
      if (first.$2) {
        return QrSignOutResult(
          QrSignOutKind.mayContinue,
          activityId: activityId,
          signId: signId,
        );
      }
      final prompt = needsConfirmation(first.$1);
      if (prompt != null) return prompt;
      if (first.$1.checkOutType == 0 || first.$1.checkOutType == 1) {
        return QrSignOutResult(
          QrSignOutKind.mayContinue,
          activityId: activityId,
          signId: signId,
          initialEvaluationType: 1,
        );
      }
      if (!(await (requestLocationPermission?.call() ?? Future.value(false))) ||
          !current()) {
        return const QrSignOutResult(
          QrSignOutKind.blocked,
          message: '此签退需要位置授权。',
        );
      }
      final location = await _ref
          .read(signInLocationSourceProvider)
          .current()
          .timeout(locationTimeout);
      if (!current()) throw const ApiException('二维码或页面状态已变化，请重新扫码。');
      final latest = await readState();
      if (latest.$2) {
        return QrSignOutResult(
          QrSignOutKind.mayContinue,
          activityId: activityId,
          signId: signId,
        );
      }
      final promptAgain = needsConfirmation(latest.$1);
      if (promptAgain != null) return promptAgain;
      if (latest.$1.checkOutType != 2) {
        throw const ApiException('签退方式已变化，请重新扫码。');
      }
      final result = await repo.checkSignOutLocation(
        SignOutLocationRequest(
          activityId: activityId,
          signId: signId,
          location: location,
          extraParameters: {
            ...qr.payload,
            'checkOutType': latest.$1.checkOutType,
          },
        ),
        tokenGuard: guard,
      );
      if (!current()) throw const ApiException('二维码或页面状态已变化，请重新扫码。');
      final locationCheck = switch (result) {
        Success(:final data) => data,
        Failure(:final exception) => throw exception,
      };
      return QrSignOutResult(
        locationCheck.mayContinue
            ? QrSignOutKind.mayContinue
            : QrSignOutKind.locationRejected,
        activityId: activityId,
        signId: signId,
        initialEvaluationType: entry == ActivityQrEntry.detail ? 1 : 2,
        message: locationCheck.message,
      );
    } on TimeoutException {
      return const QrSignOutResult(
        QrSignOutKind.blocked,
        message: '获取定位超时，请重新扫码。',
      );
    } on ApiException catch (e) {
      return QrSignOutResult(QrSignOutKind.blocked, message: e.message);
    } catch (_) {
      return const QrSignOutResult(
        QrSignOutKind.blocked,
        message: '无法检查签退，请重新扫码。',
      );
    } finally {
      _inFlight.remove(key);
    }
  }
}
