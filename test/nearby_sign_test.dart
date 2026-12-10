import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/models/nearby_sign_activity.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_in_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/nearby_sign_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

import 'support/stub_adapter.dart';

class FakeLocation implements SignInLocationSource {
  FakeLocation(this.value);
  final Future<SignInLocation> value;
  @override
  Future<SignInLocation> current() => value;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DioClient client;
  late ProviderContainer c;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    client = DioClient(storage);
    c = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'open',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
        signInLocationSourceProvider.overrideWithValue(
          FakeLocation(Future.value(SignInLocation.gcj02(29, 106))),
        ),
      ],
    );
    c.listen(nearbySignProvider, (_, _) {});
    await c.read(authProvider.future);
  });
  tearDown(() {
    c.dispose();
    client.close();
  });
  test(
    'location query preserves endpoint fields and rejects malformed results',
    () async {
      client.dio.httpClientAdapter = StubAdapter((r) {
        expect(r.path, ApiEndpoints.signActivities);
        expect(r.data, {'latitude': 29.0, 'longitude': 106.0});
        expect(r.headers['Authorization'], 'Bearer token');
        return jsonResponse({
          'code': 0,
          'data': [
            {'id': 1, 'signId': 2, 'buttonType': 1, 'name': '活动'},
          ],
        });
      });
      final result = await ActivityRepository(client.dio)
          .fetchNearbySignActivities(
            SignInLocation.gcj02(29, 106),
            tokenGuard: (token) => token == 'token',
          );
      expect(
        (result as Success<List<NearbySignActivity>>).data.single.signId,
        2,
      );
      client.dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': [
            {'id': 1},
          ],
        }),
      );
      expect(
        await ActivityRepository(client.dio).fetchNearbySignActivities(
          SignInLocation.gcj02(29, 106),
          tokenGuard: (_) => true,
        ),
        isA<Failure>(),
      );
    },
  );
  test(
    'selection re-reads nearby results and uses radar submission exactly once',
    () async {
      final paths = <String>[];
      client.dio.httpClientAdapter = StubAdapter((r) {
        paths.add(r.path);
        if (r.path == ApiEndpoints.signActivities) {
          return jsonResponse({
            'code': 0,
            'data': [
              {'id': 1, 'signId': 2, 'buttonType': 1, 'name': '活动'},
            ],
          });
        }
        expect(r.path, ApiEndpoints.signInSave);
        expect(r.data, {
          'activityId': 1,
          'signId': 2,
          'type': 2,
          'latitude': 29.0,
          'longitude': 106.0,
        });
        return jsonResponse({'code': 0, 'data': {}});
      });
      final runner = c.read(nearbySignProvider.notifier);
      await runner.search(isActive: () => true);
      final item = c.read(nearbySignProvider)!.requireValue.single;
      final result = await runner.search(isActive: () => true, selected: item);
      expect(result!.kind, SignInResultKind.succeeded);
      expect(paths, [
        ApiEndpoints.signActivities,
        ApiEndpoints.signActivities,
        ApiEndpoints.signInSave,
      ]);
      expect(
        c.read(activitySignInProvider)[('open', 1, 2)],
        SignInResultKind.succeeded,
      );
      expect(c.read(nearbySignProvider), isNull);
    },
  );
  test('stale or duplicate item does not submit', () async {
    var reads = 0, writes = 0;
    client.dio.httpClientAdapter = StubAdapter((r) {
      if (r.path == ApiEndpoints.signActivities) {
        reads++;
        return jsonResponse({
          'code': 0,
          'data': reads == 1
              ? [
                  {'id': 1, 'signId': 2, 'buttonType': 1},
                ]
              : [
                  {'id': 1, 'signId': 2, 'buttonType': 1},
                  {'id': 1, 'signId': 2, 'buttonType': 1},
                ],
        });
      }
      writes++;
      return jsonResponse({'code': 0});
    });
    final runner = c.read(nearbySignProvider.notifier);
    await runner.search(isActive: () => true);
    final item = c.read(nearbySignProvider)!.requireValue.single;
    expect(
      (await runner.search(isActive: () => true, selected: item))!.kind,
      SignInResultKind.blocked,
    );
    expect(writes, 0);
  });
  test('clear while a query is in flight discards late results', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    client.dio.httpClientAdapter = StubAdapter((_) {
      started.complete();
      return response.future;
    });
    final runner = c.read(nearbySignProvider.notifier);
    final task = runner.search(isActive: () => true);
    await started.future;
    runner.clear();
    response.complete(
      jsonResponse({
        'code': 0,
        'data': [
          {'id': 1, 'signId': 2, 'buttonType': 1},
        ],
      }),
    );
    await task;
    expect(c.read(nearbySignProvider), isNull);
  });
  test(
    'empty and business failure are distinct and retry is explicit',
    () async {
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((_) {
        calls++;
        return jsonResponse(
          calls == 1
              ? {'code': 0, 'data': []}
              : {'code': 100, 'message': '查询失败'},
        );
      });
      final runner = c.read(nearbySignProvider.notifier);
      await runner.search(isActive: () => true);
      expect(c.read(nearbySignProvider)!.requireValue, isEmpty);
      await runner.search(isActive: () => true);
      expect(c.read(nearbySignProvider)!.hasError, isTrue);
      expect(calls, 2);
    },
  );
  test('a sign-out item cannot be submitted as sign-in', () async {
    var writes = 0;
    client.dio.httpClientAdapter = StubAdapter((r) {
      if (r.path == ApiEndpoints.signActivities) {
        return jsonResponse({
          'code': 0,
          'data': [
            {'id': 1, 'signId': 2, 'buttonType': 2},
          ],
        });
      }
      writes++;
      return jsonResponse({'code': 0});
    });
    final runner = c.read(nearbySignProvider.notifier);
    await runner.search(isActive: () => true);
    final selected = c.read(nearbySignProvider)!.requireValue.single;
    expect(
      (await runner.search(isActive: () => true, selected: selected))!.kind,
      SignInResultKind.blocked,
    );
    expect(writes, 0);
  });
  test('duplicate requests are blocked until the first finishes', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    var calls = 0;
    client.dio.httpClientAdapter = StubAdapter((_) {
      calls++;
      started.complete();
      return response.future;
    });
    final runner = c.read(nearbySignProvider.notifier);
    final first = runner.search(isActive: () => true);
    await started.future;
    expect(
      (await runner.search(isActive: () => true))!.kind,
      SignInResultKind.blocked,
    );
    response.complete(jsonResponse({'code': 0, 'data': []}));
    await first;
    expect(calls, 1);
  });
  test('an uncertain radar submission remains guarded against retry', () async {
    var writes = 0;
    client.dio.httpClientAdapter = StubAdapter((r) {
      if (r.path == ApiEndpoints.signActivities) {
        return jsonResponse({
          'code': 0,
          'data': [
            {'id': 1, 'signId': 2, 'buttonType': 1},
          ],
        });
      }
      writes++;
      throw DioException(
        requestOptions: r,
        type: DioExceptionType.receiveTimeout,
      );
    });
    final runner = c.read(nearbySignProvider.notifier);
    await runner.search(isActive: () => true);
    final selected = c.read(nearbySignProvider)!.requireValue.single;
    final result = await runner.search(
      isActive: () => true,
      selected: selected,
    );
    expect(result!.kind, SignInResultKind.uncertain);
    expect(
      c.read(activitySignInProvider)[('open', 1, 2)],
      SignInResultKind.uncertain,
    );
    expect(
      (await runner.search(isActive: () => true, selected: selected))!.kind,
      SignInResultKind.blocked,
    );
    expect(writes, 1);
  });
}
