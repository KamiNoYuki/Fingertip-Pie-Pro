import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 12),
  writeResponseOnFailure: true,
  responseDataCallback: (data) async {
    final directory = Directory('build/native-device-tests')
      ..createSync(recursive: true);
    final platform = data?['platform'] ?? 'unknown';
    File('${directory.path}/$platform-result.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
  },
);
