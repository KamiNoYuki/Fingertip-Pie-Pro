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
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('detail sign queries reject a different stored session token', () async {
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
      final data = switch (request.path) {
        ApiEndpoints.signButtonsByActivity => <String, Object>{
          'buttonType': 1,
        },
        ApiEndpoints.signMissButtons => <String, Object>{
          'buttonList': <Object>[],
        },
        _ => <String, Object>{'judgeSignOut': 3, 'buttonList': <Object>[]},
      };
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
      ],
    );
    addTearDown(() {
      container.dispose();
      client.close();
    });
    await container.read(authProvider.future);
    final button = container.listen(
      activitySignButtonProvider('123'),
      (_, _) {},
    );
    final records = container.listen(
      activitySignRecordsProvider('123'),
      (_, _) {},
    );
    final check = container.listen(
      activitySignOutCheckProvider('123'),
      (_, _) {},
    );
    addTearDown(() {
      button.close();
      records.close();
      check.close();
    });
    await expectLater(
      container.read(activitySignButtonProvider('123').future),
      throwsA(anything),
    );
    await expectLater(
      container.read(activitySignRecordsProvider('123').future),
      throwsA(anything),
    );
    await expectLater(
      container.read(activitySignOutCheckProvider('123').future),
      throwsA(anything),
    );
    expect(requests, 0);
    await storage.saveToken(
      jwtToken: 'original',
      openId: 'original',
      littleOpenId: '',
    );
    container.invalidate(activitySignButtonProvider('123'));
    container.invalidate(activitySignRecordsProvider('123'));
    container.invalidate(activitySignOutCheckProvider('123'));
    await container.read(activitySignButtonProvider('123').future);
    await container.read(activitySignRecordsProvider('123').future);
    await container.read(activitySignOutCheckProvider('123').future);
    expect(requests, 3);
  });
  test('closing the sign-out check cancels the in-flight request and a later check reads again', () async {
    FlutterSecureStorage.setMockInitialValues({});
    // #31：会话恢复需要同意记录，mock 里补上（否则 Auth 不恢复会话）。
    SharedPreferences.setMockInitialValues({});
    seedPrivacyPreferences(consented: true);
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(jwtToken: 'jwt', openId: 'open', littleOpenId: '');
    final client = DioClient(storage);
    final started = Completer<RequestOptions>();
    final firstResponse = Completer<ResponseBody>();
    var count = 0;
    client.dio.httpClientAdapter = StubAdapter((request) {
      count++;
      if (count == 1) {
        started.complete(request);
        return firstResponse.future;
      }
      return jsonResponse({
        'code': 0,
        'data': {'judgeSignOut': 3, 'buttonList': []},
      });
    });
    final container = ProviderContainer(
      overrides: [dioClientProvider.overrideWithValue(client)],
    );
    addTearDown(() {
      container.dispose();
      client.close();
    });
    final provider = activitySignOutCheckProvider('123');
    final subscription = container.listen(provider, (_, _) {});
    final request = await started.future;
    subscription.close();
    await container.pump();
    expect(request.cancelToken?.isCancelled, isTrue);
    firstResponse.complete(
      jsonResponse({
        'code': 0,
        'data': {'judgeSignOut': 1, 'buttonList': []},
      }),
    );
    final second = container.listen(provider, (_, _) {});
    addTearDown(second.close);
    final value = await container.read(provider.future);
    expect(value.judgeSignOut, 3);
    expect(count, 2);
  });
}
