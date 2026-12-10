import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'support/privacy_preferences.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    seedPrivacyPreferences();
    PackageInfo.setMockInitialValues(
      appName: '指尖派Pro',
      packageName: 'com.sho.fingertip.pie.pro',
      version: 'v1.26.11.1',
      buildNumber: '126111',
      buildSignature: '',
    );
  });
  await testMain();
}
