import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../models/profile_scores.dart';

typedef ScoreRequest = ({CancelToken cancel, bool Function(String?) guard});

class ProfileScoresRepository {
  const ProfileScoresRepository(this._dio);

  final Dio _dio;

  Future<ScoreOverview> overview(ScoreRequest request) => _request(
    ApiEndpoints.scoresOverview,
    request,
    ScoreOverview.fromJson,
  );

  Future<bool> isUnlocked(ScoreBoard board, ScoreRequest request) => _request(
    ApiEndpoints.questionnaireStatus,
    request,
    (json) => questionnaireFilled(json['isFilling']),
    query: {'plate': board.plate},
  );

  Future<PointSummary> summary(ScoreBoard board, ScoreRequest request) =>
      _request(
        switch (board) {
          ScoreBoard.perfection => ApiEndpoints.scoresPerfectionSummary,
          ScoreBoard.career => ApiEndpoints.scoresCareerSummary,
          ScoreBoard.classroom => ApiEndpoints.scoresClassroomSummary,
          ScoreBoard.fitness => throw ArgumentError.value(board),
        },
        request,
        PointSummary.fromJson,
      );

  Future<PointPage> points(
    ScoreBoard board, {
    required String id,
    required String type,
    required int page,
    required ScoreRequest request,
  }) {
    final (path, idField) = switch (board) {
      ScoreBoard.perfection => (
        ApiEndpoints.scoresPerfectionDetail,
        'perfectionIntegralId',
      ),
      ScoreBoard.career => (
        ApiEndpoints.scoresCareerDetail,
        'createIntegralId',
      ),
      ScoreBoard.classroom => (
        ApiEndpoints.scoresClassroomDetail,
        'courseIntegralId',
      ),
      ScoreBoard.fitness => throw ArgumentError.value(board),
    };
    return _request(
      path,
      request,
      PointPage.fromJson,
      body: {
        'plate': board.plate.toString(),
        'current': page,
        'size': PointPage.pageSize,
        'type': type,
        idField: id,
      },
    );
  }

  Future<List<FitnessYear>> fitness(ScoreRequest request) => _request(
    ApiEndpoints.scoresFitness,
    request,
    (json) =>
        scoreObjects(json['list'])
            .map(FitnessYear.fromJson)
            .where((item) => item.year != null)
            .toList()
          ..sort((a, b) => b.year!.compareTo(a.year!)),
  );

  Future<T> _request<T>(
    String path,
    ScoreRequest session,
    T Function(Map<String, dynamic>) parse, {
    Map<String, Object>? query,
    Map<String, Object>? body,
  }) async {
    try {
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: body,
        queryParameters: query,
        cancelToken: session.cancel,
        options: Options(
          method: body == null ? 'GET' : 'POST',
          extra: {AuthInterceptor.tokenGuardKey: session.guard},
        ),
      );
      final envelope = response.data;
      final code = scoreNumber(envelope?['code'])?.toInt();
      if (code == null) throw const FormatException();
      if (code != 0) {
        throw ApiException(
          scoreText(envelope?['message']) ?? '成绩加载失败，请重试。',
          code: code,
        );
      }
      final data = envelope?['data'];
      if (data is! Map<String, dynamic>) throw const FormatException();
      return parse(data);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    } on FormatException {
      throw const ApiException('成绩数据格式异常，请重试。');
    } on TypeError {
      throw const ApiException('成绩数据格式异常，请重试。');
    }
  }
}
