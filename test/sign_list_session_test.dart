import 'dart:async';

import 'support/privacy_preferences.dart';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/pending_sign_out_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_history_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'history, batches and pending lists cannot use a different token',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'other',
        openId: 'other',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      var requests = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        requests++;
        expect(request.headers['Authorization'], 'Bearer original');
        final data = request.path == ApiEndpoints.signHistoryButtons
            ? <Object>[]
            : <String, Object>{'records': <Object>[], 'total': 0};
        return jsonResponse({'code': 0, 'data': data});
      });
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'original',
              littleOpenId: '',
              jwtToken: 'original',
            ),
          ),
          currentUserProvider.overrideWithBuild(
            (_, _) async => const UserModel(schoolId: 6),
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final history = signHistoryPageProvider(1);
      final batches = signBatchesProvider((activityId: 12, type: 2));
      final pending = pendingSignOutProvider((status: 2, page: 1));
      final a = container.listen(history, (_, _) {});
      final b = container.listen(batches, (_, _) {});
      final c = container.listen(pending, (_, _) {});
      addTearDown(() {
        a.close();
        b.close();
        c.close();
      });
      await expectLater(container.read(history.future), throwsA(anything));
      await expectLater(container.read(batches.future), throwsA(anything));
      await expectLater(container.read(pending.future), throwsA(anything));
      expect(requests, 0);
      await storage.saveToken(
        jwtToken: 'original',
        openId: 'original',
        littleOpenId: '',
      );
      container.invalidate(history);
      container.invalidate(batches);
      container.invalidate(pending);
      expect((await container.read(history.future)).records, isEmpty);
      expect(await container.read(batches.future), isEmpty);
      expect((await container.read(pending.future)).records, isEmpty);
      expect(requests, 3);
    },
  );

  test('closing a history query cancels its in-flight request', () async {
    FlutterSecureStorage.setMockInitialValues({});
    // #31：会话恢复需要同意记录，mock 里补上（否则 Auth 不恢复会话）。
    SharedPreferences.setMockInitialValues({});
    seedPrivacyPreferences(consented: true);
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(jwtToken: 'jwt', openId: 'open', littleOpenId: '');
    final client = DioClient(storage);
    final started = Completer<RequestOptions>();
    final response = Completer<ResponseBody>();
    client.dio.httpClientAdapter = StubAdapter((request) {
      started.complete(request);
      return response.future;
    });
    final container = ProviderContainer(
      overrides: [dioClientProvider.overrideWithValue(client)],
    );
    addTearDown(() {
      container.dispose();
      client.close();
    });
    final subscription = container.listen(
      signHistoryPageProvider(1),
      (_, _) {},
    );
    final request = await started.future;
    subscription.close();
    await container.pump();
    expect(request.cancelToken?.isCancelled, isTrue);
    response.complete(
      jsonResponse({
        'code': 0,
        'data': {'records': []},
      }),
    );
  });

  test(
    'logout cancels an in-flight batch query and ignores its response',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      // #31：会话恢复需要同意记录，mock 里补上（否则 Auth 不恢复会话）。
      SharedPreferences.setMockInitialValues({});
      seedPrivacyPreferences(consented: true);
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'jwt',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      final started = Completer<RequestOptions>();
      final response = Completer<ResponseBody>();
      client.dio.httpClientAdapter = StubAdapter((request) {
        started.complete(request);
        return response.future;
      });
      final container = ProviderContainer(
        overrides: [dioClientProvider.overrideWithValue(client)],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      final provider = signBatchesProvider((activityId: 12, type: 1));
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      final request = await started.future;
      container.read(authProvider.notifier).invalidateSession('jwt');
      await container.pump();
      expect(request.cancelToken?.isCancelled, isTrue);
      response.complete(
        jsonResponse({
          'code': 0,
          'data': [
            {'name': '旧账号记录'},
          ],
        }),
      );
      await container.pump();
      expect(container.read(provider).asData, isNull);
    },
  );
}
