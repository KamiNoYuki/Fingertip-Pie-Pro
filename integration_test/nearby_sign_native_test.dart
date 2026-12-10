import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/nearby_sign_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/nearby_sign_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';

import '../test/nearby_sign_page_test.dart' show TestLocation, StubNearby;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('NEARBY_TEST_PROJECT');
  testWidgets('nearby list adapts in native window and supports sign-in', (
    tester,
  ) async {
    final theme = ValueNotifier(ThemeMode.light);
    addTearDown(theme.dispose);
    SignOutEvaluationRouteContext? received;
    final router = GoRouter(
      initialLocation: '/profile/nearby-sign',
      routes: [
        GoRoute(
          path: '/profile/nearby-sign',
          builder: (_, _) => const NearbySignPage(),
        ),
        GoRoute(
          path: '/activity/:id/evaluation-preview',
          builder: (_, state) {
            received = state.extra as SignOutEvaluationRouteContext;
            return const Scaffold(body: Text('评价预览页面'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async => const PrivacyChoices(policy: true, location: true),
          ),
          androidLocationServiceProvider.overrideWith(
            (ref) => TestLocation(ref),
          ),
          nearbySignProvider.overrideWith(StubNearby.new),
        ],
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: theme,
          builder: (context, mode, _) => MaterialApp.router(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    await tester.tap(find.text('查找附近活动'));
    await tester.pumpAndSettle();
    expect(find.text('附近活动'), findsOneWidget);
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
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
      expect(result!.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      expect((jsonDecode(result.stdout as String) as Map)['count'], 66);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('评价并签退'));
    await tester.tap(find.text('评价并签退'));
    await tester.pumpAndSettle();
    expect(find.text('评价预览页面'), findsOneWidget);
    expect(received!.query.toQueryParameters(), {'activityId': 2, 'signId': 3});
    expect(received!.query.initialType, 2);
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('查找附近活动'));
    await tester.pumpAndSettle();
    final signIn = find.widgetWithText(TextButton, '定位签到');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认签到'));
    await tester.pumpAndSettle();
    expect(find.text('签到成功。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
