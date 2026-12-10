import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 5),
  writeResponseOnFailure: true,
  responseDataCallback: (data) async {
    final output = Directory(
      'build/schedule-validation/native-${data?['platform'] ?? 'unknown'}',
    )..createSync(recursive: true);
    final captures = data?['captures'];
    if (captures is Map) {
      for (final entry in captures.entries) {
        await File('${output.path}/${entry.key}.png')
            .writeAsBytes(base64Decode(entry.value as String));
      }
    }
    final report = {...?data}..remove('captures');
    await File('${output.path}/report.json')
        .writeAsString(const JsonEncoder.withIndent('  ').convert(report));
  },
);
