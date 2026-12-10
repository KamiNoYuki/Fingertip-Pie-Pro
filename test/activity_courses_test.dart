import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_detail_requests.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/stub_adapter.dart';

void main() {
  final fixture = jsonDecode(
    File('test/fixtures/activity_with_courses.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  late Dio dio;
  late ActivityRepository repository;
  late Map<String, dynamic> response;

  setUp(() {
    response = jsonDecode(jsonEncode(fixture)) as Map<String, dynamic>;
    dio = Dio()..httpClientAdapter = StubAdapter((_) => jsonResponse(response));
    repository = ActivityRepository(dio);
  });
  tearDown(() => dio.close(force: true));

  Future<Activity> detail() async {
    final result = await repository.fetchDetail('40021');
    expect(result, isA<Success<Activity>>());
    return (result as Success<Activity>).data;
  }

  test(
    'provided series preserves four courses and survives model roundtrip',
    () async {
      final activity = await detail();
      expect(activity.courses.map((course) => course.name), [
        '第一堂课',
        '第二堂课',
        '第三堂课',
        '第四堂课',
      ]);
      expect(activity.courses.first.startsAt, DateTime(2026, 9, 11, 16));
      expect(activity.courses.first.endsAt, DateTime(2026, 9, 11, 18));
      expect(activity.courses.map((course) => course.location), [
        '綦艺大剧院',
        '綦思报告厅',
        '',
        '',
      ]);
      expect(activity.courses[2].startsAt, isNull);
      expect(activity.courses[3].endsAt, isNull);
      final restored = Activity.fromJson(
        jsonDecode(jsonEncode(activity.toJson())),
      );
      expect(restored, activity);
      expect(activity.copyWith(canEnroll: false).courses, activity.courses);
    },
  );

  for (final siteType in [1, 2]) {
    test(
      'siteType=$siteType preserves venue positions and duplicate names',
      () async {
        response['data'] = {
          'id': 40021,
          'siteType': siteType,
          'siteList': [
            {'name': '重复场地'},
            {},
            {'name': '重复场地'},
          ],
          'siteName': '重复场地,,重复场地',
          'courseList': [
            for (var i = 0; i < 4; i++) {'name': '课程$i'},
          ],
        };
        expect((await detail()).courses.map((course) => course.location), [
          '重复场地',
          '',
          '重复场地',
          '',
        ]);
      },
    );
  }

  test(
    'course venue takes priority and malformed display fields stay local',
    () async {
      response['data'] = {
        'id': 40021,
        'siteType': 1,
        'siteList': [
          null,
          {'name': '对应第三项'},
          {'name': '对应课程的场地'},
        ],
        'courseList': [
          null,
          {'name': '  课程  ', 'siteName': ' 专属地点 ', 'beginTime': '2026-02-30'},
          {'name': '', 'beginTime': 123, 'endTime': ''},
          {'name': '无地点', 'beginTime': 'bad', 'endTime': '2026-10-10 12:00:00'},
        ],
      };
      final courses = (await detail()).courses;
      expect(courses, hasLength(3));
      expect(courses[0].name, '课程');
      expect(courses[0].location, '专属地点');
      expect(courses[0].startsAt, isNull);
      expect(courses[1].location, '对应课程的场地');
      expect(courses[1].startsAt, isNull);
      expect(courses[2].endsAt, DateTime(2026, 10, 10, 12));
    },
  );

  for (final courses in [null, [], 'invalid']) {
    test('absent or invalid course list is safe: $courses', () async {
      response['data'] = {'id': 40021, 'courseList': courses};
      expect((await detail()).courses, isEmpty);
    });
  }

  for (final platform in [
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.windows,
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'course list wraps on $platform / $brightness and refreshes',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(390, 1000);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          var fail = true;
          var detailCalls = 0;
          final paths = <String>[];
          dio.httpClientAdapter = StubAdapter((request) {
            paths.add(request.path);
            if (request.path == ApiEndpoints.myApplicantInfo) {
              return jsonResponse({
                'code': 0,
                'data': {'statusName': '未报名', 'isEnroll': false},
              });
            }
            expectSync(request.path, ApiEndpoints.activityDetail);
            expectSync(request.queryParameters, {'id': '40021'});
            detailCalls++;
            return jsonResponse(
              fail ? {'code': 1, 'message': '课表加载失败'} : response,
            );
          });
          final started = tester.binding.clock.now();
          final container = ProviderContainer(
            overrides: [
              activityDetailRequestsProvider.overrideWith((ref) {
                final requests = ActivityDetailRequests(
                  elapsed: () => tester.binding.clock.now().difference(started),
                );
                ref.onDispose(requests.dispose);
                return requests;
              }),
              activityRepositoryProvider.overrideWithValue(repository),
              authProvider.overrideWithBuild(
                (_, _) async => const AuthSession(
                  openId: 'course-test',
                  littleOpenId: '',
                  jwtToken: 'test-token',
                ),
              ),
              currentUserProvider.overrideWith(_EmptyUser.new),
            ],
          );
          addTearDown(container.dispose);
          var textScale = 1.0;
          late StateSetter rebuild;
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return MaterialApp(
                    theme:
                        (brightness == Brightness.dark
                                ? AppTheme.dark
                                : AppTheme.light)
                            .copyWith(platform: platform),
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(textScale)),
                      child: child!,
                    ),
                    home: const ActivityDetailPage(id: '40021'),
                  );
                },
              ),
            ),
          );
          expect(find.byType(AppLoading), findsOneWidget);
          await tester.pumpAndSettle();
          expect(find.text('课表加载失败'), findsOneWidget);
          expect(find.text('课程列表'), findsNothing);
          fail = false;
          await tester.tap(find.text('重试'));
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('课程列表'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('第一堂课'), findsOneWidget);
          expect(find.text('第四堂课'), findsOneWidget);
          expect(
            find.text('9月11日 16:00 — 9月11日 18:00\n綦艺大剧院'),
            findsOneWidget,
          );
          expect(find.text('时间待定\n地点待定'), findsNWidgets(2));
          expect(tester.takeException(), isNull);
          final loadedCalls = detailCalls;
          for (final scale in [1.0, 2.0]) {
            rebuild(() => textScale = scale);
            final widths = [
              for (var width = 320.0; width <= 1600; width += 40) width,
            ];
            for (final width in [...widths, ...widths.reversed]) {
              tester.view.physicalSize = Size(width, 1000);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull, reason: '$width / $scale');
            }
          }
          expect(detailCalls, loadedCalls);
          expect(
            paths.every(
              (path) =>
                  path == ApiEndpoints.activityDetail ||
                  path == ApiEndpoints.myApplicantInfo,
            ),
            isTrue,
          );

          response['data']['courseList'][2]['beginTime'] =
              '2026-11-06 16:00:00';
          response['data']['courseList'][2]['endTime'] = '2026-11-06 18:00:00';
          response['data']['courseList'][2]['siteName'] = List.filled(
            6,
            '更新后的长场地名称',
          ).join();
          response['data']['courseList'][2]['name'] = List.filled(
            6,
            '更新后的第三堂课',
          ).join();
          final pullRefresh = tester.widget<AppPullRefresh>(
            find.byType(AppPullRefresh),
          );
          final refreshCalls = detailCalls;
          final refresh = pullRefresh.onRefresh();
          final duplicateRefresh = pullRefresh.onRefresh();
          await tester.pump();
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          await refresh;
          await duplicateRefresh;
          expect(detailCalls, refreshCalls + 1);
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('课程列表'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(List.filled(6, '更新后的第三堂课').join()), findsOneWidget);
          expect(find.text('时间待定\n地点待定'), findsOneWidget);
          expect(tester.takeException(), isNull);

          response['data']['courseList'] = [];
          final emptyRefresh = tester
              .widget<AppPullRefresh>(find.byType(AppPullRefresh))
              .onRefresh();
          await tester.pump();
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          await emptyRefresh;
          expect(find.text('课程列表'), findsNothing);
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('活动时间'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('活动时间'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}

class _EmptyUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}
