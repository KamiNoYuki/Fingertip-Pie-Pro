import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/direct_sign_in_runner.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_sign_status_section.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';

class _Location extends AndroidLocationService {
  _Location(super.ref);
  @override
  bool get supported => true;
  @override
  Future<AndroidLocationStatus> status() async =>
      const AndroidLocationStatus(fine: true, coarse: true, enabled: true);
  @override
  Future<void> cancel() async {}
}

class _Runner extends DirectSignInRunner {
  _Runner(super.ref);
  @override
  Future<SignInResult> begin({
    required int activityId,
    required bool Function() isActive,
  }) async => SignInResult(
    SignInResultKind.succeeded,
    missingNames: List.generate(12, (i) => '第${i + 1}次签到需要检查'),
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('STATUS_TEST_PROJECT');
  testWidgets('missing-sign feedback remains readable in native window', (
    tester,
  ) async {
    final theme = ValueNotifier(ThemeMode.light);
    addTearDown(theme.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'test',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async => const PrivacyChoices(policy: true, location: true),
          ),
          androidLocationServiceProvider.overrideWith((ref) => _Location(ref)),
          directSignInRunnerProvider.overrideWith((ref) => _Runner(ref)),
          activitySignButtonProvider('1').overrideWith(
            (ref) async => const ActivitySignButton(
              id: 2,
              name: '签到',
              buttonType: 1,
              buttonStatus: 2,
              isHide: 0,
            ),
          ),
        ],
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: theme,
          builder: (context, mode, _) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: ActivitySignStatusSection(activityId: '1'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ActivitySignStatusSection)),
    );
    await container.read(authProvider.future);
    await container.read(privacyChoicesProvider.future);
    await tester.tap(find.text('定位签到'));
    await tester.pumpAndSettle();
    expect(find.text('签到成功'), findsOneWidget);
    expect(find.textContaining('第12次签到需要检查'), findsOneWidget);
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
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('知道了'), findsOneWidget);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    expect(find.text('签到成功'), findsNothing);
  });
}
