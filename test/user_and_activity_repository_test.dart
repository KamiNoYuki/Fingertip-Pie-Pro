import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_page.dart';
import 'package:fingertip_pie/features/activity/data/models/activity_detail_metadata.dart';
import 'package:fingertip_pie/features/activity/domain/activity_ranking_service.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/data/repositories/user_repository.dart';

import 'support/privacy_preferences.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());
  late DioClient client;
  late SharedPreferences preferences;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    // #31：会话恢复需要同意记录，mock 里补上（否则 Auth 不恢复会话）。
    SharedPreferences.setMockInitialValues({});
    seedPrivacyPreferences(consented: true);
    preferences = await SharedPreferences.getInstance();
    client = DioClient(storage);
    await storage.saveToken(
      jwtToken: 'jwt',
      openId: 'open',
      littleOpenId: 'little',
    );
  });
  tearDown(() => client.close());

  test('detail signup rules cannot silently discard malformed rows or truncate roles', () async {
    for (final rules in <Object?>[
      [
        {'role': 2, 'type': 1},
        'invalid',
      ],
      [
        {'role': 2, 'type': 1},
        null,
      ],
      {'role': 2, 'type': 1},
    ]) {
      client.dio.httpClientAdapter = StubAdapter(
        (request) => jsonResponse({
          'code': 0,
          'data': {'id': 41032, 'ruleList': rules},
        }),
      );
      expect(
        await ActivityRepository(client.dio).fetchDetail('41032'),
        isA<Failure>(),
      );
    }
    expect(ActivityRoleRule.fromJson({'role': 2.5, 'type': 1}).role, isNull);
    expect(ActivityRoleRule.fromJson({'role': 2, 'type': 1.5}).type, isNull);
  });

  test('activity parsing isolates malformed fields and keeps server page boundaries', () async {
    client.dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({
        'code': 0,
        'data': {
          'current': 1,
          'pages': 4,
          'total': 31,
          'records': [
            {
              'id': 1,
              'name': '  ',
              'status': '4',
              'isEnroll': '',
              'isParticipate': '',
              'beginTime': '2026-02-30 12:00:00',
              'endTime': 42,
              'applicantsNumber': '12',
              'totalNumber': '10',
              'labelList': [
                null,
                1,
                {'name': ' 体育 '},
                {'name': '体育'},
                {'name': {}},
              ],
              'mainOrganizerList': {},
              'organizerList': [
                null,
                {'name': {}},
                {'name': ' 团委 '},
              ],
              'ruleList': {},
              'orgList': 2,
            },
            {
              'id': 2,
              'name': '正常活动',
              'status': 4,
              'beginTime': '2026-10-19 09:00:00',
              'isEnroll': true,
              'isParticipate': false,
            },
            {'id': 2, 'name': '重复记录'},
            {'id': null},
            {'id': -1},
            {'id': []},
            7,
          ],
        },
      }),
    );
    final result = await ActivityRepository(client.dio)
        .fetchActivityPage(query: const ActivityQuery(status: 4));
    expect(result, isA<Success<ActivityPageResult>>());
    final page = (result as Success<ActivityPageResult>).data;
    expect(page.records.map((a) => a.id), ['1', '2']);
    expect(page.pages, 4);
    expect(page.total, 31);
    final a = page.records.first;
    expect(a.title, '未命名活动');
    expect(a.startsAt, isNull);
    expect(a.endsAt, isNull);
    expect(a.canEnroll, isNull);
    expect(a.participates, isNull);
    expect(a.status, 4);
    expect(a.labels, ['体育']);
    expect(a.organizer, '团委');
    expect(a.organizers, isEmpty);
    expect(a.applicantsNumber, 12);
    expect(a.totalNumber, 10);
    expect(a.toJson()['startsAt'], isNull);
    expect(page.records.last.title, '正常活动');
  });

  test(
    'activity date parsing validates calendar time and explicit offsets',
    () async {
      final dates = <Object?>[
        null,
        '',
        ' ',
        42,
        {},
        '2026-02-29',
        '2026-13-01',
        '2026-10-19 24:00:00',
        '2026-10-19T09:60:00',
        '2026-10-19T09:00:60',
        '2026-10-19T09:00:00+25:00',
        '2026-10-19T09:00:00+08:99',
        '2028-02-29 09:00:00',
        '2026-10-19T09:00:00+08:00',
        '2026-10-19T01:00:00Z',
      ];
      client.dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {
            'records': [
              for (var i = 0; i < dates.length; i++)
                {'id': i + 1, 'beginTime': dates[i]},
            ],
          },
        }),
      );
      final result = await ActivityRepository(client.dio).fetchActivities();
      final records = (result as Success).data as List;
      for (var i = 0; i < 12; i++) {
        expect(records[i].startsAt, isNull, reason: '${dates[i]}');
      }
      expect(records[12].startsAt, DateTime(2028, 2, 29, 9));
      expect(records[13].startsAt, DateTime.utc(2026, 10, 19, 1));
      expect(records[14].startsAt, records[13].startsAt);
    },
  );

  test(
    'activity numeric and boolean boundaries preserve unknown values',
    () async {
      final values = <Object?>[
        null,
        '',
        'bad',
        '2.5',
        2.5,
        -1,
        0,
        '100',
        9223372036854775807,
        1e30,
      ];
      client.dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {
            'records': [
              for (var i = 0; i < values.length; i++)
                {
                  'id': i + 1,
                  'applicantsNumber': values[i],
                  'totalNumber': values[i],
                  'status': values[i],
                  'isEnroll': 'false',
                  'isParticipate': 1,
                },
            ],
          },
        }),
      );
      final records =
          ((await ActivityRepository(client.dio).fetchActivities()) as Success)
                  .data
              as List;
      for (var i = 0; i < 5; i++) {
        expect(records[i].applicantsNumber, isNull);
        expect(records[i].status, isNull);
      }
      expect(records[7].applicantsNumber, 100);
      expect(records[8].applicantsNumber, 9223372036854775807);
      expect(records.last.applicantsNumber, isNull);
      for (final a in records) {
        expect(a.canEnroll, isNull);
        expect(a.participates, isNull);
      }
    },
  );

  test('invalid outer records and entirely invalid records remain explicit failures', () async {
    for (final data in [
      null,
      [],
      {'records': null},
      {'records': {}},
      {
        'records': [
          {'id': null},
          3,
        ],
      },
    ]) {
      client.dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({'code': 0, 'data': data}),
      );
      final result = await ActivityRepository(client.dio).fetchActivities();
      expect(result, isA<Failure>(), reason: '$data');
    }
    client.dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({
        'code': 0,
        'data': {'records': []},
      }),
    );
    expect(
      await ActivityRepository(client.dio).fetchActivities(),
      isA<Success>(),
    );
  });

  test('UserModel parses and serializes documented nullable API fields', () {
    const source = {
      'id': 127357,
      'userId': 1001000150357,
      'name': '示例用户',
      'schoolName': '示例大学东校区',
      'sex': 1,
      'labelList': [
        {'id': 194, 'name': '晚会', 'businessId': '42'},
      ],
      'roles': [],
    };
    final model = UserModel.fromJson(source);
    expect(model.userId, 1001000150357);
    expect(model.labelList.single.name, '晚会');
    expect(model.toJson()['schoolName'], '示例大学东校区');
  });

  test('user repository sends documented authenticated path, persists cache, and parses fields', () async {
    client.dio.httpClientAdapter = StubAdapter((request) {
      expect(request.method, 'GET');
      expect(request.path, ApiEndpoints.userInfo);
      expect(request.headers['Authorization'], 'Bearer jwt');
      expect(request.headers['user-sign'], isA<String>());
      return jsonResponse({
        'code': 0,
        'message': '成功',
        'data': {
          'id': 1,
          'userId': 2,
          'openId': 'open',
          'name': '测试用户',
          'schoolName': '测试学校',
          'labelList': [],
          'roles': [],
        },
      });
    });
    final repository = UserRepository(client.dio, preferences);
    final result = await repository.fetchCurrentUser(cacheIdentity: 'open');
    expect(result, isA<Success<UserModel>>());
    expect((result as Success<UserModel>).data.name, '测试用户');
    expect(
      (await repository.loadCached(cacheIdentity: 'open'))?.schoolName,
      '测试学校',
    );
    expect(await repository.loadCached(cacheIdentity: 'another-user'), isNull);
  });

  test('user repository preserves a server business failure message', () async {
    client.dio.httpClientAdapter = StubAdapter(
      (_) => jsonResponse({'code': 1001, 'message': '登录状态已失效', 'data': null}),
    );
    final repository = UserRepository(client.dio, preferences);
    final result = await repository.fetchCurrentUser(cacheIdentity: 'open');
    expect(result, isA<Failure<UserModel>>());
    expect((result as Failure<UserModel>).exception.message, '登录状态已失效');
  });

  test('activity query defaults to 100 and supports an explicit page size', () {
    expect(const ActivityQuery().size, 100);
    expect(const ActivityQuery(size: 7).size, 7);
  });

  test('activity repository sends documented list body and parses activity records', () async {
    client.dio.httpClientAdapter = StubAdapter((request) {
      expect(request.method, 'POST');
      expect(request.path, ApiEndpoints.activityList);
      expect(request.headers['Authorization'], 'Bearer jwt');
      expect(request.headers['user-sign'], isA<String>());
      expect(request.data, {
        'startDate': '',
        'keyword': '',
        'actLevel': '',
        'size': 100,
        'current': 1,
        'plate': 1,
        'actSmallClassName': '',
        'actBigType': '',
        'status': 4,
        'orderBy': 1,
      });
      return jsonResponse({
        'code': 0,
        'message': '成功',
        'data': {
          'records': [
            {
              'id': 41032,
              'name': '志愿服务活动',
              'siteName': '游泳馆旁主干道',
              'beginTime': '2026-09-22 12:00:00',
              'endTime': '2026-09-22 14:00:00',
              'enrollBeginTime': '2026-09-20 14:00:00',
              'enrollEndTime': '2026-09-22 11:00:00',
              'pictureUrl': 'https://image.example/activity.png',
              'actBigTypeName': '志愿者服务活动',
              'statusName': '待开始',
              'status': 4,
              'totalNumber': 2000,
              'applicantsNumber': 12,
              'isEnroll': true,
              'isParticipate': false,
              'labelList': [
                {'name': '志愿服务'},
                {'name': '校园文化'},
              ],
            },
          ],
        },
      });
    });
    final result = await ActivityRepository(client.dio).fetchActivities();
    expect(result, isA<Success<List>>());
    final activity = (result as Success).data.single;
    expect(activity.id, '41032');
    expect(activity.statusName, '待开始');
    expect(activity.status, 4);
    expect(activity.startsAt.year, 2026);
    expect(activity.canEnroll, isTrue);
    expect(activity.labels, ['志愿服务', '校园文化']);
  });

  test(
    'activity square uses one all-status request and keeps API order',
    () async {
      final requestedStatuses = <Object?>[];
      client.dio.httpClientAdapter = StubAdapter((request) {
        final status = (request.data as Map<String, dynamic>)['status'];
        requestedStatuses.add(status);
        expect(request.data['orderBy'], 5);
        expect(request.data['current'], 2);
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'records': [
              for (final (index, activityStatus) in [5, 6, 8, 4].indexed)
                {
                  'id': activityStatus,
                  'name': '状态 $activityStatus',
                  'siteName': '校园',
                  'beginTime': '2026-09-${20 + index} 10:00:00',
                  'status': activityStatus,
                },
            ],
            'current': 2,
            'pages': 3,
            'total': 24,
          },
        });
      });

      final result = await ActivityRepository(
        client.dio,
      ).fetchActivityPage(query: const ActivityQuery(orderBy: 5), current: 2);
      expect(result, isA<Success>());
      expect(requestedStatuses, ['']);
      final page = (result as Success).data;
      expect(page.records.map((activity) => activity.status), [5, 6, 8, 4]);
      expect(page.current, 2);
      expect(page.pages, 3);
      expect(page.total, 24);
    },
  );

  test(
    'list units and detail contacts keep their separate response meanings',
    () async {
      final record = {
        'id': 1,
        'orgName': '未确认含义的单位',
        'organizerList': [
          {'name': '单位甲'},
          {'name': '单位乙'},
        ],
      };
      client.dio.httpClientAdapter = StubAdapter(
        (request) => jsonResponse({
          'code': 0,
          'data': request.path == ApiEndpoints.activityDetail
              ? {
                  ...record,
                  'mainOrganizerList': [
                    {'name': '详情主办单位'},
                  ],
                }
              : {
                  'records': [record],
                },
        }),
      );
      final repository = ActivityRepository(client.dio);
      final list = (await repository.fetchActivities()) as Success;
      expect(list.data.single.organizer, '单位甲、单位乙');
      expect(list.data.single.organizers, isEmpty);
      final detail = (await repository.fetchDetail('1')) as Success;
      expect(detail.data.mainOrganizers, ['详情主办单位']);
      expect(detail.data.organizers.map((ActivityContact c) => c.name), [
        '单位甲',
        '单位乙',
      ]);
    },
  );

  test(
    'detail preserves grouped enrollment scope including numeric years',
    () async {
      client.dio.httpClientAdapter = StubAdapter(
        (_) => jsonResponse({
          'code': 0,
          'data': {
            'id': 1,
            'scope': 2,
            'orgList': [
              {
                'academyName': '书院',
                'startYear': 2026,
                'educationName': '本科',
                'collegeName': '学院甲',
                'majorName': '专业甲',
                'className': '一班',
              },
              {'startYear': '2025', 'collegeName': '学院甲', 'majorName': '专业乙'},
              {},
            ],
          },
        }),
      );
      final detail =
          (await ActivityRepository(client.dio).fetchDetail('1')) as Success;
      expect(detail.data.enrollmentScopes, [
        '书院-2026-本科-学院甲-专业甲-一班',
        '2025-学院甲-专业乙',
      ]);
    },
  );

  for (final siteType in [1, 2, null]) {
    test(
      'detail uses documented venue source for siteType=$siteType',
      () async {
        client.dio.httpClientAdapter = StubAdapter(
          (_) => jsonResponse({
            'code': 0,
            'data': {
              'id': 1,
              'siteType': siteType,
              'siteName': '手填场地',
              'siteList': [
                null,
                {'name': ' 场地甲 '},
                {'name': '场地乙'},
              ],
            },
          }),
        );
        final detail =
            (await ActivityRepository(client.dio).fetchDetail('1')) as Success;
        expect(detail.data.location, siteType == 1 ? '场地甲、场地乙' : '手填场地');
      },
    );
  }

  for (final hided in [null, false, 0, '', 1, true, '1']) {
    test('contact hidden flag survives model roundtrip: $hided', () {
      final contact = ActivityContact.fromJson({
        'name': '联系人',
        'phoneNumber': '13800000000',
        'hided': hided,
      });
      final hidden = [1, true, '1'].contains(hided);
      expect(contact.phoneHidden, hidden);
      expect(ActivityContact.fromJson(contact.toJson()).phoneHidden, hidden);
    });
  }

  test('home activities use the documented current-user endpoint', () async {
    client.dio.httpClientAdapter = StubAdapter((request) {
      expect(request.path, ApiEndpoints.myActivities);
      expect(request.headers['Authorization'], 'Bearer jwt');
      expect(request.data, {'status': '', 'way': 1, 'current': 1, 'size': 10});
      return jsonResponse({
        'code': 0,
        'message': '成功',
        'data': {
          'records': [
            {
              'id': 41032,
              'name': '我的活动',
              'siteName': '校园',
              'beginTime': '2026-09-26 10:00:00',
              'status': 5,
              'statusName': '进行中',
            },
          ],
          'current': 1,
          'pages': 1,
          'total': 1,
        },
      });
    });

    final result = await ActivityRepository(client.dio).fetchMyActivities();
    expect(result, isA<Success>());
    final activity = (result as Success).data.single;
    expect(activity.status, 5);
    expect(activity.participates, isTrue);
  });

  test(
    'user activities load every documented page and sort across pages',
    () async {
      final requestedPages = <int>[];
      client.dio.httpClientAdapter = StubAdapter((request) {
        final current =
            (request.data as Map<String, dynamic>)['current'] as int;
        requestedPages.add(current);
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'records': [
              {
                'id': current,
                'name': '第 $current 页活动',
                'siteName': '校园',
                'beginTime': '2026-09-26 14:00:00',
                'endTime': '2026-09-26 16:00:00',
                'enrollBeginTime': current == 1
                    ? '2026-09-25 10:00:00'
                    : '2026-09-25 12:05:00',
                'enrollEndTime': '2026-09-26 12:00:00',
                'status': 4,
                'isEnroll': false,
              },
            ],
            'current': current,
            'pages': 2,
            'total': 2,
          },
        });
      });

      final result = await ActivityRepository(client.dio).fetchMyActivities();
      expect(requestedPages, [1, 2]);
      final activities = (result as Success).data;
      expect(activities.map((activity) => activity.id), ['1', '2']);
      final ranked = const ActivityRankingService().rank(
        activities,
        DateTime(2026, 9, 25, 12),
      );
      expect(ranked.map((item) => item.activity.id), ['2', '1']);
    },
  );

  test(
    'user activities keep completed pages when a later page fails',
    () async {
      final requestedPages = <int>[];
      client.dio.httpClientAdapter = StubAdapter((request) {
        final current =
            (request.data as Map<String, dynamic>)['current'] as int;
        requestedPages.add(current);
        if (current == 2) {
          return jsonResponse({'code': 1001, 'message': '第二页加载失败'});
        }
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'records': [
              {
                'id': 1,
                'name': '已加载活动',
                'siteName': '校园',
                'beginTime': '2026-09-26 14:00:00',
              },
            ],
            'current': 1,
            'pages': 3,
            'total': 21,
          },
        });
      });

      final result = await ActivityRepository(client.dio).fetchMyActivities();
      expect(requestedPages, [1, 2]);
      expect((result as Success).data.single.id, '1');
    },
  );

  test(
    'enrollment type uses the documented endpoint and parses rules',
    () async {
      client.dio.httpClientAdapter = StubAdapter((request) {
        expect(request.method, 'GET');
        expect(request.path, ApiEndpoints.enrollType);
        expect(request.queryParameters, {'activityId': '41032'});
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'countNumber': 30,
            'ruleVoList': [
              {
                'activityId': '41032',
                'role': '2',
                'type': '1',
                'enrolled': '0',
                'totalNumber': '30',
                'teamSize': '',
              },
            ],
            'plate': 1,
          },
        });
      });

      final result = await ActivityRepository(client.dio)
          .fetchEnrollmentType('41032');
      expect(result, isA<Success>());
      final data = (result as Success).data;
      expect(data.ruleVoList.single.role, 2);
      expect(data.ruleVoList.single.type, 1);
      expect(data.ruleVoList.single.teamSize, isNull);
    },
  );

  test('team enrollment type preserves documented capacity fields', () async {
    client.dio.httpClientAdapter = StubAdapter((request) {
      expect(request.path, ApiEndpoints.enrollType);
      return jsonResponse({
        'code': 0,
        'message': '成功',
        'data': {
          'countNumber': 100,
          'teamNumber': 20,
          'teamMemberNumber': 5,
          'ruleVoList': [
            {
              'activityId': 40442,
              'role': 2,
              'type': 2,
              'teamNumber': 20,
              'teamSize': 5,
              'totalNumber': 100,
            },
          ],
          'plate': 1,
        },
      });
    });

    final result = await ActivityRepository(client.dio)
        .fetchEnrollmentType('40442');
    final data = (result as Success).data;
    expect(data.teamNumber, 20);
    expect(data.teamMemberNumber, 5);
    expect(
      (data.ruleVoList.single.type, data.ruleVoList.single.teamSize),
      (2, 5),
    );
  });

  test('detail snapshot loads enrollment before activity detail', () async {
    final requestedPaths = <String>[];
    client.dio.httpClientAdapter = StubAdapter((request) {
      requestedPaths.add(request.path);
      if (request.path == ApiEndpoints.myApplicantInfo) {
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {'status': 2, 'statusName': '报名通过', 'isEnroll': false},
        });
      }
      expect(request.path, ApiEndpoints.activityDetail);
      return jsonResponse({
        'code': 0,
        'message': '成功',
        'data': {
          'id': 41032,
          'name': '测试活动',
          'siteName': '校园',
          'beginTime': '2026-09-26 10:00:00',
          'endTime': '2026-09-26 12:00:00',
          'enrollBeginTime': '2026-09-25 10:00:00',
          'enrollEndTime': '2026-09-26 09:00:00',
          'status': 4,
          'actCode': 'ACT-41032',
          'actBigTypeName': '志愿者服务活动',
          'actLevelName': '校级',
          'scope': 1,
          'underOrganizer': '青年志愿者协会',
          'coOrganizer': '学生社团管理中心',
          'channel': '123456789',
          'isSiteRegistration': 1,
          'isHabitEducation': 1,
          'participationType': 2,
          'qrCodeType': 1,
          'isHide': 0,
          'checkOutType': 1,
          'signOuted': 0,
          'isCancel': 1,
          'isCancelReview': 0,
          'timeLimit': 2,
          'signNumber': 2,
          'mainOrganizerList': [
            {'name': '学校团委'},
          ],
          'teacherList': [
            {'name': '指导教师'},
          ],
          'organizerList': [
            {'name': '活动负责人', 'phoneNumber': '13800138000'},
          ],
          'orgList': [
            {'collegeName': '信息安全学院'},
          ],
          'ruleList': [
            {
              'role': 2,
              'roleName': '参加者',
              'type': 1,
              'typeName': '个人',
              'totalNumber': 30,
            },
          ],
          'typeRuleList': [
            {'role': 2, 'roleName': '参加者', 'score': 3},
          ],
        },
      });
    });

    final result = await ActivityRepository(client.dio)
        .fetchDetailSnapshot('41032');
    expect(result, isA<Success>());
    expect(requestedPaths, [
      ApiEndpoints.myApplicantInfo,
      ApiEndpoints.activityDetail,
    ]);
    final snapshot = (result as Success).data;
    expect(snapshot.activity.activityCode, 'ACT-41032');
    expect(snapshot.activity.scope, 1);
    expect(snapshot.activity.underOrganizer, '青年志愿者协会');
    expect(snapshot.activity.channel, '123456789');
    expect(snapshot.activity.mainOrganizers, ['学校团委']);
    expect(snapshot.activity.teachers, ['指导教师']);
    expect(snapshot.activity.enrollmentScopes, ['信息安全学院']);
    expect(snapshot.activity.enrollmentRules.single.typeName, '个人');
    expect(snapshot.activity.scoreRules.single.score, 3);
    expect(snapshot.activity.siteRegistrationEnabled, 1);
    expect(snapshot.activity.signInCount, 2);
    expect(snapshot.activity.habitEducation, 1);
    expect(snapshot.activity.participationType, 2);
    expect(snapshot.activity.qrCodeType, 1);
    expect(snapshot.activity.signInHidden, 0);
    expect(snapshot.activity.checkOutType, 1);
    expect(snapshot.activity.signOuted, 0);
    expect(snapshot.activity.cancellationEnabled, 1);
    expect(snapshot.activity.cancellationReviewRequired, 0);
    expect(snapshot.activity.cancellationTimeLimitHours, 2);
  });

  test(
    'cancellation eligibility follows checkCancelable response presence',
    () async {
      client.dio.httpClientAdapter = StubAdapter((request) {
        expect(request.method, 'GET');
        expect(request.path, ApiEndpoints.checkCancelable);
        expect(request.queryParameters, {'activityId': '41032'});
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'messageList': ['取消后名额将释放'],
          },
        });
      });

      final result = await ActivityRepository(client.dio)
          .checkCancelable('41032');
      expect(result, isA<Success>());
      final check = (result as Success).data;
      expect(check.canCancel, isTrue);
      expect(check.messageList, ['取消后名额将释放']);
    },
  );

  test('enrollment precheck uses documented request fields and parses score response', () async {
    client.dio.httpClientAdapter = StubAdapter((request) {
      expect(request.method, 'POST');
      expect(request.path, ApiEndpoints.verifyEnroll);
      expect(request.data, {
        'activityId': '41032',
        'role': 2,
        'enrollWay': 1,
        'userId': 1001,
        'url': '',
        'plate': 1,
      });
      return jsonResponse({
        'code': 0,
        'message': '成功',
        'data': {
          'expectedScore': 3.0,
          'expectedReduceScore': -1.5,
          'standardScore': 3.0,
          'roleName': '参加者',
          'userRuleVoList': [],
        },
      });
    });
    final result = await ActivityRepository(client.dio)
        .verifyEnroll(activityId: '41032', userId: 1001, plate: 1);
    expect(result, isA<Success>());
    expect((result as Success).data.roleName, '参加者');
    expect((result as Success).data.expectedScore, 3.0);
  });

  test(
    'team enrollment APIs follow the mini program request contract',
    () async {
      var requestIndex = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        requestIndex++;
        switch (request.path) {
          case ApiEndpoints.teamList:
            expect(request.method, 'POST');
            expect(request.data, {'current': 1, 'size': 99, 'type': 1});
            return jsonResponse({
              'code': 0,
              'message': '成功',
              'data': {
                'records': [
                  {
                    'teamId': 69840,
                    'name': '测试团队',
                    'memberNum': 3,
                    'boysNum': 2,
                    'girlsNum': 1,
                    'captainId': 1001,
                    'captainName': '队长',
                  },
                ],
              },
            });
          case ApiEndpoints.teamVerifyScope:
            expect(request.method, 'GET');
            expect(request.queryParameters, {
              'teamId': 69840,
              'activityId': '41032',
            });
            return jsonResponse({'code': 0, 'message': '成功', 'data': []});
          case ApiEndpoints.verifyEnroll:
            expect(request.data, {
              'activityId': '41032',
              'role': 2,
              'enrollWay': 2,
              'userId': 1001,
              'url': '',
              'plate': 1,
              'teamId': 69840,
            });
            return jsonResponse({
              'code': 0,
              'message': '成功',
              'data': {'roleName': '参加者'},
            });
          case ApiEndpoints.confirmEnroll:
            final data = request.data as Map<String, dynamic>;
            expect(data['teamId'], 69840);
            expect(data['userId'], 1001);
            expect(data['countNumber'], 3);
            expect(data['maleNumber'], 2);
            expect(data['femaleNumber'], 1);
            expect(data['personalNumber'], 0);
            expect(data['teamNumber'], 1);
            expect(data['teamTotalNumber'], 3);
            expect(data['attendNumber'], 3);
            expect(data['enrollWay'], 2);
            return jsonResponse({
              'code': 0,
              'message': '成功',
              'data': '报名请求已接收，正在处理中',
            });
          case ApiEndpoints.enrollResult:
            expect(request.method, 'GET');
            expect(request.queryParameters, {'activityId': '41032'});
            return jsonResponse({'code': 0, 'message': '成功', 'data': '报名成功'});
        }
        fail('Unexpected request: ${request.path}');
      });
      final repository = ActivityRepository(client.dio);
      final teams = await repository.fetchCreatedTeams();
      expect(teams, isA<Success>());
      expect((teams as Success).data.single.name, '测试团队');
      expect(
        await repository.verifyTeamScope(teamId: 69840, activityId: '41032'),
        isA<Success>(),
      );
      expect(
        await repository.verifyEnroll(
          activityId: '41032',
          userId: 1001,
          plate: 1,
          enrollWay: 2,
          teamId: 69840,
        ),
        isA<Success>(),
      );
      expect(
        await repository.confirmEnroll(
          activityId: '41032',
          userId: 1001,
          roleName: '参加者',
          plate: 1,
          countNumber: 3,
          femaleNumber: 1,
          maleNumber: 2,
          personalNumber: 0,
          teamNumber: 1,
          teamTotalNumber: 3,
          attendNumber: 3,
          enrollWay: 2,
          teamId: 69840,
        ),
        isA<Success>(),
      );
      expect(await repository.fetchEnrollResult('41032'), isA<Success>());
      expect(requestIndex, 5);
    },
  );

  test('async results distinguish pending, success, business failure and malformed data', () async {
    for (final data in <Object?>[
      '报名请求已接收，正在处理中',
      '报名成功',
      '资格已变化，报名失败',
      null,
      '',
      {'unexpected': true},
    ]) {
      client.dio.httpClientAdapter = StubAdapter(
        (request) => jsonResponse({'code': 0, 'message': '成功', 'data': data}),
      );
      final result = await ActivityRepository(client.dio)
          .fetchEnrollResult('41032');
      if (data == '报名请求已接收，正在处理中' || data == '报名成功') {
        expect(result, isA<Success<String>>());
      } else {
        expect(result, isA<Failure<String>>());
        if (data == '资格已变化，报名失败') {
          expect((result as Failure<String>).exception.message, data);
        }
      }
    }
  });

  test(
    'observer confirmation sends the selected role and observer count',
    () async {
      client.dio.httpClientAdapter = StubAdapter((request) {
        expect(request.path, ApiEndpoints.confirmEnroll);
        final data = request.data as Map<String, dynamic>;
        expect(data['role'], 3);
        expect(data['roleName'], '观摩者');
        expect(data['attendNumber'], 0);
        expect(data['viewNumber'], 1);
        return jsonResponse({'code': 0, 'message': '成功', 'data': '报名成功'});
      });

      final result = await ActivityRepository(client.dio).confirmEnroll(
        activityId: '41032',
        userId: 1001,
        role: 3,
        roleName: '观摩者',
        plate: 1,
        attendNumber: 0,
        viewNumber: 1,
      );
      expect(result, isA<Success>());
    },
  );
  test(
    'malformed signup rows cannot disappear into a unique personal choice',
    () async {
      for (final malformed in <Object?>[
        {'role': '', 'type': 'unknown'},
        {'role': 2.5, 'type': 1},
        {'role': 2, 'type': null},
        'unexpected',
        null,
      ]) {
        client.dio.httpClientAdapter = StubAdapter(
          (request) => jsonResponse({
            'code': 0,
            'data': {
              'ruleVoList': [
                {'role': 2, 'type': 1},
                malformed,
              ],
            },
          }),
        );
        expect(
          await ActivityRepository(client.dio).fetchEnrollmentType('41032'),
          isA<Failure>(),
          reason: '$malformed',
        );
      }
    },
  );

  test(
    'confirmation accepts only evidenced success or processing strings',
    () async {
      for (final data in <Object?>[
        '报名成功',
        '报名请求已接收，正在处理中',
        '报名审核中',
        '成功',
        '未知提交结果',
        '',
        null,
        true,
        {'status': '报名成功'},
      ]) {
        client.dio.httpClientAdapter = StubAdapter(
          (request) => jsonResponse({'code': 0, 'message': '成功', 'data': data}),
        );
        final result = await ActivityRepository(client.dio).confirmEnroll(
          activityId: '41032',
          userId: 1001,
          roleName: '参加者',
          plate: 1,
        );
        if (data == '报名成功' || data == '报名请求已接收，正在处理中') {
          expect(result, isA<Success<String>>());
        } else {
          expect(result, isA<Failure<String>>());
          expect((result as Failure<String>).exception.code, isNull);
        }
      }
      client.dio.httpClientAdapter = StubAdapter(
        (request) => jsonResponse({'code': 1049, 'message': '请勿频繁操作'}),
      );
      final rejection = await ActivityRepository(client.dio).confirmEnroll(
        activityId: '41032',
        userId: 1001,
        roleName: '参加者',
        plate: 1,
      ) as Failure<String>;
      expect(rejection.exception.code, 1049);
      expect(rejection.exception.message, '请勿频繁操作');
    },
  );
  test('current user provider restores the session then exposes refreshed API data', () async {
    client.dio.httpClientAdapter = StubAdapter((request) {
      expect(request.path, ApiEndpoints.userInfo);
      return jsonResponse({
        'code': 0,
        'message': '成功',
        'data': {
          'id': 7,
          'userId': 1007,
          'openId': 'open',
          'name': 'Provider 用户',
          'schoolName': '测试学校',
          'labelList': [],
          'roles': [],
        },
      });
    });
    final container = ProviderContainer(
      overrides: [
        dioClientProvider.overrideWithValue(client),
        authRepositoryProvider.overrideWithValue(
          AuthRepository(client.dio, storage),
        ),
      ],
    );
    addTearDown(container.dispose);
    final user = await container.read(currentUserProvider.future);
    expect(user?.userId, 1007);
    expect(
      container.read(currentUserProvider).asData?.value?.name,
      'Provider 用户',
    );
  });
}
