import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 5),
  writeResponseOnFailure: true,
  responseDataCallback: (data) async {
    final output = Directory('build/login-redesign')
      ..createSync(recursive: true);
    await File(
      '${output.path}/native-${data?['platform'] ?? 'unknown'}-result.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(data));
  },
);
