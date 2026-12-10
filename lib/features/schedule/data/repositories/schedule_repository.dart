import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../../../../core/network/course_protocol.dart';
import '../../domain/schedule_calendar.dart';
import '../models/schedule_models.dart';

class ScheduleRepository {
  const ScheduleRepository(this._dio);
  final Dio _dio;

  Future<String> login({
    required String studentNumber,
    required String password,
  }) async {
    final data = await _request(
      ApiEndpoints.courseLogin,
      body: {'username': studentNumber, 'password': password},
    );
    final token = data['token'];
    if (token is! String || token.trim().isEmpty) {
      throw const ApiException('课表服务未返回有效令牌，请重试。');
    }
    return token;
  }

  Future<ScheduleData> load(String token) async {
    final responses = await Future.wait([
      _request(ApiEndpoints.courseTermBegin, token: token),
      _request(ApiEndpoints.courseQuery, token: token),
      _request(
        '${ApiEndpoints.scheduleQuery}?with_class_schedule=false',
        token: token,
      ),
    ]);
    try {
      final courses = (responses[1]['course'] as List).map((e) {
        final c = SchoolCourse.fromJson(e as Map<String, dynamic>);
        _coordinates(c.x, c.y, c.z);
        return c;
      }).toList();
      final agendas = <UserSchedule>[];
      for (final item in responses[2]['schedule'] as List) {
        if (item is! Map<String, dynamic>) throw const FormatException();
        // Unknown sources must not be interpreted as editable user schedules.
        if (item['schedule_type'] != 'user') continue;
        final s = UserSchedule.fromJson(
          item['schedule'] as Map<String, dynamic>,
        );
        _coordinates(s.x, s.y, s.z);
        agendas.add(s);
      }
      return ScheduleData(
        term: TermInfo.fromJson(responses[0]),
        courses: courses,
        agendas: agendas,
      );
    } catch (_) {
      throw const ApiException('课表数据格式异常，请刷新后重试。');
    }
  }

  Future<void> save(
    String token,
    UserSchedule schedule, {
    required bool creating,
  }) async {
    _coordinates(schedule.x, schedule.y, schedule.z);
    final body = schedule.toJson();
    if (creating) body.remove('schedule_id');
    await _request(
      creating ? ApiEndpoints.scheduleAdd : ApiEndpoints.scheduleUpdate,
      token: token,
      body: body,
    );
  }

  Future<void> delete(String token, int id) async {
    await _request('${ApiEndpoints.scheduleDeletePrefix}/$id', token: token);
  }

  void _coordinates(int x, int y, List<int> z) {
    if (x < 1 || x > 7 || y < 1 || y > 6 || z.any((w) => w < 1)) {
      throw const FormatException('课表坐标无法显示');
    }
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    try {
      final options = Options(
        extra: {
          AuthInterceptor.requiresAuthKey: false,
          CourseProtocol.tokenKey: ?token,
        },
      );
      final response = body == null
          ? await _dio.get<Map<String, dynamic>>(
              '${CourseProtocol.baseUrl}$path',
              options: options,
            )
          : await _dio.post<Map<String, dynamic>>(
              '${CourseProtocol.baseUrl}$path',
              data: body,
              options: options,
            );
      final json = response.data;
      if (json == null || json['code'] is! int || json['success'] is! bool) {
        throw const FormatException();
      }
      final code = json['code'] as int;
      if (code != 200 || json['success'] != true) {
        throw ApiException(
          json['message'] is String ? json['message'] as String : '课表请求失败，请重试。',
          code: code,
        );
      }
      return json['data'] as Map<String, dynamic>;
    } on ApiException {
      rethrow;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    } catch (_) {
      throw const ApiException('课表服务返回的数据格式异常，请重试。');
    }
  }
}
