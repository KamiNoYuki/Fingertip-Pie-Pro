import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../config/api_endpoints.dart';
import 'network_request_record.dart';

class NetworkInspectorStore {
  NetworkInspectorStore({
    this.maxRecords = 100,
    this.maxPayloadBytes = 64 * 1024,
    this.onRecord,
  });

  static const requestIdExtraKey = 'networkInspectorRequestId';

  final int maxRecords;
  final int? maxPayloadBytes;
  final void Function(NetworkRequestRecord record)? onRecord;
  final List<NetworkRequestRecord> _records = [];
  final Map<String, NetworkRequestRecord> _active = {};
  final StreamController<int> _changes = StreamController<int>.broadcast(
    sync: true,
  );
  int _revision = 0;
  int _sequence = 0;

  List<NetworkRequestRecord> get records => List.unmodifiable(_records);
  Stream<int> get changes => _changes.stream;

  String begin(RequestOptions options) {
    final startedAt = DateTime.now();
    final id = '${startedAt.microsecondsSinceEpoch}-${_sequence++}';
    options.extra[requestIdExtraKey] = id;
    final requestBody = _capturePayload(
      options.data,
      path: options.uri.path,
      isResponse: false,
    );
    final headers = _sanitizeHeaders(options.headers);
    final sanitizedUri = _sanitizeUri(options.uri);
    final record = NetworkRequestRecord(
      id: id,
      method: options.method.toUpperCase(),
      url: sanitizedUri.toString(),
      host: options.uri.host,
      path: options.uri.path.isEmpty ? '/' : options.uri.path,
      queryParameters: _sanitizeMap(options.queryParameters),
      requestHeaders: headers,
      requestBody: requestBody,
      responseHeaders: const {},
      responseBody: const NetworkPayload(type: NetworkPayloadType.empty),
      status: NetworkRequestStatus.pending,
      startedAt: startedAt,
      requestSize: _requestSize(options.uri, headers, requestBody),
      contentType: options.contentType,
    );
    if (onRecord != null) _active[id] = record;
    onRecord?.call(record);
    _records.add(record);
    if (_records.length > maxRecords) {
      _records.removeRange(0, _records.length - maxRecords);
    }
    _emit();
    return id;
  }

  void complete(Response<dynamic> response) {
    final id = response.requestOptions.extra[requestIdExtraKey] as String?;
    if (id == null) return;
    final responseBody = _capturePayload(
      response.data,
      path: response.requestOptions.uri.path,
      isResponse: true,
    );
    final responseHeaders = _sanitizeResponseHeaders(response.headers);
    final statusCode = response.statusCode;
    final success = statusCode != null && statusCode >= 200 && statusCode < 300;
    _replace(
      id,
      (record) => record.copyWith(
        responseHeaders: responseHeaders,
        responseBody: responseBody,
        statusCode: statusCode,
        success: success,
        status: success
            ? NetworkRequestStatus.success
            : NetworkRequestStatus.httpError,
        completedAt: DateTime.now(),
        responseSize: _responseSize(response, responseBody),
        contentType:
            response.headers.value(Headers.contentTypeHeader) ??
            record.contentType,
      ),
    );
  }

  void fail(DioException error) {
    final id = error.requestOptions.extra[requestIdExtraKey] as String?;
    if (id == null) return;
    final response = error.response;
    final responseBody = _capturePayload(
      response?.data,
      path: error.requestOptions.uri.path,
      isResponse: true,
    );
    _replace(
      id,
      (record) => record.copyWith(
        responseHeaders: response == null
            ? const {}
            : _sanitizeResponseHeaders(response.headers),
        responseBody: responseBody,
        statusCode: response?.statusCode,
        success: false,
        status: _statusFor(error),
        completedAt: DateTime.now(),
        responseSize: response == null
            ? 0
            : _responseSize(response, responseBody),
        error: _sanitizeUriValues(
          error.message ?? error.error?.toString() ?? 'Unknown network error',
          error.requestOptions.uri,
        ),
        errorType: error.type.name,
        contentType:
            response?.headers.value(Headers.contentTypeHeader) ??
            record.contentType,
      ),
    );
  }

  NetworkRequestRecord? findById(String id) {
    for (final record in _records) {
      if (record.id == id) return record;
    }
    return null;
  }

  void clear() {
    if (_records.isEmpty) return;
    _records.clear();
    _emit();
  }

  void dispose() => _changes.close();

  void _replace(
    String id,
    NetworkRequestRecord Function(NetworkRequestRecord current) update,
  ) {
    final index = _records.indexWhere((record) => record.id == id);
    final previous = index >= 0 ? _records[index] : _active[id];
    if (previous == null) return;
    final record = update(previous);
    _active.remove(id);
    onRecord?.call(record);
    if (index >= 0) {
      _records[index] = record;
      _emit();
    }
  }

  void _emit() {
    if (!_changes.isClosed) _changes.add(++_revision);
  }

  NetworkRequestStatus _statusFor(DioException error) {
    if (error.type == DioExceptionType.cancel) {
      return NetworkRequestStatus.cancelled;
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return NetworkRequestStatus.timeout;
    }
    if (error.response != null) return NetworkRequestStatus.httpError;
    if (error.error is FormatException) return NetworkRequestStatus.parseError;
    if (error.type == DioExceptionType.connectionError) {
      return NetworkRequestStatus.networkError;
    }
    return NetworkRequestStatus.unknownError;
  }

  Map<String, String> _sanitizeHeaders(Map<String, dynamic> headers) => {
    for (final entry in headers.entries)
      entry.key: _captureHeader(entry.key, entry.value),
  };

  Map<String, String> _sanitizeResponseHeaders(Headers headers) => {
    for (final entry in headers.map.entries)
      entry.key: _captureHeader(entry.key, entry.value.join(', ')),
  };

  String _captureHeader(String key, Object? value) {
    switch (key.toLowerCase()) {
      case 'device-info':
      case 'user-sign':
      case 'authorization':
        return value.toString();
      default:
        return _sanitizeValue(key, value).toString();
    }
  }

  Map<String, Object?> _sanitizeMap(Map<String, dynamic> values) => {
    for (final entry in values.entries)
      entry.key: _sanitizeValue(entry.key, entry.value),
  };

  Uri _sanitizeUri(Uri uri) {
    if (uri.queryParametersAll.isEmpty) return uri;
    return uri.replace(
      queryParameters: {
        for (final entry in uri.queryParametersAll.entries)
          entry.key: entry.value
              .map((value) => _sanitizeValue(entry.key, value).toString())
              .toList(growable: false),
      },
    );
  }

  String _sanitizeUriValues(String text, Uri uri) {
    var result = text;
    for (final entry in uri.queryParametersAll.entries) {
      if (!_isSensitiveKey(entry.key)) continue;
      for (final value in entry.value) {
        if (value.isNotEmpty) result = result.replaceAll(value, '******');
      }
    }
    return _sanitizeText(result);
  }

  Object? _sanitizeValue(String key, Object? value, {bool loginData = false}) {
    if (_isSensitiveKey(key) || loginData) return '******';
    if (value is Map) {
      return {
        for (final entry in value.entries)
          '${entry.key}': _sanitizeValue('${entry.key}', entry.value),
      };
    }
    if (value is Iterable && value is! String) {
      return value.map((item) => _sanitizeValue(key, item)).toList();
    }
    return value is String ? _sanitizeText(value) : value;
  }

  NetworkPayload _capturePayload(
    Object? value, {
    required String path,
    required bool isResponse,
  }) {
    if (value == null || value == '') {
      return const NetworkPayload(type: NetworkPayloadType.empty, size: 0);
    }
    if (value is String) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map || decoded is List) {
          return _capturePayload(decoded, path: path, isResponse: isResponse);
        }
      } on FormatException {
        // Ordinary non-JSON text still uses the existing text sanitizer.
      }
    }
    if (value is FormData) {
      final fields = <String, Object?>{
        for (final field in value.fields)
          field.key: _sanitizeValue(field.key, field.value),
        if (value.files.isNotEmpty)
          'files': [
            for (final file in value.files)
              {
                'field': file.key,
                'filename': file.value.filename ?? '(unnamed)',
                'length': file.value.length,
                'contentType': file.value.contentType?.toString(),
              },
          ],
      };
      return _limitedPayload(NetworkPayloadType.multipart, jsonEncode(fields));
    }
    if (value is Uint8List || value is List<int>) {
      final length = switch (value) {
        Uint8List bytes => bytes.length,
        List<int> bytes => bytes.length,
        _ => 0,
      };
      return NetworkPayload(
        type: NetworkPayloadType.binary,
        content: 'Binary data ($length bytes)',
        size: length,
      );
    }
    if (value is Map || value is List) {
      final loginResponse =
          isResponse &&
          (path == ApiEndpoints.login || path.endsWith(ApiEndpoints.login));
      Object? sanitized;
      if (value is Map) {
        sanitized = {
          for (final entry in value.entries)
            '${entry.key}': _sanitizeValue(
              '${entry.key}',
              entry.value,
              loginData:
                  loginResponse && '${entry.key}'.toLowerCase() == 'data',
            ),
        };
      } else {
        sanitized = (value as List)
            .map((item) => _sanitizeValue('', item))
            .toList();
      }
      return _limitedPayload(NetworkPayloadType.json, jsonEncode(sanitized));
    }
    return _limitedPayload(
      value is String ? NetworkPayloadType.text : NetworkPayloadType.form,
      _sanitizeText(value.toString()),
    );
  }

  NetworkPayload _limitedPayload(NetworkPayloadType type, String content) {
    final bytes = utf8.encode(content);
    final limit = maxPayloadBytes;
    if (limit == null || bytes.length <= limit) {
      return NetworkPayload(type: type, content: content, size: bytes.length);
    }
    return NetworkPayload(
      type: type,
      content: utf8.decode(
        bytes.take(limit).toList(growable: false),
        allowMalformed: true,
      ),
      truncated: true,
      size: bytes.length,
    );
  }

  bool _isSensitiveKey(String key) {
    final normalized = key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return normalized.contains('authorization') ||
        normalized.contains('cookie') ||
        normalized.contains('usersign') ||
        normalized == 'deviceinfo' ||
        normalized == 'signature' ||
        normalized.contains('password') ||
        normalized.contains('passwd') ||
        normalized.contains('secret') ||
        normalized.contains('token') ||
        normalized.contains('openid') ||
        normalized == 'latitude' ||
        normalized == 'longitude' ||
        normalized.contains('mobile') ||
        normalized.contains('phone') ||
        normalized.contains('idcard') ||
        normalized.contains('identitynumber');
  }

  String _sanitizeText(String value) => value
      .replaceAll(
        RegExp(r'Bearer\s+\S+', caseSensitive: false),
        'Bearer ******',
      )
      .replaceAll(
        RegExp(
          r'(?<![A-Za-z0-9_-])[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}',
        ),
        '******',
      )
      .replaceAllMapped(
        RegExp(r'(?<!\d)1\d{10}(?!\d)'),
        (match) =>
            '${match.group(0)!.substring(0, 3)}****${match.group(0)!.substring(7)}',
      )
      .replaceAllMapped(
        RegExp(r'(?<!\d)\d{6}\d{8}\d{3}[\dXx](?!\d)'),
        (match) =>
            '${match.group(0)!.substring(0, 6)}********${match.group(0)!.substring(14)}',
      );

  int _requestSize(
    Uri uri,
    Map<String, String> headers,
    NetworkPayload payload,
  ) =>
      utf8
          .encode(
            '$uri${headers.entries.map((entry) => '${entry.key}:${entry.value}').join()}',
          )
          .length +
      payload.size;

  int _responseSize(Response<dynamic> response, NetworkPayload payload) {
    final declared = int.tryParse(
      response.headers.value(Headers.contentLengthHeader) ?? '',
    );
    return declared ?? payload.size;
  }
}
