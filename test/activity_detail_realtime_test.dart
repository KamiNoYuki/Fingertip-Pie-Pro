import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/network/dio_client.dart';
import 'package:fingertip_pie/core/storage/token_storage.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/privacy_preferences.dart';

import 'support/stub_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = TokenStorage(FlutterSecureStorage());
  late DioClient client;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    // #31：会话恢复需要同意记录，mock 里补上（否则 Auth 不恢复会话）。
    SharedPreferences.setMockInitialValues({});
    seedPrivacyPreferences(consented: true);
    client = DioClient(storage);
    await storage.saveToken(
      jwtToken: 'jwt',
      openId: 'open',
      littleOpenId: 'little',
    );
  });

  tearDown(() => client.close());

  test(
    'detail provider requests enrollment and activity again after leaving',
    () async {
      final requestedPaths = <String>[];
      var enrollmentRequestCount = 0;
      var detailRequestCount = 0;
      client.dio.httpClientAdapter = StubAdapter((request) {
        requestedPaths.add(request.path);
        if (request.path == ApiEndpoints.myApplicantInfo) {
          enrollmentRequestCount++;
          return jsonResponse({
            'code': 0,
            'message': '成功',
            'data': {
              'status': enrollmentRequestCount == 1 ? 2 : 0,
              'statusName': enrollmentRequestCount == 1 ? '报名通过' : '未报名',
              'isEnroll': enrollmentRequestCount != 1,
            },
          });
        }
        expect(request.path, ApiEndpoints.activityDetail);
        detailRequestCount++;
        return jsonResponse({
          'code': 0,
          'message': '成功',
          'data': {
            'id': 41032,
            'name': '实时活动 $detailRequestCount',
            'siteName': '校园',
            'beginTime': '2099-09-26 10:00:00',
            'status': 4,
            'totalNumber': 10,
            'applicantsNumber': detailRequestCount,
          },
        });
      });
      final container = ProviderContainer(
        overrides: [dioClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);
      final provider = activityDetailSnapshotProvider('41032');

      final firstSubscription = container.listen(
        provider,
        (_, _) {},
        fireImmediately: true,
      );
      final first = await container.read(provider.future);
      expect(first.activity.title, '实时活动 1');
      expect(first.enrollment.statusName, '报名通过');

      firstSubscription.close();
      await container.pump();

      final secondSubscription = container.listen(
        provider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(secondSubscription.close);
      final second = await container.read(provider.future);

      expect(second.activity.title, '实时活动 2');
      expect(second.activity.applicantsNumber, 2);
      expect(second.enrollment.statusName, '未报名');
      expect(requestedPaths, [
        ApiEndpoints.myApplicantInfo,
        ApiEndpoints.activityDetail,
        ApiEndpoints.myApplicantInfo,
        ApiEndpoints.activityDetail,
      ]);
    },
  );
}
