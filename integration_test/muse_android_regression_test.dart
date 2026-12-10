import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/services/update_check_service.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/my_activities_provider.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../test/support/stub_adapter.dart';

class _SwitchableAuth extends Auth {
  static const _first = AuthSession(
    openId: 'first',
    littleOpenId: '',
    jwtToken: 'token-first',
  );
  static const _second = AuthSession(
    openId: 'second',
    littleOpenId: '',
    jwtToken: 'token-second',
  );

  @override
  Future<AuthSession?> build() async => _first;

  void switchAccount() => state = const AsyncData(_second);
}

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsOneWidget);
  await tester.pumpAndSettle();
}

ResponseBody _activityPage(int page, int pages, int id, String title) {
  return jsonResponse({
    'code': 0,
    'data': {
      'current': page,
      'pages': pages,
      'total': pages,
      'records': [
        {
          'id': id,
          'name': title,
          'beginTime': '2099-01-01 10:00:00',
          'siteName': '示例校区大学生活动中心东区一号报告厅',
        },
      ],
    },
  });
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    expect(Platform.isAndroid, isTrue);
    final package = await PackageInfo.fromPlatform();
    expect(package.packageName, 'com.sho.fingertip.pie.pro.deliverytest');
  });

  testWidgets('Android forced update uses installed version and can recover', (
    tester,
  ) async {
    final installed = await PackageInfo.fromPlatform();
    final installedCode = int.parse(installed.buildNumber);
    final requests = <RequestOptions>[];
    final dio = Dio()
      ..httpClientAdapter = StubAdapter((request) {
        requests.add(request);
        return switch (requests.length) {
          1 => jsonResponse({
            'versionName': installed.version,
            'versionCode': installedCode + 1,
            'force': true,
            'downloadUrl': 'http://example.invalid/test.apk',
          }),
          2 => jsonResponse({'error': '测试更新服务暂时不可用'}, status: 503),
          _ => jsonResponse({
            'versionName': installed.version,
            'versionCode': installedCode,
          }),
        };
      });
    addTearDown(() => dio.close(force: true));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AboutPage(
          updateCheckService: UpdateCheckService(
            dio: dio,
            endpoint: 'https://example.invalid',
            signKey: 'test-client-sign-key-0123456789abcdef',
          ),
        ),
      ),
    );
    expect(
      await UpdateCheckService.installedVersion(),
      '${installed.version}+${installed.buildNumber}',
    );
    await tester.tap(find.byKey(const Key('checkUpdateItem')));

    final retry = find.byKey(const Key('updateDialogForcedRetry'));
    await _waitFor(tester, retry);
    expect(find.text('下载地址暂不可用，请重新检查。'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(retry, findsOneWidget);

    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(retry, findsOneWidget);
    expect(requests, hasLength(2));
    expect(find.text('测试更新服务暂时不可用'), findsOneWidget);

    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(retry, findsNothing);
    expect(find.byType(AboutPage), findsOneWidget);
    expect(requests, hasLength(3));
    for (final request in requests) {
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/version');
      expect(request.uri.queryParameters['platform'], 'android');
    }
  });

  testWidgets('Android ignores a delayed page retry after account switch', (
    tester,
  ) async {
    final auth = _SwitchableAuth();
    final requests = <RequestOptions>[];
    List<int> requestedPages() => [
      for (final request in requests)
        (request.data as Map<String, dynamic>)['current'] as int,
    ];
    final delayedPage = Completer<ResponseBody>();
    CancelToken? retryToken;
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..httpClientAdapter = StubAdapter((request) {
        requests.add(request);
        if (requests.length == 3) {
          retryToken = request.cancelToken;
          return delayedPage.future;
        }
        return switch (requests.length) {
          1 => _activityPage(1, 2, 101, '首个账号的活动'),
          2 => jsonResponse({'message': '第 2 页暂不可用'}, status: 503),
          _ => _activityPage(1, 1, 201, '第二个账号的活动'),
        };
      });
    addTearDown(() {
      if (!delayedPage.isCompleted) {
        delayedPage.complete(_activityPage(2, 2, 102, '延迟返回的活动'));
      }
      dio.close(force: true);
    });
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(() => auth),
        activityRepositoryProvider.overrideWithValue(ActivityRepository(dio)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const HomePage()),
      ),
    );
    final initial = await container
        .read(myActivitiesProvider.future)
        .timeout(const Duration(seconds: 5));
    expect(initial.failedPage, 2);
    expect(requestedPages(), [1, 2]);
    final retry = find.text('重新加载');
    await _waitFor(tester, retry);
    expect(find.text('首个账号的活动'), findsOneWidget);
    expect(find.text('示例校区大学生活动中心东区一号报告厅'), findsOneWidget);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.tap(retry);
    await _waitFor(tester, find.text('正在重新加载…'));
    expect(requestedPages(), [1, 2, 2]);

    auth.switchAccount();
    await _waitFor(tester, find.text('第二个账号的活动'));
    expect(retryToken?.isCancelled, isTrue);
    delayedPage.complete(_activityPage(2, 2, 102, '延迟返回的活动'));
    await tester.pumpAndSettle();
    expect(requestedPages(), [1, 2, 2, 1]);
    for (final request in requests) {
      expect(request.method, 'POST');
      expect(request.uri.path, ApiEndpoints.myActivities);
    }
    expect(find.text('第二个账号的活动'), findsOneWidget);
    expect(find.text('首个账号的活动'), findsNothing);
    expect(find.text('延迟返回的活动'), findsNothing);
  });
}
