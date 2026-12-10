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
import 'package:fingertip_pie/features/activity/data/models/sign_out_evaluation_rule.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_out_evaluation_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('preview queries with known ids and exposes a rejected request without retries', () async {
    FlutterSecureStorage.setMockInitialValues({});
    // #31：会话恢复需要同意记录，mock 里补上（否则 Auth 不恢复会话）。
    SharedPreferences.setMockInitialValues({});
    seedPrivacyPreferences(consented: true);
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(jwtToken: 'jwt', openId: 'open', littleOpenId: '');
    final client = DioClient(storage);
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((request) {
      calls++;
      if (request.path == ApiEndpoints.signActivityPartial) {
        expect(request.queryParameters, {'id': 1});
        return jsonResponse({'code': 0, 'data': {}});
      }
      expect(request.path, ApiEndpoints.evaluateRules);
      expect(request.queryParameters, {'activityId': 1, 'signId': 2});
      return jsonResponse({'code': 123, 'message': '参数不足'});
    });
    final container = ProviderContainer(
      overrides: [dioClientProvider.overrideWithValue(client)],
    );
    addTearDown(() {
      container.dispose();
      client.close();
    });
    final query = SignOutEvaluationRuleQuery.preview(activityId: 1, signId: 2);
    final provider = signOutEvaluationRulesProvider(query);
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await expectLater(container.read(provider.future), throwsA(anything));
    expect(calls, 2);
  });
  final query = SignOutEvaluationRuleQuery(
    activityId: 1,
    signId: 2,
    latitude: '',
    longitude: '',
    isEnrolled: 0,
    fileUrl: '',
    fileName: '',
    type: 1,
    isSignOuted: 0,
    checkOutType: 1,
  );
  test(
    'evaluation query uses the original session token and cancels after logout',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'other',
        openId: 'other',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      final started = Completer<RequestOptions>();
      final response = Completer<ResponseBody>();
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        calls++;
        started.complete(request);
        return response.future;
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
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final provider = signOutEvaluationRulesProvider(query);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await expectLater(container.read(provider.future), throwsA(anything));
      expect(calls, 0);
      await storage.saveToken(
        jwtToken: 'original',
        openId: 'original',
        littleOpenId: '',
      );
      container.invalidate(provider);
      final request = await started.future;
      expect(request.headers['Authorization'], 'Bearer original');
      container.read(authProvider.notifier).invalidateSession('original');
      await container.pump();
      expect(request.cancelToken?.isCancelled, isTrue);
      response.complete(
        jsonResponse({
          'code': 0,
          'data': [
            {'id': 1, 'itemName': '旧账号项目', 'type': 1},
          ],
        }),
      );
      await container.pump();
      expect(container.read(provider).asData, isNull);
    },
  );
  test('preparation reads partial fields first and preserves the explicit rule query', () async {
    FlutterSecureStorage.setMockInitialValues({});
    // #31：会话恢复需要同意记录，mock 里补上（否则 Auth 不恢复会话）。
    SharedPreferences.setMockInitialValues({});
    seedPrivacyPreferences(consented: true);
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(jwtToken: 'jwt', openId: 'open', littleOpenId: '');
    final client = DioClient(storage);
    final paths = <String>[];
    client.dio.httpClientAdapter = StubAdapter((request) {
      paths.add(request.path);
      expect(request.headers['Authorization'], 'Bearer jwt');
      if (request.path == ApiEndpoints.signActivityPartial) {
        expect(request.queryParameters, {'id': 1});
        return jsonResponse({
          'code': 0,
          'data': {
            'checkOutType': 9,
            'signOuted': 7,
            'ruleList': [
              {'enrolled': 8},
            ],
          },
        });
      }
      expect(request.path, ApiEndpoints.evaluateRules);
      expect(request.queryParameters, query.toQueryParameters());
      return jsonResponse({
        'code': 0,
        'data': [
          {'id': 57, 'itemName': '评价', 'type': 1},
        ],
      });
    });
    final container = ProviderContainer(
      overrides: [dioClientProvider.overrideWithValue(client)],
    );
    addTearDown(() {
      container.dispose();
      client.close();
    });
    final provider = signOutEvaluationRulesProvider(query);
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    final result = await container.read(provider.future);
    expect(paths, [
      ApiEndpoints.signActivityPartial,
      ApiEndpoints.evaluateRules,
    ]);
    expect(result.activityFields.fields['checkOutType'], 9);
    expect(result.rules.single.itemName, '评价');
    expect(() => result.activityFields.fields['x'] = 1, throwsUnsupportedError);
    final list = result.activityFields.fields['ruleList'] as List;
    expect(() => (list.first as Map)['enrolled'] = 0, throwsUnsupportedError);
  });
  test(
    'invalid partial data and failures do not trigger evaluation rules',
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
      var calls = 0;
      Object response = {'code': 0, 'data': []};
      client.dio.httpClientAdapter = StubAdapter((request) {
        calls++;
        expect(request.path, ApiEndpoints.signActivityPartial);
        return jsonResponse(response);
      });
      final container = ProviderContainer(
        overrides: [dioClientProvider.overrideWithValue(client)],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      final provider = signOutEvaluationRulesProvider(query);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      for (final body in [
        {'code': 0, 'data': []},
        {'code': 99, 'message': '失败'},
        {'code': 0},
      ]) {
        response = body;
        container.invalidate(provider);
        await expectLater(container.read(provider.future), throwsA(anything));
      }
      expect(calls, 3);
    },
  );
}
