import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/app/theme/proto_tokens.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/config/app_config.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/core/network/api_result.dart';
import 'package:fingertip_pie/core/network/course_protocol.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/network/inspector/network_inspector_store.dart';
import 'package:fingertip_pie/core/security/course_signature_service.dart';
import 'package:fingertip_pie/core/security/jwt_claims.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/core/device/user_agent_service.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/data/repositories/auth_repository.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/schedule/data/models/schedule_models.dart';
import 'package:fingertip_pie/features/schedule/data/repositories/schedule_repository.dart';
import 'package:fingertip_pie/features/schedule/domain/schedule_calendar.dart';
import 'package:fingertip_pie/features/schedule/presentation/pages/schedule_page.dart';
import 'package:fingertip_pie/features/schedule/presentation/providers/schedule_provider.dart';
import 'package:fingertip_pie/features/schedule/presentation/widgets/schedule_entry_card.dart';
import 'package:fingertip_pie/features/schedule/presentation/widgets/schedule_week_table.dart';
import 'package:fingertip_pie/features/schedule/presentation/widgets/schedule_palette.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/shared/widgets/app_navigation.dart';

import 'core/network/dio_headers_test.dart'
    show FixedDeviceInfo, FixedNetworkInfo;
import 'support/stub_adapter.dart';
import 'support/memory_registration_preferences.dart';

const _term = TermInfo(schoolYear: '26/27', term: 1, startDate: '2026-8-31');
const _session = AuthSession(
  openId: 'open',
  littleOpenId: '',
  jwtToken: 'pro-token',
  password: 'private-password',
  courseToken: 'course-token',
);
const _agenda = UserSchedule(
  id: 42,
  title: '书院读书会',
  location: '丁山书院',
  details: '带上喜欢的一本书',
  x: 3,
  y: 4,
  z: [9, 11],
);

ScheduleData fixture({bool empty = false}) => ScheduleData(
  term: _term,
  courses: empty
      ? []
      : [
          const SchoolCourse(
            name: '创意写作',
            location: '仁者楼204',
            teacher: '教师',
            classes: '一班,二班',
            x: 1,
            y: 2,
            z: [16, 2, 9],
          ),
          const SchoolCourse(
            name: '跨专业选修课程：校园影像创作与文化研究',
            location: '艺术中心三楼多功能教室',
            teacher: '另一位教师',
            classes: '三班',
            x: 1,
            y: 2,
            z: [9],
          ),
        ],
  agendas: empty ? [] : [_agenda],
);

ScheduleData compactFixture() => ScheduleData(
  term: _term,
  courses: [
    ...fixture().courses,
    for (var day = 1; day <= 7; day++)
      for (var slot = 1; slot <= 6; slot++)
        if (day != 1 || slot != 2)
          SchoolCourse(
            name: [
              '高等数学',
              '大学英语',
              '思想道德与法治',
              '计算机科学导论',
              '体育',
              '创新实践',
            ][slot - 1],
            location: '仁者楼${day}0$slot',
            teacher: '教师',
            classes: '一班',
            x: day,
            y: slot,
            z: const [9],
          ),
  ],
  agendas: const [_agenda],
);

ScheduleData typicalWeekFixture() => ScheduleData(
  term: _term,
  courses: [
    for (var day = 1; day <= 7; day++)
      for (var slot = 1; slot <= 6; slot++)
        fixture().courses.first.copyWith(
          name: '课程$slot',
          location: '仁101',
          x: day,
          y: slot,
          z: [9],
        ),
  ],
  agendas: [],
);

class _CompactFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => compactFixture();
}

class _LongLocationFixture extends ScheduleNotifier {
  static const location = '示例大学东校区艺术中心三楼多功能教室东侧教学区';

  @override
  Future<ScheduleData> build() async => ScheduleData(
    term: _term,
    courses: [
      fixture().courses.first.copyWith(location: location, z: [9]),
    ],
    agendas: [],
  );
}

String jwt(Map<String, dynamic> claims) =>
    'header.${base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '')}.signature';
ResponseBody courseResponse(Map<String, dynamic> data) =>
    jsonResponse({'success': true, 'code': 200, 'data': data});
UserAgentService userAgentServiceForSchedule() => UserAgentService(
  deviceInfo: FixedDeviceInfo(),
  networkInfo: FixedNetworkInfo(),
  localeProvider: () => 'zh-CN',
);

class _AuthFixture extends Auth {
  @override
  Future<AuthSession?> build() async => _session;
  void setSession(AuthSession? value) => state = AsyncData(value);
}

class _ScheduleFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => fixture();
  void show(ScheduleData data) => state = AsyncData(data);
}

class _RefreshFixture extends ScheduleNotifier {
  _RefreshFixture(this.data);

  final ScheduleData data;
  final result = Completer<ScheduleData>();
  int loads = 0;

  @override
  Future<ScheduleData> build() async => ++loads == 1 ? data : result.future;
}

class _EmptyFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => fixture(empty: true);
}

class _ErrorFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() async => throw const ApiException('网络连接失败');
}

class _PendingFixture extends ScheduleNotifier {
  @override
  Future<ScheduleData> build() => Completer<ScheduleData>().future;
}

class _RepositoryFixture extends ScheduleRepository {
  _RepositoryFixture() : super(Dio());
  int loads = 0, writes = 0;
  Completer<void>? pending;
  bool failWrite = false;
  bool failLoad = false;
  @override
  Future<ScheduleData> load(String token) async {
    loads++;
    if (failLoad) throw const ApiException('读取失败');
    return fixture();
  }

  @override
  Future<void> save(
    String token,
    UserSchedule item, {
    required bool creating,
  }) async {
    writes++;
    if (failWrite) throw const ApiException('连接超时');
    await pending?.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('course color identity survives changes to the schedule and theme', () {
    final data = fixture();
    final course = data.courses.first;
    final moved = course.copyWith(x: 7, y: 6, z: [20], location: '新教室');
    final refreshed = ScheduleData(
      term: data.term,
      courses: [...data.courses.reversed, moved],
      agendas: [],
    );
    final reloaded = ScheduleData(
      term: data.term,
      courses: [SchoolCourse.fromJson(moved.toJson())],
      agendas: [],
    );
    final palette = SchedulePalette(data);
    final light = palette.forEntry(data.inWeek(2).single, dark: false);
    final dark = palette.forEntry(data.inWeek(2).single, dark: true);
    expect(light.background, const Color(0xFFFFF0D9));
    expect(dark.background, const Color(0xFF473827));

    for (final (source, week) in [(data, 16), (refreshed, 20), (reloaded, 20)]) {
      final entry = source.inWeek(week).single;
      final result = SchedulePalette(source);
      expect(result.forEntry(entry, dark: false), same(light));
      expect(result.forEntry(entry, dark: true), same(dark));
    }
    final personal = data.entries.last;
    for (final dark in [false, true]) {
      expect(palette.forEntry(personal, dark: dark).accent, const Color(0xFF998278));
    }
  });

  test('all 12 paired swatches are used and meet 4.5:1 text contrast', () {
    final base = fixture().courses.first;
    final data = ScheduleData(
      term: _term,
      courses: [for (var i = 0; i < 100; i++) base.copyWith(name: '课程$i')],
      agendas: [],
    );
    final palette = SchedulePalette(data);
    final pairs = <(ScheduleEntryColors, ScheduleEntryColors), int>{};
    for (final entry in data.entries) {
      final light = palette.forEntry(entry, dark: false);
      final dark = palette.forEntry(entry, dark: true);
      pairs.update((light, dark), (count) => count + 1, ifAbsent: () => 1);
    }
    expect(pairs, hasLength(12));
    expect(pairs.values, everyElement(inInclusiveRange(5, 12)));
    for (final (light, dark) in pairs.keys) {
      final lightContrast =
          (light.background.computeLuminance() + 0.05) /
          (light.foreground.computeLuminance() + 0.05);
      final darkContrast =
          (dark.foreground.computeLuminance() + 0.05) /
          (dark.background.computeLuminance() + 0.05);
      expect(lightContrast, greaterThanOrEqualTo(4.5));
      expect(darkContrast, greaterThanOrEqualTo(4.5));
      expect(
        (Colors.white.computeLuminance() + 0.05) /
            (light.foreground.computeLuminance() + 0.05),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        (dark.foreground.computeLuminance() + 0.05) /
            (const Color(0xFF1D1D1D).computeLuminance() + 0.05),
        greaterThanOrEqualTo(4.5),
      );
    }
    expect(pairs.keys.map((pair) => pair.$1.background).toSet(), hasLength(12));
    expect(pairs.keys.map((pair) => pair.$2.background).toSet(), hasLength(12));
  });

  test('same-week courses receive distinct colors regardless of response order', () {
    final data = compactFixture();
    final reordered = ScheduleData(
      term: data.term,
      courses: data.courses.reversed.toList(),
      agendas: data.agendas,
    );
    final first = SchedulePalette(data);
    final second = SchedulePalette(reordered);
    final visible = data.inWeek(9).where((entry) => entry.agenda == null);
    for (final dark in [false, true]) {
      final byName = <String, Color>{};
      for (final entry in visible) {
        final color = first.forEntry(entry, dark: dark).background;
        expect(second.forEntry(entry, dark: dark).background, color);
        expect(byName.putIfAbsent(entry.title, () => color), color);
      }
      expect(byName, hasLength(8));
      expect(byName.values.toSet(), hasLength(byName.length));
    }
  });

  test('same-week courses reuse colors only after all 12 are assigned', () {
    final base = fixture().courses.first;
    final data = ScheduleData(
      term: _term,
      courses: [
        for (var i = 0; i < 13; i++) base.copyWith(name: '课程$i', z: [9]),
      ],
      agendas: [],
    );
    final palette = SchedulePalette(data);
    final colors = data.inWeek(9).map(
      (entry) => palette.forEntry(entry, dark: false).background,
    );
    expect(colors.toSet(), hasLength(12));
  });

  test('signatures match independent HMAC vectors and null pruning', () {
    final signer = CourseSignatureService(
      key: 'EXAMPLE_COURSE_HMAC_MD5_TEST_KEY',
      appId: 'example-course-app',
    );
    expect(
      signer.sign(
        method: 'GET',
        uri: Uri.parse(
          '${CourseProtocol.baseUrl}${ApiEndpoints.scheduleQuery}?with_class_schedule=false',
        ),
        token: 'synthetic-token',
        timestamp: '1793000000',
      ),
      '335af1876e517036853426df6ca6614b',
    );
    expect(
      signer.sign(
        method: 'POST',
        uri: Uri.parse('${CourseProtocol.baseUrl}${ApiEndpoints.scheduleAdd}'),
        body: jsonEncode({
          'title': '校园',
          'ignored': null,
          'x': 1,
          'z': [1, null, 9],
        }),
        token: 'synthetic-token',
        timestamp: '1793000000',
      ),
      'ae108a68e39b22a7327ee40f1ef89f96',
    );
  });

  test('calendar retains sparse weeks, overlaps and correct year across term boundary', () {
    final data = fixture();
    expect(ScheduleCalendar.weekAt(_term, DateTime(2026, 10, 26)), 9);
    expect(ScheduleCalendar.weekAt(_term, DateTime(2026, 8, 30)), 0);
    expect(
      ScheduleCalendar.weekAt(_term, DateTime(2027, 10, 26)),
      greaterThan(20),
    );
    expect(ScheduleCalendar.dateAt(_term, 9, 3), DateTime.utc(2026, 10, 28));
    expect(data.inWeek(9).length, 3);
    expect(data.inWeek(10), isEmpty);
    expect(data.inWeek(16).single.title, '创意写作');
    expect(data.inWeek(9).where((e) => e.x == 1 && e.y == 2).length, 2);
    expect(
      () => ScheduleCalendar.start(_term.copyWith(startDate: '2026-2-30')),
      throwsFormatException,
    );
    expect(UserSchedule.fromJson(_agenda.toJson()), _agenda);
  });

  test('JWT extraction only accepts explicit student number fields', () {
    expect(
      JwtClaims.studyNumber(
        jwt({
          'auth': {'username': 'not-a-student-number'},
        }),
      ),
      isNull,
    );
    expect(
      JwtClaims.studyNumber(
        jwt({
          'auth': {'studyNumber': '001234'},
        }),
      ),
      '001234',
    );
    expect(JwtClaims.studyNumber('invalid'), isNull);
  });

  test('both logins finish before session save; password is isolated and remembered after logout', () async {
    final inspector = NetworkInspectorStore();
    final client = DioClient(
      storage,
      userAgentService: userAgentServiceForSchedule(),
      networkInspectorStore: inspector,
    );
    addTearDown(client.close);
    addTearDown(inspector.dispose);
    final token = jwt({
      'auth': {'username': 'profile-name'},
    });
    final calls = <String>[];
    client.dio.httpClientAdapter = StubAdapter((request) async {
      calls.add(request.uri.path);
      if (request.uri.host == AppConfig.activityApiHost) {
        expect(request.headers['user-sign'], isNotEmpty);
        expect(request.headers['signature'], isNull);
        if (request.method == 'POST') {
          expect(
            request.data is String
                ? jsonDecode(request.data as String)
                : request.data,
            {'openId': 'open', 'littleOpenId': ''},
          );
          return jsonResponse({'code': 0, 'data': token});
        }
        expect(request.headers['Authorization'], 'Bearer $token');
        return jsonResponse({
          'code': 0,
          'data': {
            'id': 1,
            'userId': 2,
            'openId': 'open',
            'studyNumber': '001234',
          },
        });
      }
      expect(
        request.uri.toString(),
        '${CourseProtocol.baseUrl}${ApiEndpoints.courseLogin}',
      );
      expect(jsonDecode(request.data as String), {
        'username': '001234',
        'password': ' private-password ',
      });
      expect(request.headers['Authorization'], isNull);
      expect(request.headers['user-sign'], isNull);
      expect(request.headers['User-Agent'], contains('Windows'));
      expect(request.headers['timestamp'], matches(RegExp(r'^\d{10}$')));
      expect(request.headers['signature'], matches(RegExp(r'^[a-f0-9]{32}$')));
      expect(await storage.getSession(), isNull);
      return courseResponse({'token': 'course-token'});
    });
    final repo = AuthRepository(
      client.dio,
      storage,
      scheduleRepository: ScheduleRepository(client.dio),
    );
    final result = await repo.login(
      openId: ' open ',
      password: ' private-password ',
    );
    expect(result, isA<Success<VerifiedLogin>>());
    expect(calls, [
      ApiEndpoints.login,
      ApiEndpoints.userInfo,
      ApiEndpoints.courseLogin,
    ]);
    expect((await repo.restoreSession())?.courseToken, 'course-token');
    expect((await repo.restoreSession())?.password, ' private-password ');
    final captured = inspector.records
        .map(
          (r) =>
              '${r.requestBody.content} ${r.responseBody.content} ${r.requestHeaders}',
        )
        .join();
    expect(captured, isNot(contains('private-password')));
    expect(captured, isNot(contains('course-token')));
    await repo.logout();
    expect(await storage.getSession(), isNull);
    final identity = await storage.getSavedLoginIdentity();
    expect(identity?.openId, 'open');
    expect(identity?.password, ' private-password ');
    expect(identity?.toString(), isNot(contains('password')));
  });

  for (final failure in [
    'password',
    'empty-token',
    'missing-student',
    'expired-course',
  ]) {
    test(
      'failed combined login preserves last successful credentials: $failure',
      () async {
        await storage.saveToken(
          jwtToken: 'old-pro',
          openId: 'old',
          littleOpenId: '',
          password: 'old-password',
          courseToken: 'old-course',
        );
        await storage.clearToken();
        final dio = Dio(BaseOptions(baseUrl: AppConfig.activityApiBaseUrl));
        addTearDown(() => dio.close(force: true));
        dio.httpClientAdapter = StubAdapter((r) {
          if (r.uri.host == AppConfig.activityApiHost) {
            if (r.method == 'POST') {
              return jsonResponse({'code': 0, 'data': jwt({})});
            }
            return jsonResponse({
              'code': 0,
              'data': {
                'id': 1,
                'userId': 2,
                'openId': 'open',
                if (failure != 'missing-student') 'studyNumber': '001234',
              },
            });
          }
          if (failure == 'empty-token') return courseResponse({'token': ''});
          return jsonResponse({
            'success': false,
            'code': failure == 'expired-course' ? 401 : 500,
            'message': '课表凭据错误',
            'data': {},
          });
        });
        final result = await AuthRepository(
          dio,
          storage,
          scheduleRepository: ScheduleRepository(dio),
        ).login(openId: 'open', password: 'new-password');
        expect(result, isA<Failure<VerifiedLogin>>());
        expect(await storage.getToken(), isNull);
        expect((await storage.getSavedLoginIdentity())?.openId, 'old');
        expect(
          (await storage.getSavedLoginIdentity())?.password,
          'old-password',
        );
      },
    );
  }

  test(
    'legacy identity restores OpenId without reusing LittleOpenId as password',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        TokenStorage.savedIdentityKey: jsonEncode({
          'openId': 'legacy',
          'littleOpenId': 'legacy-little',
        }),
      });
      final saved = await storage.getSavedLoginIdentity();
      expect(saved?.openId, 'legacy');
      expect(saved?.password, '');
    },
  );

  test('course business/HTTP expiration never invalidates Pro token', () async {
    await storage.saveToken(
      jwtToken: 'pro-token',
      openId: 'open',
      littleOpenId: '',
      password: 'pw',
      courseToken: 'course-token',
    );
    final client = DioClient(
      storage,
      userAgentService: userAgentServiceForSchedule(),
    );
    addTearDown(client.close);
    for (final status in [200, 401]) {
      client.dio.httpClientAdapter = StubAdapter((request) {
        expect(request.headers['Authorization'], 'course-token');
        expect(request.headers['user-sign'], isNull);
        expect(request.headers['signature'], isNotEmpty);
        return jsonResponse({
          'success': false,
          'code': 401,
          'message': '课表过期',
          'data': {},
        }, status: status);
      });
      await expectLater(
        ScheduleRepository(client.dio).load('course-token'),
        throwsA(isA<ApiException>()),
      );
      expect(await storage.getToken(), 'pro-token');
      expect(client.unauthorized.value, 0);
    }
  });

  test('repository reads documented shapes, empty arrays and rejects malformed coordinates', () async {
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    var bad = false;
    dio.httpClientAdapter = StubAdapter((r) {
      if (r.uri.path == ApiEndpoints.courseTermBegin) {
        return courseResponse(_term.toJson());
      }
      if (r.uri.path == ApiEndpoints.courseQuery) {
        return courseResponse({
          'course': bad
              ? [fixture().courses.first.copyWith(x: 0).toJson()]
              : [],
        });
      }
      expect(r.uri.query, 'with_class_schedule=false');
      return courseResponse({
        'schedule': [
          {'schedule_type': 'unknown', 'schedule': {}},
        ],
      });
    });
    final repo = ScheduleRepository(dio);
    expect((await repo.load('course')).entries, isEmpty);
    bad = true;
    await expectLater(repo.load('course'), throwsA(isA<ApiException>()));
  });

  test('mutations are single flight, refresh after success, and require reconciliation after uncertain writes', () async {
    final repo = _RepositoryFixture();
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_AuthFixture.new),
        scheduleRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.future);
    await container.read(scheduleProvider.future);
    final notifier = container.read(scheduleProvider.notifier);
    repo.pending = Completer<void>();
    final item = _agenda.copyWith(x: 2);
    final first = notifier.save(item, creating: true);
    await expectLater(
      notifier.save(item, creating: true),
      throwsA(isA<ApiException>()),
    );
    expect(repo.writes, 1);
    repo.pending!.complete();
    await first;
    expect(repo.loads, 2);
    await expectLater(
      notifier.save(_agenda, creating: true),
      throwsA(isA<ApiException>()),
    );
    expect(repo.writes, 1); // local user-schedule overlap is rejected.
    repo.failWrite = true;
    await expectLater(
      notifier.save(item, creating: true),
      throwsA(isA<ApiException>()),
    );
    await expectLater(
      notifier.save(item, creating: true),
      throwsA(isA<ApiException>()),
    );
    expect(repo.writes, 2);
    await notifier.refresh();
    repo.failWrite = false;
    await notifier.save(item, creating: true);
    expect(repo.writes, 3);
  });

  test('add/update/delete use documented fields and methods without automatic replays', () async {
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    final requests = <String>[];
    dio.httpClientAdapter = StubAdapter((request) {
      requests.add('${request.method} ${request.uri.path}');
      if (request.method == 'POST') {
        final body = request.data as Map<String, dynamic>;
        expect(body['x'], 3);
        expect(body['y'], 4);
        expect(body['z'], [9, 11]);
        expect(body['title'], '书院读书会');
        expect(
          body.containsKey('schedule_id'),
          request.uri.path.endsWith('update'),
        );
      }
      return courseResponse({});
    });
    final repo = ScheduleRepository(dio);
    await repo.save('token', _agenda, creating: true);
    await repo.save('token', _agenda, creating: false);
    await repo.delete('token', _agenda.id);
    expect(requests, [
      'POST ${ApiEndpoints.scheduleAdd}',
      'POST ${ApiEndpoints.scheduleUpdate}',
      'GET ${ApiEndpoints.scheduleDeletePrefix}/42',
    ]);
  });

  test(
    'an old write never reloads or replaces a newer login session',
    () async {
      final repo = _RepositoryFixture();
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(_AuthFixture.new),
          scheduleRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      await container.read(scheduleProvider.future);
      repo.pending = Completer<void>();
      final pending = container
          .read(scheduleProvider.notifier)
          .save(_agenda.copyWith(x: 2), creating: true);
      (container.read(authProvider.notifier) as _AuthFixture).setSession(
        _session.copyWith(jwtToken: 'new-pro', courseToken: 'new-course'),
      );
      await container.read(scheduleProvider.future);
      expect(repo.loads, 2);
      repo.pending!.complete();
      await pending;
      expect(repo.loads, 2);
      expect(
        container.read(authProvider).asData?.value?.courseToken,
        'new-course',
      );
    },
  );

  test(
    'successful write with failed reload preserves confirmed success',
    () async {
      final repo = _RepositoryFixture();
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(_AuthFixture.new),
          scheduleRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      await container.read(scheduleProvider.future);
      repo.failLoad = true;
      await container
          .read(scheduleProvider.notifier)
          .save(_agenda.copyWith(x: 2), creating: true);
      expect(repo.writes, 1);
      expect(
        (container.read(scheduleProvider).error as ApiException).message,
        contains('操作已成功'),
      );
      repo.failLoad = false;
      await container.read(scheduleProvider.notifier).refresh();
      expect(container.read(scheduleProvider).hasValue, isTrue);
      expect(repo.writes, 1);
    },
  );

  Future<void> mount(
    WidgetTester tester, {
    ThemeMode mode = ThemeMode.light,
    ScheduleNotifier Function()? factory,
    MemoryRegistrationPreferences? preferences,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_AuthFixture.new),
          scheduleProvider.overrideWith(factory ?? _ScheduleFixture.new),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(
              preferences: preferences ?? MemoryRegistrationPreferences(),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const RepaintBoundary(
            key: Key('scheduleCapture'),
            child: SchedulePage(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('course colors match in the week, overlaps, detail and agenda', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await mount(tester, mode: ThemeMode.system);
    await tester.pumpAndSettle();

    Future<void> selectWeek(int week) async {
      final button = find.text('第$week周');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    final weekCell = find.byKey(const ValueKey('schedule-cell-1-2'));
    final course = find.text('创意写作');
    final courseCard = find.ancestor(
      of: course,
      matching: find.byType(ScheduleEntryCard),
    );
    await selectWeek(2);
    final light = tester.widget<ScheduleEntryCard>(courseCard).colors;
    final accent = find.descendant(
      of: courseCard,
      matching: find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == light.accent,
      ),
    );
    expect(tester.getSize(accent).width, 3);
    expect(tester.getSize(accent).height, tester.getSize(courseCard).height);
    expect(tester.getTopLeft(accent), tester.getTopLeft(courseCard));
    expect(tester.widget<Text>(course).style?.color, light.foreground);
    expect(
      tester.widget<Text>(find.text('仁者楼204')).style?.color,
      light.foreground,
    );

    await selectWeek(9);
    await tester.tap(weekCell);
    await tester.pumpAndSettle();
    expect(tester.widget<ScheduleEntryCard>(courseCard).colors, same(light));
    await tester.tap(course);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(course).style?.color, light.foreground);
    final caption = find.text('本学期课程安排');
    expect(
      tester.widget<Text>(caption).style?.color,
      AppTheme.light.extension<ProtoTokens>()!.scheduleDetailCaption,
    );
    void expectDetailTop(ThemeData theme) {
      final tokens = theme.extension<ProtoTokens>()!;
      final top = find.ancestor(
        of: course,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).color ==
                  tokens.scheduleDetailTopFill,
        ),
      );
      expect(top, findsOneWidget);
      final decoration =
          tester.widget<Container>(top).decoration! as BoxDecoration;
      final divider = (decoration.border! as Border).bottom;
      expect(divider.color, tokens.scheduleDetailTopBorder);
      expect(divider.color.a, 1);
      expect(divider.color, isNot(decoration.color));
    }
    expectDetailTop(AppTheme.light);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expectDetailTop(AppTheme.dark);
    expect(
      tester.widget<Text>(caption).style?.color,
      AppTheme.dark.extension<ProtoTokens>()!.scheduleDetailCaption,
    );
    const darkText = Color(0xFFFFE3BA);
    expect(tester.widget<Text>(course).style?.color, darkText);
    final dismiss = tester.element(find.text('知道了'));
    expect(DefaultTextStyle.of(dismiss).style.color, darkText);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('schedule-agenda-tab')));
    await tester.pumpAndSettle();
    final dark = tester.widget<ScheduleEntryCard>(courseCard).colors;
    expect(dark.foreground, darkText);
    expect(dark.background, const Color(0xFF473827));
    expect(find.text('书院读书会 · 个人日程'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (view, size, data) in [
    ('week', const Size(360, 804), typicalWeekFixture()),
    ('week', const Size(390, 844), compactFixture()),
    ('agenda', const Size(1280, 800), compactFixture()),
  ]) {
    testWidgets('$view at $size moves below the refresh prompt and returns', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      if (size.width == 360) {
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        addTearDown(tester.view.resetPadding);
      }
      final fixture = _RefreshFixture(data);
      await mount(tester, factory: () => fixture);
      await tester.ensureVisible(find.text('第9周'));
      await tester.tap(find.text('第9周'));
      if (view == 'agenda') {
        await tester.tap(find.byKey(const ValueKey('schedule-agenda-tab')));
      }
      await tester.pumpAndSettle();

      final viewport = find.byKey(const ValueKey('schedule-content-scroll'));
      final content = view == 'week'
          ? find.byKey(const ValueKey('schedule-cell-7-6'))
          : find.text('周一 10月26日');
      final viewportRect = tester.getRect(viewport);
      final contentRect = tester.getRect(content);
      if (view == 'week') {
        final scrollable = find.descendant(
          of: viewport,
          matching: find.byType(Scrollable),
        );
        final extent = tester
            .state<ScrollableState>(scrollable)
            .position
            .maxScrollExtent;
        if (size.width == 390) expect(extent, closeTo(0, 0.1));
        expect(
          contentRect.bottom - extent,
          closeTo(viewportRect.bottom - 12, 0.1),
        );
        expect(
          viewportRect.bottom,
          tester.getTopLeft(find.byType(AppNavigation)).dy,
        );
      }

      double expectShift(String label) {
        final prompt = find.text(label);
        expect(prompt, findsOneWidget);
        final shiftedViewport = tester.getRect(viewport);
        final distance = shiftedViewport.top - viewportRect.top;
        expect(distance, greaterThan(0));
        expect(tester.getRect(prompt).bottom, lessThan(shiftedViewport.top));
        expect(
          tester.getRect(content),
          rectMoreOrLessEquals(contentRect.shift(Offset(0, distance))),
        );
        expect(shiftedViewport.bottom, closeTo(viewportRect.bottom, 0.1));
        return distance;
      }

      final gesture = await tester.startGesture(viewportRect.center);
      await gesture.moveBy(const Offset(0, 45));
      await tester.pump();
      final firstPull = expectShift('下拉刷新');
      await gesture.moveBy(const Offset(0, 85));
      await tester.pump();
      final fullPull = expectShift('松开刷新');
      expect(fullPull, greaterThan(firstPull));
      await gesture.moveBy(const Offset(0, -24));
      await tester.pump();
      expect(expectShift('下拉刷新'), lessThan(fullPull));
      await gesture.moveBy(const Offset(0, 60));
      await tester.pump();
      expectShift('松开刷新');

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(fixture.loads, 2);
      expectShift('正在刷新');

      fixture.result.complete(data);
      await tester.pumpAndSettle();
      expect(find.text('正在刷新'), findsNothing);
      expect(tester.getRect(viewport), viewportRect);
      expect(tester.getRect(content), contentRect);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'weekly grid swipes in both directions and fills available height',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1000);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await mount(tester, factory: _CompactFixture.new);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('第9周'));
      await tester.tap(find.text('第9周'));
      await tester.pumpAndSettle();

      int displayedWeek() =>
          tester.widget<ScheduleWeekTable>(find.byType(ScheduleWeekTable)).week;
      expect(displayedWeek(), 9);
      final grid = find.byType(ScheduleWeekTable);
      final courseFills = <String, int>{};
      for (final tile in tester.widgetList<ScheduleTile>(
        find.descendant(of: grid, matching: find.byType(ScheduleTile)),
      )) {
        if (tile.entry.agenda != null) continue;
        final fill = tile.colors.background.toARGB32();
        expect(courseFills.putIfAbsent(tile.entry.title, () => fill), fill);
      }
      expect(courseFills.length, greaterThan(5));
      final dividers = find.descendant(
        of: grid,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox &&
              widget.width == double.infinity &&
              widget.child is CustomPaint,
        ),
      );
      expect(dividers, findsNWidgets(2));
      for (final divider in tester.renderObjectList(dividers)) {
        expect(
          divider,
          paints
            ..rect(rect: const Rect.fromLTWH(0, 0, 4, 0.5))
            ..rect(rect: const Rect.fromLTWH(6, 0, 4, 0.5)),
        );
      }
      final scroll = find.byKey(const ValueKey('schedule-content-scroll'));
      final last = find.byKey(const ValueKey('schedule-cell-7-6'));
      expect(
        tester.getBottomRight(last).dy,
        closeTo(tester.getBottomRight(scroll).dy - 12, 1),
      );

      await tester.dragFrom(tester.getCenter(grid), const Offset(-250, 0));
      await tester.pumpAndSettle();
      expect(displayedWeek(), 10);
      expect(
        tester.widget<Text>(find.text('第10周')).style?.fontWeight,
        FontWeight.w700,
      );
      await tester.dragFrom(tester.getCenter(grid), const Offset(250, 0));
      await tester.pumpAndSettle();
      expect(displayedWeek(), 9);
      expect(
        tester.widget<Text>(find.text('第9周')).style?.fontWeight,
        FontWeight.w700,
      );
      for (final width in [1440.0, 320.0, 1150.0, 390.0]) {
        tester.view.physicalSize = Size(width, 844);
        await tester.pumpAndSettle();
        expect(displayedWeek(), 9, reason: 'width $width');
        expect(
          tester.widget<Text>(find.text('第9周')).style?.fontWeight,
          FontWeight.w700,
        );
      }
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: scroll, matching: find.byType(Scrollable)),
          )
          .position;
      expect(position.maxScrollExtent, closeTo(0, 0.1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('adjacent week highlights track a held swipe and its return', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, factory: _CompactFixture.new, mode: ThemeMode.dark);
    await tester.pumpAndSettle();
    final selected = find.text('第9周');
    await tester.ensureVisible(selected);
    await tester.tap(selected);
    await tester.pumpAndSettle();

    final pager = find.byType(PageView);
    final controller = tester.widget<PageView>(pager).controller!;
    final tokens = tester.element(selected).protoTokens;

    Color fillOf(int week) => tester
        .widget<Material>(
          find
              .ancestor(
                of: find.text('第$week周'),
                matching: find.byType(Material),
              )
              .first,
        )
        .color!;

    void expectProgress(int neighbor, double progress) {
      final alpha = tokens.scheduleWeekActiveFill.a;
      expect(fillOf(9).a, closeTo(alpha * (1 - progress), 0.001));
      expect(fillOf(neighbor).a, closeTo(alpha * progress, 0.001));
      expect(
        tester.widget<Text>(find.text('第$neighbor周')).style?.color,
        isSameColorAs(
          Color.lerp(
            tokens.scheduleWeekText,
            tokens.scheduleWeekActiveText,
            progress,
          )!,
        ),
      );
    }

    for (final direction in [1, -1]) {
      final neighbor = 9 + direction;
      final gesture = await tester.startGesture(tester.getCenter(pager));
      await gesture.moveBy(Offset(-100.0 * direction, 0));
      await gesture.moveBy(Offset(-110.0 * direction, 0));
      await tester.pump();
      final advanced = (controller.page! - 8).abs();
      expect(advanced, allOf(greaterThan(0.15), lessThan(0.5)));
      expectProgress(neighbor, advanced);

      await gesture.moveBy(Offset(45.0 * direction, 0));
      await tester.pump();
      final retracted = (controller.page! - 8).abs();
      expect(retracted, allOf(greaterThan(0), lessThan(advanced)));
      expectProgress(neighbor, retracted);

      await gesture.moveBy(Offset(-160.0 * direction, 0));
      await tester.pump();
      final pastHalfway = (controller.page! - 8).abs();
      expect(pastHalfway, allOf(greaterThan(0.5), lessThan(1)));
      expectProgress(neighbor, pastHalfway);

      await gesture.moveBy(Offset(85.0 * direction, 0));
      await tester.pump();
      final returning = (controller.page! - 8).abs();
      expect(returning, allOf(greaterThan(0), lessThan(0.5)));
      expectProgress(neighbor, returning);

      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(controller.page, 8);
      expectProgress(neighbor, 0);
    }
  });

  testWidgets('a long classroom fits above navigation or scrolls in the grid', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await mount(tester, factory: _LongLocationFixture.new);
    await tester.pumpAndSettle();
    final week = find.text('第9周');
    await tester.ensureVisible(week);
    await tester.tap(week);
    await tester.pumpAndSettle();

    final location = find.text(_LongLocationFixture.location);
    final cell = find.ancestor(
      of: location,
      matching: find.byType(ScheduleTile),
    );
    final bounds = tester.getRect(cell);
    final textBounds = tester.getRect(location);
    final locationText = tester.widget<Text>(location);
    expect(locationText.maxLines, isNull);
    expect(locationText.textAlign, TextAlign.center);
    expect(textBounds.center.dx, closeTo(bounds.center.dx, 0.1));
    expect(textBounds.top, greaterThan(bounds.top));
    expect(textBounds.bottom, lessThan(bounds.bottom));
    expect(bounds.height, greaterThan(68));

    final viewport = find.byKey(const ValueKey('schedule-content-scroll'));
    final scrollable = find.descendant(
      of: viewport,
      matching: find.byType(Scrollable),
    );
    final navigation = find.byType(AppNavigation);
    final last = find.byKey(const ValueKey('schedule-cell-7-6'));
    ScrollPosition position() =>
        tester.state<ScrollableState>(scrollable).position;

    expect(position().maxScrollExtent, closeTo(0, 0.1));
    expect(tester.getRect(viewport).bottom, tester.getRect(navigation).top);
    expect(
      tester.getRect(last).bottom,
      closeTo(tester.getRect(navigation).top - 12, 0.1),
    );

    tester.view.physicalSize = const Size(320, 530);
    await tester.pumpAndSettle();
    expect(position().maxScrollExtent, greaterThan(0));
    expect(tester.getRect(viewport).bottom, tester.getRect(navigation).top);
    expect(last.hitTestable(), findsNothing);
    position().jumpTo(position().maxScrollExtent);
    await tester.pumpAndSettle();
    expect(last.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(last).bottom,
      closeTo(tester.getRect(navigation).top - 12, 0.1),
    );
    expect(tester.takeException(), isNull);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('week layout and agenda preserve entries: ${mode.name}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await mount(tester, mode: mode, factory: _CompactFixture.new);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('第9周'));
      await tester.tap(find.text('第9周'));
      await tester.pumpAndSettle();
      expect(find.text('第1学期·共 16 周'), findsOneWidget);
      final currentButton = find.byKey(
        const ValueKey('schedule-return-current'),
      );
      // 08 周条无上一周/下一周 chevron，只有周条 +“本周”按钮。
      expect(currentButton, findsOneWidget);
      for (final size in [
        const Size(320, 568),
        const Size(390, 844),
        const Size(1200, 900),
        for (var width = 320; width <= 1200; width += 40)
          Size(width.toDouble(), 800),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        for (var day = 1; day <= 7; day++) {
          for (var slot = 1; slot <= 6; slot++) {
            final rect = tester.getRect(
              find.byKey(ValueKey('schedule-cell-$day-$slot')),
            );
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(size.width + .1));
          }
        }
        expect(tester.takeException(), isNull, reason: '$size');
      }
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(320, 800);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'large text');
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      final mainScroll = find
          .descendant(
            of: find.byKey(const ValueKey('schedule-content-scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(mainScroll).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('第9周'));
      await tester.tap(find.text('第9周'));
      await tester.pumpAndSettle();
      final overlapping = find.descendant(
        of: find.byKey(const ValueKey('schedule-cell-1-2')),
        matching: find.byWidgetPredicate(
          (widget) => widget is ScheduleTile && widget.entry.title == '创意写作',
        ),
      );
      await tester.ensureVisible(overlapping);
      await tester.tap(overlapping);
      await tester.pumpAndSettle();
      expect(find.text('跨专业选修课程：校园影像创作与文化研究'), findsWidgets);
      await tester.tap(find.text('跨专业选修课程：校园影像创作与文化研究').last);
      await tester.pumpAndSettle();
      expect(find.text('艺术中心三楼多功能教室'), findsWidgets);
      // 08 课程详情脚是“知道了”（旧“关闭”已随 AlertDialog 详情页移除）。
      await tester.tap(find.text('知道了'));
      await tester.pumpAndSettle();
      final pageScroll = find
          .descendant(
            of: find.byKey(const ValueKey('schedule-content-scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(pageScroll).position.jumpTo(0);
      await tester.pumpAndSettle();
      final agendaTab = find.byKey(const ValueKey('schedule-agenda-tab'));
      await tester.ensureVisible(agendaTab);
      await tester.tap(agendaTab);
      await tester.pumpAndSettle();
      final dayCount = find.byKey(const ValueKey('schedule-day-count-1'));
      final agendaCard = find
          .ancestor(of: find.text('创意写作'), matching: find.byType(Material))
          .first;
      expect(
        tester.getTopRight(dayCount).dx,
        closeTo(tester.getTopRight(agendaCard).dx, 1),
      );
      expect(find.text('周一 10月26日'), findsWidgets);
      expect(find.text('周日 11月1日'), findsWidgets);
      expect(find.text('书院读书会 · 个人日程'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  // 日程列表独立滚动（用户 2026-11-20）：切到日程视图后向下滚列表，
  // 标题/视图切换/周条不动，只有列表内容上移。
  testWidgets('agenda list scrolls independently of the header', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await mount(tester, factory: _CompactFixture.new);
    await tester.pumpAndSettle();
    // 夹具的“今天”在第 9 周（10 月 26 日–11 月 1 日）：先切到第 9 周，
    // 再进日程视图，否则列表显示的是当前周、找不到周日 11 月 1 日。
    await tester.ensureVisible(find.text('第9周'));
    await tester.tap(find.text('第9周'));
    await tester.pumpAndSettle();
    final agendaTab = find.byKey(const ValueKey('schedule-agenda-tab'));
    await tester.ensureVisible(agendaTab);
    await tester.tap(agendaTab);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('周日 11月1日'),
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('schedule-content-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('我的日程'), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-agenda-tab')), findsOneWidget);
    expect(find.text('周日 11月1日'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('teaching weeks are the maximum school course week only', () {
    final data = fixture();
    expect(data.teachingWeeks, 16);
    expect(
      ScheduleData(term: _term, courses: [], agendas: [_agenda]).teachingWeeks,
      isNull,
    );
    expect(
      ScheduleData(
        term: _term,
        courses: [data.courses.first],
        agendas: [
          _agenda.copyWith(z: [30]),
        ],
      ).lastWeek,
      30,
    );
  });

  testWidgets('explicit loading state', (tester) async {
    await mount(tester, factory: _PendingFixture.new);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('explicit empty state', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    await mount(tester, factory: _EmptyFixture.new);
    expect(find.text('教学周数待确认'), findsNothing);
    // 08 学期行拆成标题 + 副标题；无课程时不显示“共 N 周”。
    expect(find.text('26/27 学年'), findsOneWidget);
    expect(find.text('第1学期'), findsOneWidget);
    // 08 统计是数值与标签分开的两行：三项均为 0。
    expect(find.text('0'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
  testWidgets('explicit error state', (tester) async {
    await mount(tester, factory: _ErrorFixture.new);
    await tester.pumpAndSettle();
    expect(find.text('网络连接失败'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
