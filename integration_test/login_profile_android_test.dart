import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../test/app_flow_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  setUpAll(() async {
    final package = await PackageInfo.fromPlatform();
    expect(package.packageName, 'com.sho.fingertip.pie.pro.deliverytest');
  });
  appFlowTests(loginProfileOnly: true);
}
