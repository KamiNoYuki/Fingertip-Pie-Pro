import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/domain/activity_qr_cipher.dart';
import 'package:fingertip_pie/features/activity/domain/site_registration_qr.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/site_registration_page.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';

import '../test/support/stub_adapter.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('SITE_TEST_PROJECT');
  testWidgets(
    'site confirmation stays usable while the native window resizes',
    (tester) async {
      const session = AuthSession(
        openId: 'test',
        littleOpenId: '',
        jwtToken: 'token',
      );
      final client = DioClient(const TokenStorage(FlutterSecureStorage()));
      client.dio.interceptors.clear();
      client.dio.httpClientAdapter = StubAdapter((r) {
        if (r.path == ApiEndpoints.beforeSiteRegistration) {
          return jsonResponse({
            'code': 0,
            'data': {'isSiteRegistration': 1, 'siteOnRegistrationStatus': 1},
          });
        }
        if (r.path == ApiEndpoints.enrollType) {
          return jsonResponse({
            'code': 0,
            'data': {
              'plate': 2,
              'ruleVoList': [
                {'role': 2, 'type': 1},
              ],
            },
          });
        }
        if (r.path == ApiEndpoints.verifyEnroll) {
          return jsonResponse({
            'code': 0,
            'data': {'expectedScore': 1, 'expectedReduceScore': -2},
          });
        }
        fail('Native test must not submit a registration');
      });
      addTearDown(client.close);
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(client),
          authProvider.overrideWithBuild((_, _) async => session),
          currentUserProvider.overrideWithBuild(
            (_, _) async => const UserModel(openId: 'test', userId: 10),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      final qr = SiteRegistrationQr.decode(
        ActivityQrCipher().encrypt(jsonEncode({'type': 2, 'activityId': 10})),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: SiteRegistrationPage(
              context: SiteRegistrationContext(qr, session),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('确认现场报名'), findsOneWidget);
      if (Platform.isWindows) {
        expect(project, isNotEmpty);
        final result = await tester.runAsync(
          () => Process.run('powershell.exe', [
            '-NoProfile',
            '-File',
            '$project/tool/test_native_window.ps1',
            '-ProcessId',
            '$pid',
            '-Continuous',
          ]),
        );
        expect(
          result!.exitCode,
          0,
          reason: '${result.stdout}\n${result.stderr}',
        );
        expect((jsonDecode(result.stdout as String) as Map)['count'], 66);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
    },
  );
}
