import 'dart:async';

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
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_out_runner.dart';

import 'support/stub_adapter.dart';

class FakeLocation implements SignInLocationSource {
  FakeLocation(this.future);
  final Future<SignInLocation> future;
  @override
  Future<SignInLocation> current() => future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DioClient client;
  late ProviderContainer container;
  final point = SignInLocation.gcj02(29, 106);
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    client = DioClient(storage);
  });
  tearDown(() {
    container.dispose();
    client.close();
  });
  Future<void> init(Future<SignInLocation> location) async {
    container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'open',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
        signInLocationSourceProvider.overrideWithValue(FakeLocation(location)),
        directSignOutRunnerProvider.overrideWith(
          (ref) => DirectSignOutRunner(
            ref,
            locationTimeout: const Duration(milliseconds: 100),
          ),
        ),
      ],
    );
    await container.read(authProvider.future);
  }

  Map<String, Object> button({int id = 20, int status = 2, int handle = 0}) => {
    'id': id,
    'buttonType': 2,
    'buttonStatus': status,
    'handleStatus': handle,
  };
  Map<String, Object> check({
    int judge = 2,
    int type = 0,
    List<String> missing = const [],
    int score = 0,
  }) => {
    'judgeSignOut': judge,
    'checkOutType': type,
    'buttonList': missing,
    'expectedReduceScore': score,
  };
  test(
    'reads live state again after location and performs only pre-check',
    () async {
      final paths = <String>[];
      client.dio.httpClientAdapter = StubAdapter((r) {
        paths.add(r.path);
        expect(r.headers['Authorization'], 'Bearer token');
        if (r.path == ApiEndpoints.signButtonsByActivity) {
          return jsonResponse({'code': 0, 'data': button()});
        }
        if (r.path == ApiEndpoints.signNotInButtons) {
          return jsonResponse({'code': 0, 'data': check()});
        }
        expect(r.path, ApiEndpoints.signOutBefore);
        expect(r.data, {
          'activityId': 10,
          'signId': 20,
          'latitude': 29.0,
          'longitude': 106.0,
          'type': 2,
        });
        return jsonResponse({'code': 0, 'data': true});
      });
      await init(Future.value(point));
      final result = await container
          .read(directSignOutRunnerProvider)
          .begin(activityId: 10, isActive: () => true);
      expect(result.kind, DirectSignOutCheckKind.mayContinue);
      expect(paths, [
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
        ApiEndpoints.signOutBefore,
      ]);
    },
  );
  test(
    'missing sign requires confirmation of exact batch, names and score',
    () async {
      var locations = 0;
      var score = 4;
      var posts = 0;
      client.dio.httpClientAdapter = StubAdapter((r) {
        if (r.path == ApiEndpoints.signButtonsByActivity) {
          return jsonResponse({'code': 0, 'data': button()});
        }
        if (r.path == ApiEndpoints.signNotInButtons) {
          return jsonResponse({
            'code': 0,
            'data': check(missing: ['签到一'], score: score),
          });
        }
        posts++;
        return jsonResponse({'code': 0, 'data': false, 'message': '位置不符'});
      });
      final location = Completer<SignInLocation>();
      await init(
        location.future.then((p) {
          locations++;
          return p;
        }),
      );
      final runner = container.read(directSignOutRunnerProvider);
      final first = await runner.begin(activityId: 10, isActive: () => true);
      expect(first.kind, DirectSignOutCheckKind.needsConfirmation);
      expect(first.confirmation!.expectedReduceScore, 4);
      expect(locations, 0);
      final otherActivity = await runner.begin(
        activityId: 11,
        isActive: () => true,
        confirmedMissing: first.confirmation,
      );
      expect(otherActivity.kind, DirectSignOutCheckKind.needsConfirmation);
      score = 5;
      final second = await runner.begin(
        activityId: 10,
        isActive: () => true,
        confirmedMissing: first.confirmation,
      );
      expect(second.kind, DirectSignOutCheckKind.needsConfirmation);
      expect(second.confirmation!.expectedReduceScore, 5);
      location.complete(point);
      final third = await runner.begin(
        activityId: 10,
        isActive: () => true,
        confirmedMissing: second.confirmation,
      );
      expect(third.kind, DirectSignOutCheckKind.locationRejected);
      expect(third.message, '位置不符');
      expect(posts, 1);
    },
  );
  test(
    'handled, closed, scan-only, or incomplete checks never locate or post',
    () async {
      final cases = [
        check(judge: 1),
        check(judge: 3),
        check(type: 1),
        check(type: 2),
        {'judgeSignOut': 2, 'checkOutType': 0},
        {
          'judgeSignOut': 2,
          'checkOutType': 0,
          'buttonList': ['漏签'],
        },
      ];
      var mode = 0;
      var posts = 0;
      client.dio.httpClientAdapter = StubAdapter((r) {
        if (r.path == ApiEndpoints.signButtonsByActivity) {
          return jsonResponse({'code': 0, 'data': button()});
        }
        if (r.path == ApiEndpoints.signNotInButtons) {
          return jsonResponse({'code': 0, 'data': cases[mode]});
        }
        posts++;
        return jsonResponse({'code': 0});
      });
      await init(Future.value(point));
      for (mode = 0; mode < cases.length; mode++) {
        expect(
          (await container
                  .read(directSignOutRunnerProvider)
                  .begin(activityId: 10, isActive: () => true))
              .kind,
          DirectSignOutCheckKind.blocked,
        );
      }
      expect(posts, 0);
    },
  );
  test(
    'other integer judge values follow the original continuing branch',
    () async {
      var posts = 0;
      client.dio.httpClientAdapter = StubAdapter((r) {
        if (r.path == ApiEndpoints.signButtonsByActivity) {
          return jsonResponse({'code': 0, 'data': button()});
        }
        if (r.path == ApiEndpoints.signNotInButtons) {
          return jsonResponse({'code': 0, 'data': check(judge: 9)});
        }
        posts++;
        return jsonResponse({'code': 0, 'data': true});
      });
      await init(Future.value(point));
      final result = await container
          .read(directSignOutRunnerProvider)
          .begin(activityId: 10, isActive: () => true);
      expect(result.kind, DirectSignOutCheckKind.mayContinue);
      expect(posts, 1);
    },
  );
  test('authorized branch rechecks the button and status without location or writes', () async {
    var authorization = '0'; // JavaScript regards the nonempty string as true.
    var judge = 9;
    final paths = <String>[];
    client.dio.httpClientAdapter = StubAdapter((r) {
      paths.add(r.path);
      if (r.path == ApiEndpoints.signButtonsByActivity) {
        return jsonResponse({
          'code': 0,
          'data': {...button(), 'buttonAuthorization': authorization},
        });
      }
      expect(r.path, ApiEndpoints.signNotInButtons);
      return jsonResponse({
        'code': 0,
        'data': check(judge: judge, type: 1, missing: ['漏签']),
      });
    });
    await init(Future.value(point));
    final runner = container.read(directSignOutRunnerProvider);
    final first = await runner.authorizedPreview(
      activityId: 10,
      isActive: () => true,
    );
    expect(first.kind, DirectSignOutCheckKind.mayContinue);
    expect(first.signId, 20);
    expect(paths, [
      ApiEndpoints.signButtonsByActivity,
      ApiEndpoints.signNotInButtons,
    ]);
    judge = 3;
    expect(
      (await runner.authorizedPreview(
        activityId: 10,
        isActive: () => true,
      )).kind,
      DirectSignOutCheckKind.blocked,
    );
    authorization = '';
    final before = paths.length;
    expect(
      (await runner.authorizedPreview(
        activityId: 10,
        isActive: () => true,
      )).kind,
      DirectSignOutCheckKind.blocked,
    );
    expect(paths.length, before + 1);
  });
  test(
    'changed batch and changed missed records after location stop pre-check',
    () async {
      var read = 0;
      var changeBatch = true;
      var posts = 0;
      client.dio.httpClientAdapter = StubAdapter((r) {
        if (r.path == ApiEndpoints.signButtonsByActivity) {
          read++;
          return jsonResponse({
            'code': 0,
            'data': button(id: changeBatch && read > 1 ? 21 : 20),
          });
        }
        if (r.path == ApiEndpoints.signNotInButtons) {
          return jsonResponse({
            'code': 0,
            'data': check(missing: !changeBatch && read > 1 ? ['签到二'] : []),
          });
        }
        posts++;
        return jsonResponse({'code': 0});
      });
      await init(Future.value(point));
      final runner = container.read(directSignOutRunnerProvider);
      expect(
        (await runner.begin(activityId: 10, isActive: () => true)).kind,
        DirectSignOutCheckKind.blocked,
      );
      read = 0;
      changeBatch = false;
      final changed = await runner.begin(activityId: 10, isActive: () => true);
      expect(changed.kind, DirectSignOutCheckKind.needsConfirmation);
      expect(changed.confirmation!.names, ['签到二']);
      expect(posts, 0);
    },
  );
  test(
    'duplicate operations and leaving while locating do not send pre-check',
    () async {
      final location = Completer<SignInLocation>();
      var active = true;
      var posts = 0;
      client.dio.httpClientAdapter = StubAdapter((r) {
        if (r.path == ApiEndpoints.signButtonsByActivity) {
          return jsonResponse({'code': 0, 'data': button()});
        }
        if (r.path == ApiEndpoints.signNotInButtons) {
          return jsonResponse({'code': 0, 'data': check()});
        }
        posts++;
        return jsonResponse({'code': 0});
      });
      await init(location.future);
      final runner = container.read(directSignOutRunnerProvider);
      final first = runner.begin(activityId: 10, isActive: () => active);
      expect(
        (await runner.begin(activityId: 10, isActive: () => active)).kind,
        DirectSignOutCheckKind.blocked,
      );
      active = false;
      location.complete(point);
      expect((await first).kind, DirectSignOutCheckKind.blocked);
      expect(posts, 0);
    },
  );
  test('logout while pre-check is in flight discards its result', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    client.dio.httpClientAdapter = StubAdapter((r) {
      if (r.path == ApiEndpoints.signButtonsByActivity) {
        return jsonResponse({'code': 0, 'data': button()});
      }
      if (r.path == ApiEndpoints.signNotInButtons) {
        return jsonResponse({'code': 0, 'data': check()});
      }
      started.complete();
      return response.future;
    });
    await init(Future.value(point));
    final pending = container
        .read(directSignOutRunnerProvider)
        .begin(activityId: 10, isActive: () => true);
    await started.future;
    container.read(authProvider.notifier).invalidateSession('token');
    response.complete(jsonResponse({'code': 0, 'data': true}));
    expect((await pending).kind, DirectSignOutCheckKind.blocked);
  });
  test('location timeout does not dispatch a late pre-check', () async {
    final location = Completer<SignInLocation>();
    var posts = 0;
    client.dio.httpClientAdapter = StubAdapter((r) {
      if (r.path == ApiEndpoints.signButtonsByActivity) {
        return jsonResponse({'code': 0, 'data': button()});
      }
      if (r.path == ApiEndpoints.signNotInButtons) {
        return jsonResponse({'code': 0, 'data': check()});
      }
      posts++;
      return jsonResponse({'code': 0});
    });
    await init(location.future);
    final result = await container
        .read(directSignOutRunnerProvider)
        .begin(activityId: 10, isActive: () => true);
    expect(result.kind, DirectSignOutCheckKind.blocked);
    expect(result.message, '获取定位超时，请重试。');
    location.complete(point);
    await Future<void>.delayed(Duration.zero);
    expect(posts, 0);
  });
}
