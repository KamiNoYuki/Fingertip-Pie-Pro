import 'package:integration_test/integration_test.dart';

import '../test/activity_card_ink_test.dart' as ink_tests;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  ink_tests.main();
}
