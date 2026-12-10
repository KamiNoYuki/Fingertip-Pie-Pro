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
  int reads = 0;
  @override
  Future<List<SignBatch>> batches(
    Object activityId,
    int type, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    reads++;
    return [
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
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android pending query retains guard in light and dark layouts', (
    tester,
  ) async {
    final history = _History();
    final theme = ValueNotifier(ThemeMode.light);
    addTearDown(theme.dispose);
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWithBuild(
          (_, _) async => const AuthSession(
            openId: 'test',
            littleOpenId: '',
            jwtToken: 'token',
          ),
        ),
        activitySignInProvider.overrideWith(_PendingController.new),
        signHistoryRepositoryProvider.overrideWithValue(history),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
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
    );
    await tester.pumpAndSettle();
    expect(find.text('签到结果待确认'), findsOneWidget);
    await tester.tap(find.text('查询签到记录'));
    await tester.pumpAndSettle();
    expect(find.text('查询到相同编号的已签到记录，本次提交结果仍需核实。'), findsOneWidget);
    expect(history.reads, 1);
    expect(
      container.read(activitySignInProvider)[('test', 1, 2)],
      SignInResultKind.uncertain,
    );
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(find.text('查询签到记录'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
