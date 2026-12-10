import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'network_request_record.dart';

/// Writes one self-contained HAR per request, updating it on completion.
class NetworkHarArchive {
  NetworkHarArchive({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.sho.fingertip.pie.pro/har');

  final MethodChannel _channel;
  Future<void> _pending = Future.value();

  void record(NetworkRequestRecord record) {
    final content = jsonEncode(harForRecord(record));
    _pending = _pending.then((_) async {
      try {
        await _channel.invokeMethod<void>('write', {
          'id': record.id,
          'content': content,
          'finished': record.status != NetworkRequestStatus.pending,
        });
      } catch (error) {
        // Diagnostic failures must not interrupt real requests.
        debugPrint('Network HAR archive write failed: ${error.runtimeType}');
      }
    });
  }

  @visibleForTesting
  Future<void> get pending => _pending;
}

Map<String, Object?> harForRecord(NetworkRequestRecord record) {
  List<Map<String, String>> headers(Map<String, String> values) => [
    for (final entry in values.entries)
      {'name': entry.key, 'value': entry.value},
  ];
  String header(Map<String, String> values, String name) =>
      values.entries
          .where((entry) => entry.key.toLowerCase() == name)
          .map((entry) => entry.value)
          .firstOrNull ??
      '';
  final uri = Uri.parse(record.url);
  final elapsed = record.duration?.inMilliseconds ?? -1;
  return {
    'log': {
      'version': '1.2',
      'creator': {'name': '指尖派Pro Network Inspector', 'version': '1.0'},
      'entries': [
        {
          'startedDateTime': record.startedAt.toUtc().toIso8601String(),
          'time': elapsed,
          'request': {
            'method': record.method,
            'url': record.url,
            'httpVersion': '',
            'cookies': <Object>[],
            'headers': headers(record.requestHeaders),
            'queryString': [
              for (final entry in uri.queryParametersAll.entries)
                for (final value in entry.value)
                  {'name': entry.key, 'value': value},
            ],
            if (record.requestBody.type != NetworkPayloadType.empty)
              'postData': {
                'mimeType': header(record.requestHeaders, 'content-type'),
                'text': record.requestBody.content,
              },
            'headersSize': -1,
            'bodySize': record.requestBody.size,
          },
          'response': {
            'status': record.statusCode ?? 0,
            'statusText': '',
            'httpVersion': '',
            'cookies': <Object>[],
            'headers': headers(record.responseHeaders),
            'content': {
              'size': record.responseBody.size,
              'mimeType': header(record.responseHeaders, 'content-type'),
              'text': record.responseBody.content,
            },
            'redirectURL': header(record.responseHeaders, 'location'),
            'headersSize': -1,
            'bodySize': record.responseBody.size,
          },
          'cache': <String, Object>{},
          'timings': {'send': -1, 'wait': elapsed, 'receive': -1},
          '_inspector': {
            'id': record.id,
            'status': record.status.name,
            'errorType': record.errorType,
            'error': record.error,
            'requestPayloadType': record.requestBody.type.name,
            'responsePayloadType': record.responseBody.type.name,
            'requestTruncated': record.requestBody.truncated,
            'responseTruncated': record.responseBody.truncated,
          },
        },
      ],
    },
  };
}
