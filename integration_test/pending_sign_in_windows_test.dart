import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/data/repositories/sign_history_repository.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_in_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_history_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/pending_sign_in_section.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

class _PendingController extends ActivitySignInController {
  @override
  Map<(String, int, int), SignInResultKind> build() => {
    ('test', 1, 2): SignInResultKind.uncertain,
  };
}

class _History extends SignHistoryRepository {
  _History() : super(Dio());
  @override
  Future<List<SignBatch>> batches(
    Object activityId,
    int type, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async => [
    const SignBatch(
      id: 2,
      signStatus: 1,
      name: '',
      beginTime: '',
      endTime: '',
      statusName: '',
    ),
  ];
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const project = String.fromEnvironment('PENDING_SIGN_PROJECT');
  testWidgets('pending sign-in supports query and native window resize', (
    tester,
  ) async {
    expect(project, isNotEmpty);
    final root = GlobalKey();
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
          activitySignInProvider.overrideWith(_PendingController.new),
          signHistoryRepositoryProvider.overrideWithValue(_History()),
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
            home: RepaintBoundary(
              key: root,
              child: const Scaffold(
                body: SafeArea(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: PendingSignInSection(activityId: '1'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<Map<String, dynamic>> resize({
      int? width,
      bool continuous = false,
    }) async {
      final result = await tester.runAsync(
        () => Process.run('powershell.exe', [
          '-NoProfile',
          '-File',
          '$project/tool/test_native_window.ps1',
          '-ProcessId',
          '$pid',
          if (continuous) '-Continuous',
          if (width != null) ...['-Width', '$width'],
        ]),
      );
      expect(result, isNotNull);
      expect(result!.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      return jsonDecode(result.stdout as String) as Map<String, dynamic>;
    }

    Future<void> capture(String name) async {
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await File('$project/build/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    }

    await resize(width: 390);
    expect(find.text('签到结果待确认'), findsOneWidget);
    await tester.tap(find.text('查询签到记录'));
    await tester.pumpAndSettle();
    expect(find.text('查询到相同编号的已签到记录，本次提交结果仍需核实。'), findsOneWidget);
    await capture('pending-sign-in-light');
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    final result = await resize(continuous: true);
    expect(result['count'], 66);
    await resize(width: 1280);
    await capture('pending-sign-in-dark');
  });
}
