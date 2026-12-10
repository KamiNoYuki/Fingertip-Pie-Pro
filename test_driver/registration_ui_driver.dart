import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 10),
  writeResponseOnFailure: true,
  responseDataCallback: (data) async {
    final output = Directory('build/queue-native')..createSync(recursive: true);
    await File(
      '${output.path}/${data?['platform'] ?? 'unknown'}${data?['profileOnly'] == true ? '-profile' : ''}-result.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(data));
  },
);
