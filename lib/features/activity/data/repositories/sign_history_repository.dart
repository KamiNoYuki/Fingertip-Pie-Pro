import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/auth_interceptor.dart';
import '../models/sign_display_status.dart';

class SignHistoryRecord {
  const SignHistoryRecord({
    required this.activityId,
    required this.name,
    required this.beginTime,
    required this.siteName,
    required this.signedNumber,
    required this.signNumber,
    required this.signOutNumber,
  });
  final Object activityId;
  final String name, beginTime, siteName;
  final int? signedNumber, signNumber, signOutNumber;
  factory SignHistoryRecord.fromJson(Map<String, dynamic> json) {
    final id = json['activityId'];
    if (id is! int && (id is! String || id.isEmpty)) {
      throw const FormatException('activityId');
    }
    int? number(Object? value) => value is int ? value : int.tryParse('$value');
    return SignHistoryRecord(
      activityId: id!,
      name: '${json['name'] ?? ''}',
      beginTime: '${json['beginTime'] ?? ''}',
      siteName: '${json['siteName'] ?? ''}',
      signedNumber: number(json['signedNumber']),
      signNumber: number(json['signNumber']),
      signOutNumber: number(json['signOutNumber']),
    );
  }
}

class SignHistoryPageResult {
  const SignHistoryPageResult({required this.records, this.total});

  final List<SignHistoryRecord> records;

  /// Null means the response did not contain a usable total.
  final int? total;
}

class SignBatch {
  const SignBatch({
    required this.name,
    required this.beginTime,
    required this.endTime,
    required this.statusName,
    this.id,
    this.signStatus,
    this.displaySignStatus,
  });
  final String name, beginTime, endTime, statusName;
  final int? id, signStatus;

  /// Display-only parsing must not change the stricter result-recovery query.
  final int? displaySignStatus;
  factory SignBatch.fromJson(Map<String, dynamic> json) => SignBatch(
    name: '${json['name'] ?? ''}',
    beginTime: '${json['beginTime'] ?? ''}',
    endTime: '${json['endTime'] ?? ''}',
    statusName: '${json['signStatusName'] ?? ''}',
    id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}'),
    signStatus: json['signStatus'] is int ? json['signStatus'] as int : null,
    displaySignStatus: parseSignDisplayStatus(json['signStatus']),
  );
}

class SignHistoryRepository {
  const SignHistoryRepository(this._dio);
  final Dio _dio;
  Future<SignHistoryPageResult> history(
    int page, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    final data = await _post(
      ApiEndpoints.signHistoryPage,
      {'current': page, 'size': 10},
      cancelToken: cancelToken,
      tokenGuard: tokenGuard,
    );
    if (data is! Map || data['records'] is! List) {
      throw const ApiException('签到记录格式异常，请稍后重试。');
    }
    try {
      final records = (data['records'] as List)
          .map(
            (e) =>
                SignHistoryRecord.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      final rawTotal = data['total'];
      final total = rawTotal is int ? rawTotal : null;
      return SignHistoryPageResult(
        records: records,
        total:
            total != null &&
                total >= 0 &&
                (records.isEmpty || total >= (page - 1) * 10 + records.length)
            ? total
            : null,
      );
    } catch (_) {
      throw const ApiException('签到记录格式异常，请稍后重试。');
    }
  }

  Future<List<SignBatch>> batches(
    Object activityId,
    int type, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    final data = await _post(
      ApiEndpoints.signHistoryButtons,
      {'activityId': activityId, 'type': type},
      cancelToken: cancelToken,
      tokenGuard: tokenGuard,
    );
    if (data is! List) throw const ApiException('批次记录格式异常，请稍后重试。');
    try {
      return data
          .map((e) => SignBatch.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      throw const ApiException('批次记录格式异常，请稍后重试。');
    }
  }

  Future<Object?> _post(
    String path,
    Map<String, Object> data, {
    CancelToken? cancelToken,
    bool Function(String?)? tokenGuard,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        cancelToken: cancelToken,
        options: tokenGuard == null
            ? null
            : Options(extra: {AuthInterceptor.tokenGuardKey: tokenGuard}),
      );
      final body = response.data;
      if (body == null || body['code'] != 0) {
        throw ApiException(
          '${body?['message'] ?? '请求失败，请稍后重试。'}',
          code: body?['code'] is int ? body!['code'] as int : null,
        );
      }
      return body['data'];
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
