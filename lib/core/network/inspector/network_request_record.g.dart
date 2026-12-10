// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'network_request_record.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_NetworkPayload _$NetworkPayloadFromJson(Map<String, dynamic> json) =>
    _NetworkPayload(
      type: $enumDecode(_$NetworkPayloadTypeEnumMap, json['type']),
      content: json['content'] as String? ?? '',
      truncated: json['truncated'] as bool? ?? false,
      size: (json['size'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$NetworkPayloadToJson(_NetworkPayload instance) =>
    <String, dynamic>{
      'type': _$NetworkPayloadTypeEnumMap[instance.type]!,
      'content': instance.content,
      'truncated': instance.truncated,
      'size': instance.size,
    };

const _$NetworkPayloadTypeEnumMap = {
  NetworkPayloadType.empty: 'empty',
  NetworkPayloadType.json: 'json',
  NetworkPayloadType.form: 'form',
  NetworkPayloadType.text: 'text',
  NetworkPayloadType.multipart: 'multipart',
  NetworkPayloadType.binary: 'binary',
};

_NetworkRequestRecord _$NetworkRequestRecordFromJson(
  Map<String, dynamic> json,
) => _NetworkRequestRecord(
  id: json['id'] as String,
  method: json['method'] as String,
  url: json['url'] as String,
  host: json['host'] as String,
  path: json['path'] as String,
  queryParameters: json['queryParameters'] as Map<String, dynamic>,
  requestHeaders: Map<String, String>.from(json['requestHeaders'] as Map),
  requestBody: NetworkPayload.fromJson(
    json['requestBody'] as Map<String, dynamic>,
  ),
  responseHeaders: Map<String, String>.from(json['responseHeaders'] as Map),
  responseBody: NetworkPayload.fromJson(
    json['responseBody'] as Map<String, dynamic>,
  ),
  status: $enumDecode(_$NetworkRequestStatusEnumMap, json['status']),
  startedAt: DateTime.parse(json['startedAt'] as String),
  completedAt: json['completedAt'] == null
      ? null
      : DateTime.parse(json['completedAt'] as String),
  statusCode: (json['statusCode'] as num?)?.toInt(),
  success: json['success'] as bool? ?? false,
  requestSize: (json['requestSize'] as num?)?.toInt() ?? 0,
  responseSize: (json['responseSize'] as num?)?.toInt() ?? 0,
  error: json['error'] as String?,
  errorType: json['errorType'] as String?,
  contentType: json['contentType'] as String?,
);

Map<String, dynamic> _$NetworkRequestRecordToJson(
  _NetworkRequestRecord instance,
) => <String, dynamic>{
  'id': instance.id,
  'method': instance.method,
  'url': instance.url,
  'host': instance.host,
  'path': instance.path,
  'queryParameters': instance.queryParameters,
  'requestHeaders': instance.requestHeaders,
  'requestBody': instance.requestBody,
  'responseHeaders': instance.responseHeaders,
  'responseBody': instance.responseBody,
  'status': _$NetworkRequestStatusEnumMap[instance.status]!,
  'startedAt': instance.startedAt.toIso8601String(),
  'completedAt': instance.completedAt?.toIso8601String(),
  'statusCode': instance.statusCode,
  'success': instance.success,
  'requestSize': instance.requestSize,
  'responseSize': instance.responseSize,
  'error': instance.error,
  'errorType': instance.errorType,
  'contentType': instance.contentType,
};

const _$NetworkRequestStatusEnumMap = {
  NetworkRequestStatus.pending: 'pending',
  NetworkRequestStatus.success: 'success',
  NetworkRequestStatus.httpError: 'httpError',
  NetworkRequestStatus.networkError: 'networkError',
  NetworkRequestStatus.timeout: 'timeout',
  NetworkRequestStatus.cancelled: 'cancelled',
  NetworkRequestStatus.parseError: 'parseError',
  NetworkRequestStatus.unknownError: 'unknownError',
};
