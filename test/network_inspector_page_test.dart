import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/constants/app_constants.dart';
import 'package:fingertip_pie/core/network/inspector/network_inspector_store.dart';
import 'package:fingertip_pie/features/network_inspector/presentation/pages/network_inspector_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Network Inspector remains stable on compact and wide layouts', (
    tester,
  ) async {
    final store = NetworkInspectorStore();
    addTearDown(store.dispose);
    final options = RequestOptions(
      baseUrl: AppConstants.apiBaseUrl,
      path: ApiEndpoints.activityList,
      method: 'POST',
      data: {'keyword': 'a very long but harmless search value'},
    );
    final id = store.begin(options);
    store.complete(
      Response<dynamic>(
        requestOptions: options,
        statusCode: 200,
        headers: Headers.fromMap({
          Headers.contentTypeHeader: [Headers.jsonContentType],
        }),
        data: {
          'code': 0,
          'data': {
            'records': [
              {'name': 'Example activity'},
            ],
          },
        },
      ),
    );

    addTearDown(() {
      tester.view
        ..resetPhysicalSize()
        ..resetDevicePixelRatio();
    });

    tester.view
      ..physicalSize = const Size(390, 800)
      ..devicePixelRatio = 1;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [networkInspectorStoreProvider.overrideWithValue(store)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: NetworkInspectorPage(selectedRequestId: id),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('请求详情'), findsOneWidget);
    expect(find.text('Request'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1400, 900);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [networkInspectorStoreProvider.overrideWithValue(store)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: NetworkInspectorPage(selectedRequestId: id),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Network Inspector'), findsOneWidget);
    expect(find.text(ApiEndpoints.activityList), findsWidgets);
    expect(find.text('Response'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact request list filters wrap without overflow', (
    tester,
  ) async {
    final store = NetworkInspectorStore();
    addTearDown(store.dispose);
    store.begin(
      RequestOptions(
        baseUrl: 'https://example.com',
        path: '/a/very/long/path/that/must/not/overflow/the/request/card',
        method: 'PATCH',
      ),
    );
    addTearDown(() {
      tester.view
        ..resetPhysicalSize()
        ..resetDevicePixelRatio();
    });
    tester.view
      ..physicalSize = const Size(320, 700)
      ..devicePixelRatio = 1;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [networkInspectorStoreProvider.overrideWithValue(store)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const NetworkInspectorPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PATCH'), findsWidgets);
    expect(find.text('搜索 URL、Path 或 Host'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android clear dialog explains that HAR files remain', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final store = NetworkInspectorStore();
    addTearDown(store.dispose);
    store.begin(RequestOptions(baseUrl: 'https://example.com', path: '/'));
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [networkInspectorStoreProvider.overrideWithValue(store)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const NetworkInspectorPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('清空请求记录'));
    await tester.pumpAndSettle();
    expect(find.text('只清空检查器列表；已保存到下载目录的 HAR 文件不会删除。'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('清空'));
    await tester.pumpAndSettle();
    expect(store.records, isEmpty);
      debugDefaultTargetPlatformOverride = null;
  });
}
