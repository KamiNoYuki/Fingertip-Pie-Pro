import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/router/route_names.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/profile_scores.dart';
import 'package:fingertip_pie/features/profile/data/repositories/profile_scores_repository.dart';
import 'package:fingertip_pie/features/profile/presentation/pages/profile_score_page.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/profile_scores_provider.dart';
import 'package:fingertip_pie/features/profile/presentation/widgets/profile_scores_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/stub_adapter.dart';

class _SignedIn extends Auth {
  @override
  Future<AuthSession?> build() async => const AuthSession(
    openId: 'fixture',
    littleOpenId: '',
    jwtToken: 'fixture',
  );
}

const _boardPaths = {
  ScoreBoard.perfection: (
    ApiEndpoints.scoresPerfectionSummary,
    ApiEndpoints.scoresPerfectionDetail,
    'perfectionIntegralId',
  ),
  ScoreBoard.career: (
    ApiEndpoints.scoresCareerSummary,
    ApiEndpoints.scoresCareerDetail,
    'createIntegralId',
  ),
  ScoreBoard.classroom: (
    ApiEndpoints.scoresClassroomSummary,
    ApiEndpoints.scoresClassroomDetail,
    'courseIntegralId',
  ),
};

void main() {
  late Dio dio;
  late ProfileScoresRepository repository;
  late List<RequestOptions> requests;
  late bool failFirstPage;
  late bool locked;

  setUp(() {
    requests = [];
    failFirstPage = false;
    locked = false;
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    repository = ProfileScoresRepository(dio);
    dio.httpClientAdapter = StubAdapter((request) {
      requests.add(request);
      final endpoint = request.path;
      if (endpoint == ApiEndpoints.scoresOverview) {
        return _ok({
          'perfectionTotal': 21,
          'createTotal': 6,
          'courseTotal': 0,
          'perfectionVo': {'isFilling': 1},
          'createVo': {'isFilling': 0},
        });
      }
      if (endpoint == ApiEndpoints.questionnaireStatus) {
        return _ok({'isFilling': locked ? 0 : 1});
      }
      if (endpoint == ApiEndpoints.scoresFitness) {
        return _ok({
          'list': [
            {
              'year': '2025',
              'statusName': '未测试',
              'totalScore': '',
              'scoreList': [
                {'testItemName': '肺活量', 'testItemValue': ''},
              ],
            },
            {
              'year': '2026',
              'totalScore': '82.5',
              'totalLevel': '良好',
              'scoreList': [
                {
                  'testItemName': '身高',
                  'testItemValue': '172.0',
                  'testItemUnit': 'cm',
                },
                {
                  'testItemName': '肺活量',
                  'testItemValue': '3800',
                  'testItemUnit': 'ml',
                  'testItemScore': '82',
                  'testItemLevel': '良好',
                },
              ],
            },
          ],
        });
      }
      for (final (summary, details, idField) in _boardPaths.values) {
        if (endpoint == summary) {
          return _ok({
            'id': 71,
            'total': 21,
            'list': [
              {
                'id': 999,
                'name': '志愿者服务活动',
                'type': 'volunteer_service',
                'value': 20,
              },
              {
                'id': 998,
                'name': '校园社团活动',
                'type': 'club_activities',
                'value': 1,
              },
            ],
          });
        }
        if (endpoint != details) continue;
        final body = request.data as Map;
        expect(request.method, 'POST');
        expect(body[idField], '71');
        expect(body['size'], 10);
        if (failFirstPage) {
          failFirstPage = false;
          return jsonResponse({'code': 500, 'message': '服务器忙'});
        }
        final record = {
          'id': 1,
          'name': '校园志愿服务记录',
          'roleName': '志愿者',
          'score': 2,
          'beginTime': '2026-11-21 10:00:00',
        };
        return switch (body['type']) {
          'club_activities' => _ok({'total': 0, 'records': []}),
          'volunteer_service' => _ok({
            'total': 1,
            'records': [record],
          }),
          _ => _ok({
            'total': 11,
            'records': body['current'] == 1
                ? [
                    record,
                    for (var i = 2; i <= 10; i++)
                      {...record, 'id': i, 'name': '积分条目 $i'},
                  ]
                : [
                    {
                      'id': 11,
                      'name': '补录记录',
                      'score': -1,
                      'source': 2,
                      'scoreTime': '2026-10-24 10:00:00',
                    },
                  ],
          }),
        };
      }
      throw StateError('Unexpected path: ${request.path}');
    });
  });
  tearDown(() => dio.close(force: true));

  Future<void> pumpPage(
    WidgetTester tester, {
    ScoreBoard? board,
    ThemeMode mode = ThemeMode.light,
  }) async {
    final router = GoRouter(
      initialLocation: board == null
          ? RouteNames.profile
          : RouteNames.profileScore(board.slug),
      routes: [
        GoRoute(
          path: RouteNames.profile,
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(child: ProfileScoresSection()),
          ),
          routes: [
            GoRoute(
              path: '${RouteNames.profileScoreSegment}/:board',
              builder: (_, state) => ProfileScorePage(
                board: ScoreBoard.fromSlug(state.pathParameters['board'])!,
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_SignedIn.new),
          profileScoresRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('board routes pass documented plates, IDs, and type values to read-only queries', () async {
    final request = (cancel: CancelToken(), guard: (String? _) => true);
    final overview = await repository.overview(request);
    expect(overview.scoreFor(ScoreBoard.perfection), 21);
    expect(overview.scoreFor(ScoreBoard.career), isNull);
    expect(overview.isLocked(ScoreBoard.career), isTrue);
    expect(overview.scoreFor(ScoreBoard.classroom), 0);
    for (final board in _boardPaths.keys) {
      expect(await repository.isUnlocked(board, request), isTrue);
      expect(requests.last.queryParameters, {'plate': board.plate});
      final summary = await repository.summary(board, request);
      expect(summary.groups.first.value, 20);
      final page = await repository.points(
        board,
        id: summary.id!,
        type: 'volunteer_service',
        page: 1,
        request: request,
      );
      expect((requests.last.data as Map)['plate'], board.plate.toString());
      expect((requests.last.data as Map)['type'], 'volunteer_service');
      expect(page.records.single.score, 2);
    }
    final all = await repository.points(
      ScoreBoard.perfection,
      id: '71',
      type: '',
      page: 2,
      request: request,
    );
    expect(all.records.single.score, -1);
    expect(all.records.single.date, DateTime(2026, 10, 24, 10));
    expect(all.hasMore(2), isFalse);
    final years = await repository.fitness(request);
    expect(years.map((year) => year.year), ['2026', '2025']);
    expect(years.first.score, 82.5);
    expect(years.last.hasResults, isFalse);
  });

  test(
    'invalid and business responses remain distinguishable from zero points',
    () async {
      final request = (cancel: CancelToken(), guard: (String? _) => true);
      dio.httpClientAdapter = StubAdapter((_) => _ok({'list': 'invalid'}));
      await expectLater(
        repository.fitness(request),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('格式'),
          ),
        ),
      );
      dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 57, 'message': '读分失败'}),
      );
      await expectLater(
        repository.overview(request),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 57)),
      );
    },
  );

  testWidgets(
    'overview and all score pages are navigable, including fitness year selection',
    (tester) async {
      await pumpPage(tester);
      for (final board in ScoreBoard.values) {
        await tester.tap(find.text(board.title));
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScorePage), findsOneWidget);
        if (board == ScoreBoard.fitness) {
          expect(find.text('172.0 cm'), findsOneWidget);
          await tester.tap(find.byTooltip('测试年度'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('2025 年').last);
          await tester.pumpAndSettle();
          expect(find.text('本年度暂无体测成绩'), findsOneWidget);
          expect(find.text('未测试'), findsAtLeastNWidgets(1));
        } else {
          expect(find.text('累计积分'), findsOneWidget);
        }
        await tester.tap(find.byTooltip('返回我的'));
        await tester.pumpAndSettle();
        expect(find.text('积分与体测'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'all records merge category labels, filter, paginate and refresh',
    (tester) async {
      await pumpPage(tester, board: ScoreBoard.perfection);
      expect(find.text('志愿者服务活动 · 志愿者'), findsOneWidget);
      expect(find.text('11 条积分记录'), findsOneWidget);
      await tester.tap(find.text('校园社团活动'));
      await tester.pumpAndSettle();
      expect(find.text('暂无积分记录'), findsOneWidget);
      expect(find.text('11 条积分记录'), findsOneWidget);
      await tester.tap(find.text('全部'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('加载更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('加载更多'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('补录记录'));
      await tester.pumpAndSettle();
      expect(find.text('-1'), findsOneWidget);
      expect(find.text('加载更多'), findsNothing);
      final overviewReads = requests
          .where((r) => r.path == ApiEndpoints.scoresPerfectionSummary)
          .length;
      final list = tester.widget<ListView>(find.byType(ListView).first);
      expect(list.physics, isA<AlwaysScrollableScrollPhysics>());
      await tester.drag(find.byType(ListView).first, const Offset(0, 1600));
      await tester.pumpAndSettle();
      if (requests
              .where((r) => r.path == ApiEndpoints.scoresPerfectionSummary)
              .length ==
          overviewReads) {
        await tester.drag(find.byType(ListView).first, const Offset(0, 240));
        await tester.pumpAndSettle();
      }
      expect(
        requests
            .where((r) => r.path == ApiEndpoints.scoresPerfectionSummary)
            .length,
        greaterThan(overviewReads),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('record request failure is retryable', (tester) async {
    failFirstPage = true;
    await pumpPage(tester, board: ScoreBoard.perfection);
    expect(find.text('服务器忙'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('服务器忙'), findsNothing);
    expect(find.text('校园志愿服务记录'), findsOneWidget);
  });

  testWidgets('unfilled questionnaire prevents requesting protected values', (
    tester,
  ) async {
    locked = true;
    await pumpPage(tester, board: ScoreBoard.fitness);
    expect(find.text('完成问卷后可查看'), findsOneWidget);
    expect(
      requests.where((request) => request.path == ApiEndpoints.scoresFitness),
      isEmpty,
    );
    expect(
      requests
          .where(
            (request) => request.path == ApiEndpoints.questionnaireStatus,
          )
          .single
          .queryParameters,
      {'plate': 4},
    );
  });

  for (final mode in ThemeMode.values.where(
    (mode) => mode != ThemeMode.system,
  )) {
    for (final board in [null, ScoreBoard.perfection, ScoreBoard.fitness]) {
      testWidgets(
        '${board?.slug ?? 'overview'} reflows continuously in ${mode.name}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpPage(tester, board: board, mode: mode);
          for (final width in [
            for (var w = 320; w <= 1280; w += 24) w,
            360,
            428,
            680,
            900,
          ]) {
            tester.view.physicalSize = Size(width.toDouble(), 750);
            await tester.pump();
            expect(tester.takeException(), isNull, reason: 'width $width');
          }
        },
      );
    }
  }
}

ResponseBody _ok(Object data) => jsonResponse({'code': 0, 'data': data});
