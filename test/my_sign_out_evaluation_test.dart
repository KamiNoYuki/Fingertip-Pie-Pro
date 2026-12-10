import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/auth_interceptor.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_sign_status.dart';
import 'package:fingertip_pie/features/activity/data/models/my_sign_out_evaluation.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_sign_status_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_out_evaluation_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_sign_status_section.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';

import 'support/stub_adapter.dart';

void main() {
  test(
    'read-only endpoint preserves the observed query and parses sample fields',
    () async {
      final dio = Dio();
      bool guard(String? token) => token == 'token';
      dio.httpClientAdapter = StubAdapter((r) {
        expect(r.path, ApiEndpoints.evaluateMine);
        expect(r.queryParameters, {'activityId': 10});
        expect(r.extra[AuthInterceptor.tokenGuardKey], same(guard));
        return jsonResponse({
          'code': 0,
          'data': {
            'createTime': '日期',
            'totalStar': '5.0',
            'starList': [
              {
                'itemId': 1,
                'itemName': '评分',
                'type': 1,
                'star': 5,
                'content': '',
              },
              {
                'itemId': 2,
                'itemName': '留言',
                'type': 2,
                'star': '',
                'content': '好',
              },
            ],
          },
        });
      });
      final result = await ActivityRepository(dio)
          .fetchMySignOutEvaluation(10, tokenGuard: guard);
      final value = (result as Success<MySignOutEvaluation?>).data!;
      expect(value.totalStar, '5.0');
      expect(value.items!.first.star, '5');
      expect(value.items!.last.content, '好');
      dio.close();
    },
  );
  test('null, error and malformed response remain distinct', () async {
    final dio = Dio();
    final repo = ActivityRepository(dio);
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({'code': 0, 'data': null}),
    );
    expect(
      (await repo.fetchMySignOutEvaluation(
        1,
        tokenGuard: (_) => true,
      ) as Success<MySignOutEvaluation?>).data,
      isNull,
    );
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({'code': 88, 'message': '失败'}),
    );
    expect(
      await repo.fetchMySignOutEvaluation(1, tokenGuard: (_) => true),
      isA<Failure>(),
    );
    dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({
        'code': 0,
        'data': {
          'starList': [1],
        },
      }),
    );
    expect(
      await repo.fetchMySignOutEvaluation(1, tokenGuard: (_) => true),
      isA<Failure>(),
    );
    dio.close();
  });
  testWidgets('completed sign-out opens the current account evaluation', (
    tester,
  ) async {
    const session = AuthSession(
      openId: 'open',
      littleOpenId: '',
      jwtToken: 'token',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild((_, _) async => session),
          activitySignButtonProvider('10').overrideWith(
            (_) async => const ActivitySignButton(
              id: 20,
              buttonType: 2,
              handleStatus: 1,
            ),
          ),
          mySignOutEvaluationProvider(10).overrideWith(
            (_) async => MySignOutEvaluation.fromJson({
              'totalStar': '5.0',
              'starList': [
                {'itemName': '组织', 'type': 1, 'star': 5},
                {'itemName': '意见', 'type': 2, 'content': '很好'},
              ],
            }),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(
            body: ActivitySignStatusSection(activityId: '10'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看我的评价'));
    await tester.pumpAndSettle();
    expect(find.text('总评分：5.0'), findsOneWidget);
    expect(find.text('5 星'), findsOneWidget);
    expect(find.text('很好'), findsOneWidget);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (var width = 1280.0; width >= 320; width -= 80) {
      tester.view.physicalSize = Size(width, 700);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(find.text('我的评价'), findsNothing);
  });

  testWidgets('account change closes the displayed evaluation', (tester) async {
    const session = AuthSession(
      openId: 'open',
      littleOpenId: '',
      jwtToken: 'token',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild((_, _) async => session),
          activitySignButtonProvider('10').overrideWith(
            (_) async => const ActivitySignButton(
              id: 20,
              buttonType: 2,
              handleStatus: 1,
            ),
          ),
          mySignOutEvaluationProvider(10).overrideWith(
            (_) async => MySignOutEvaluation.fromJson({'starList': []}),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ActivitySignStatusSection(activityId: '10')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ActivitySignStatusSection)),
    );
    await tester.tap(find.text('查看我的评价'));
    await tester.pumpAndSettle();
    expect(find.text('我的评价'), findsOneWidget);
    container.read(authProvider.notifier).invalidateSession('token');
    await tester.pumpAndSettle();
    expect(find.text('我的评价'), findsNothing);
  });
}
