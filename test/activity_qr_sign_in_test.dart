import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_qr.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_in_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

import 'support/stub_adapter.dart';

ActivitySignQr qr({
  Object? hide,
  int button = 1,
  ActivityQrFreshness freshness = ActivityQrFreshness.notExpired,
}) => ActivitySignQr(
  activityId: '123',
  signId: '456',
  buttonType: button,
  freshness: freshness,
  payload: {
    'activityId': '123',
    'signId': '456',
    'buttonType': button,
    'type': 1,
    'isHide': hide,
    'latitude': 99,
    'longitude': 88,
    'currentTime': 1000,
    'refreshTime': 30,
    'extra': null,
  },
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'ordinary scan uses type 1 and never trusts coordinates embedded in QR',
    () {
      final request = QrSignInRequest(
        qr: qr(hide: 0),
        requiresLocation: false,
      ).toJson();
      expect(request['type'], 1);
      expect(request['activityId'], 123);
      expect(request['signId'], 456);
      expect(request['buttonType'], 1);
      expect(request['currentTime'], 1000);
      expect(request.containsKey('extra'), isTrue);
      expect(request.containsKey('latitude'), isFalse);
      expect(request.containsKey('longitude'), isFalse);
    },
  );
  test('location-required scans use type 3 with verified location only', () {
    expect(
      () => QrSignInRequest(qr: qr(hide: ' 2 '), requiresLocation: true),
      throwsArgumentError,
    );
    final request = QrSignInRequest(
      qr: qr(hide: ' 2 '),
      requiresLocation: true,
      location: SignInLocation.gcj02(29, 106),
    ).toJson();
    expect(request['type'], 3);
    expect(request['latitude'], 29.0);
    expect(request['longitude'], 106.0);
    expect(
      () => QrSignInRequest(qr: qr(button: 2), requiresLocation: false),
      throwsArgumentError,
    );
    expect(
      () => QrSignInRequest(
        qr: qr(freshness: ActivityQrFreshness.expired),
        requiresLocation: false,
      ),
      throwsArgumentError,
    );
    expect(
      () => QrSignInRequest(
        qr: qr(freshness: ActivityQrFreshness.unverified),
        requiresLocation: false,
      ),
      throwsArgumentError,
    );
  });
  test(
    'scan submission shares authentication and in-process anti-duplicate guard',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = TokenStorage(FlutterSecureStorage());
      await storage.saveToken(
        jwtToken: 'token',
        openId: 'open',
        littleOpenId: '',
      );
      final client = DioClient(storage);
      var calls = 0;
      client.dio.httpClientAdapter = StubAdapter((options) {
        calls++;
        expect(options.path, ApiEndpoints.signInSave);
        expect(options.headers['Authorization'], 'Bearer token');
        expect((options.data as Map)['type'], 1);
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      });
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        client.close();
      });
      await container.read(authProvider.future);
      final runner = container.read(activitySignInProvider.notifier);
      final request = QrSignInRequest(qr: qr(hide: 0), requiresLocation: false);
      expect((await runner.submit(request)).kind, SignInResultKind.blocked);
      expect(calls, 0);
      expect(
        (await runner.submit(request, canSend: () => true)).kind,
        SignInResultKind.uncertain,
      );
      expect(
        (await runner.submit(request, canSend: () => true)).kind,
        SignInResultKind.blocked,
      );
      expect(calls, 1);
    },
  );
}
