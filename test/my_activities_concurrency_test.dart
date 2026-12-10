import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/my_activities_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _old = Activity(id: 'old', title: '旧活动', location: '');
const _fresh = Activity(id: 'fresh', title: '最新活动', location: '');

class _SwitchableAuth extends Auth {
  @override
  Future<AuthSession?> build() async => _session('a');

  void switchAccount() => state = AsyncData(_session('b'));

  AuthSession _session(String id) =>
      AuthSession(openId: id, littleOpenId: '', jwtToken: 'token-$id');
}

class _DelayedRepository extends ActivityRepository {
  _DelayedRepository() : super(Dio());

  final retry = Completer<ApiResult<MyActivitiesResult>>();
  final started = Completer<void>();
  bool fresh = false;
  int retries = 0;
  CancelToken? retryToken;
  bool Function(String?)? retryGuard;

  @override
  Future<ApiResult<MyActivitiesResult>> fetchMyActivitiesDetailed({
    int size = 10,
    MyActivitiesResult? resumeFrom,
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    if (resumeFrom == null) {
      return fresh
          ? const ApiResult.success(MyActivitiesResult(records: [_fresh]))
          : const ApiResult.success(
              MyActivitiesResult(
                records: [_old],
                failedPage: 2,
                failure: ApiException('第 2 页失败'),
              ),
            );
    }
    retries++;
    retryToken = cancelToken;
    retryGuard = tokenGuard;
    started.complete();
    return retry.future;
  }
}

void main() {
  for (final changeAccount in [false, true]) {
    test(
      'discard delayed retry after ${changeAccount ? 'account change' : 'refresh'}',
      () async {
        final repository = _DelayedRepository();
        final auth = _SwitchableAuth();
        final container = ProviderContainer.test(
          overrides: [
            authProvider.overrideWith(() => auth),
            activityRepositoryProvider.overrideWithValue(repository),
          ],
        );
        expect((await container.read(myActivitiesProvider.future)).records, [
          _old,
        ]);
        final notifier = container.read(myActivitiesProvider.notifier);
        final pending = notifier.retryFailedPage();
        await repository.started.future;
        await notifier.retryFailedPage();
        expect(repository.retries, 1);
        expect(repository.retryGuard?.call('token-a'), isTrue);

        repository.fresh = true;
        if (changeAccount) {
          auth.switchAccount();
        } else {
          container.invalidate(myActivitiesProvider);
        }
        expect((await container.read(myActivitiesProvider.future)).records, [
          _fresh,
        ]);
        expect(repository.retryToken?.isCancelled, isTrue);
        expect(repository.retryGuard?.call('token-a'), isFalse);
        repository.retry.complete(
          const ApiResult.success(MyActivitiesResult(records: [_old])),
        );
        await pending;
        expect(container.read(myActivitiesProvider).requireValue.records, [
          _fresh,
        ]);
      },
    );
  }
}
