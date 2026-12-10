import 'dart:convert';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_qr.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/qr_sign_out_runner.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

import 'support/stub_adapter.dart';

class _Location implements SignInLocationSource {
  int calls = 0;
  Future<SignInLocation>? pending;
  @override
  Future<SignInLocation> current() async {
    calls++;
    return pending ?? SignInLocation.gcj02(29, 106);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const now = 1700000000000;
  late DioClient client;
  late ProviderContainer container;
  late _Location location;
  late List<String> paths;
  var mode = 1;
  var authorized = false;
  var missing = <String>[];
  var judge = 2;
  var score = -4;
  var checkCode = 0;
  late String scan;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = TokenStorage(FlutterSecureStorage());
    await storage.saveToken(
      jwtToken: 'token',
      openId: 'open',
      littleOpenId: '',
    );
    client = DioClient(storage);
    location = _Location();
    paths = [];
    mode = 1;
    authorized = false;
    missing = [];
    judge = 2;
    score = -4;
    checkCode = 0;
    scan = ActivityQrCipher().encrypt(
      jsonEncode({
        'type': 1,
        'activityId': 10,
        'signId': 20,
        'buttonType': 2,
        'currentTime': now,
        'refreshTime': 60,
      }),
    );
    client.dio.httpClientAdapter = StubAdapter((r) {
      paths.add(r.path);
      if (r.path == ApiEndpoints.signButtonsByActivity) {
        return jsonResponse({
          'code': 0,
          'data': {
            'id': 20,
            'buttonType': 2,
            'buttonStatus': 2,
            'handleStatus': 0,
            'buttonAuthorization': authorized,
          },
        });
      }
      if (r.path == ApiEndpoints.signNotInButtons) {
        if (checkCode != 0) {
          return jsonResponse({'code': checkCode, 'message': '特殊状态'});
        }
        return jsonResponse({
          'code': 0,
          'data': {
            'judgeSignOut': judge,
            'checkOutType': mode,
            'buttonList': missing,
            'expectedReduceScore': score,
          },
        });
      }
      if (r.path == ApiEndpoints.signAuthButtons) {
        expect(r.queryParameters['activityId'], 10);
        expect(r.queryParameters['signId'], 20);
        expect(r.queryParameters['checkOutType'], mode);
        return jsonResponse({
          'code': 0,
          'data': {'isAuthorization': authorized},
        });
      }
      expect(r.path, ApiEndpoints.signOutBefore);
      expect(r.data['type'], 2);
      expect(r.data['checkOutType'], 2);
      expect(r.data['latitude'], 29.0);
      expect(r.data['currentTime'], now);
      return jsonResponse({'code': 0, 'data': true});
    });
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
        signInLocationSourceProvider.overrideWithValue(location),
        qrSignOutRunnerProvider.overrideWith(
          (ref) => QrSignOutRunner(ref, nowMs: () => now),
        ),
      ],
    );
    await container.read(authProvider.future);
  });
  tearDown(() {
    container.dispose();
    client.close();
  });
  Future<QrSignOutResult> run({
    QrMissingConfirmation? confirmed,
    bool permission = true,
  }) => container
      .read(qrSignOutRunnerProvider)
      .begin(
        scan: scan,
        entry: ActivityQrEntry.scanner,
        timeDistanceMs: 0,
        isActive: () => true,
        confirmed: confirmed,
        requestLocationPermission: () async => permission,
      );

  test(
    'scan without required location opens evaluation with entry type 1',
    () async {
      final result = await run();
      expect(result.kind, QrSignOutKind.mayContinue);
      expect((result.activityId, result.signId), (10, 20));
      expect(result.initialEvaluationType, 1);
      expect(location.calls, 0);
      expect(paths, [
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
        ApiEndpoints.signAuthButtons,
      ]);
    },
  );
  test('missing signs require matching confirmation and changes require reconfirmation', () async {
    missing = ['第一场'];
    final first = await run();
    expect(first.kind, QrSignOutKind.confirm);
    expect(location.calls, 0);
    score = -5;
    final second = await run(confirmed: first.confirmation);
    expect(second.kind, QrSignOutKind.confirm);
    expect(second.confirmation!.score, -5);
    expect(
      (await run(confirmed: second.confirmation)).kind,
      QrSignOutKind.mayContinue,
    );
  });
  test(
    'location-required scan obtains consent and rechecks before preflight',
    () async {
      mode = 2;
      expect((await run(permission: false)).kind, QrSignOutKind.blocked);
      expect(location.calls, 0);
      paths.clear();
      final result = await run();
      expect(result.kind, QrSignOutKind.mayContinue);
      expect(result.initialEvaluationType, 2);
      expect(location.calls, 1);
      expect(paths, [
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
        ApiEndpoints.signAuthButtons,
        ApiEndpoints.signButtonsByActivity,
        ApiEndpoints.signNotInButtons,
        ApiEndpoints.signAuthButtons,
        ApiEndpoints.signOutBefore,
      ]);
    },
  );
  test('authorized branch bypasses missing and location; closed status stops early', () async {
    authorized = true;
    mode = 2;
    missing = ['第一场'];
    expect((await run()).kind, QrSignOutKind.mayContinue);
    expect(location.calls, 0);
    judge = 3;
    expect((await run()).kind, QrSignOutKind.blocked);
  });
  test(
    'unknown mode and special response do not perform location or preflight',
    () async {
      mode = 9;
      expect((await run()).kind, QrSignOutKind.blocked);
      checkCode = 106000;
      expect((await run()).kind, QrSignOutKind.blocked);
      expect(location.calls, 0);
      expect(paths, isNot(contains(ApiEndpoints.signOutBefore)));
    },
  );
  test(
    'page becoming inactive during location never sends preflight',
    () async {
      mode = 2;
      final pending = Completer<SignInLocation>();
      location.pending = pending.future;
      var active = true;
      final future = container
          .read(qrSignOutRunnerProvider)
          .begin(
            scan: scan,
            entry: ActivityQrEntry.scanner,
            timeDistanceMs: 0,
            isActive: () => active,
            requestLocationPermission: () async => true,
          );
      while (location.calls == 0) {
        await Future<void>.delayed(Duration.zero);
      }
      active = false;
      pending.complete(SignInLocation.gcj02(29, 106));
      expect((await future).kind, QrSignOutKind.blocked);
      expect(paths, isNot(contains(ApiEndpoints.signOutBefore)));
    },
  );
}
