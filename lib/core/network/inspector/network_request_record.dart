import 'package:freezed_annotation/freezed_annotation.dart';

part 'network_request_record.freezed.dart';
part 'network_request_record.g.dart';

enum NetworkRequestStatus {
  pending,
  success,
  httpError,
  networkError,
  timeout,
  cancelled,
  parseError,
  unknownError,
}

enum NetworkPayloadType { empty, json, form, text, multipart, binary }

@Freezed(toStringOverride: false)
abstract class NetworkPayload with _$NetworkPayload {
  const factory NetworkPayload({
    required NetworkPayloadType type,
    @Default('') String content,
    @Default(false) bool truncated,
    @Default(0) int size,
  }) = _NetworkPayload;

  factory NetworkPayload.fromJson(Map<String, dynamic> json) =>
      _$NetworkPayloadFromJson(json);
}

@Freezed(toStringOverride: false)
abstract class NetworkRequestRecord with _$NetworkRequestRecord {
  const NetworkRequestRecord._();

  const factory NetworkRequestRecord({
    required String id,
    required String method,
    required String url,
    required String host,
    required String path,
    required Map<String, Object?> queryParameters,
    required Map<String, String> requestHeaders,
    required NetworkPayload requestBody,
    required Map<String, String> responseHeaders,
    required NetworkPayload responseBody,
    required NetworkRequestStatus status,
    required DateTime startedAt,
    DateTime? completedAt,
    int? statusCode,
    @Default(false) bool success,
    @Default(0) int requestSize,
    @Default(0) int responseSize,
    String? error,
    String? errorType,
    String? contentType,
  }) = _NetworkRequestRecord;

  factory NetworkRequestRecord.fromJson(Map<String, dynamic> json) =>
      _$NetworkRequestRecordFromJson(json);

  Duration? get duration => completedAt?.difference(startedAt);
}
