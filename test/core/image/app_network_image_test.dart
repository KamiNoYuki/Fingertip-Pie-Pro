import 'dart:io';

import 'package:fingertip_pie/core/image/app_image_cache_manager.dart';
import 'package:fingertip_pie/core/image/app_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory cacheRoot;

  setUpAll(() async {
    cacheRoot = await Directory.systemTemp.createTemp('fingertip_image_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          pathProviderChannel,
          (_) async => cacheRoot.path,
        );
  });

  tearDownAll(() async {
    await AppImageCacheManager.instance.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    if (await cacheRoot.exists()) {
      await cacheRoot.delete(recursive: true);
    }
  });

  test(
    'cache key shares the same URL and supports explicit image versions',
    () {
      const url = 'https://example.com/image.jpg';

      expect(AppNetworkImage.cacheKeyFor(' $url ', null), url);
      expect(AppNetworkImage.cacheKeyFor(url, ''), url);
      expect(
        AppNetworkImage.cacheKeyFor(url, 'avatar-v2'),
        '$url#version=avatar-v2',
      );
    },
  );

  test(
    'global disk cache supports resized images with bounded retention',
    () async {
      await AppImageCacheManager.instance.getFileFromCache('missing');
      expect(AppImageCacheManager.instance, isA<ImageCacheManager>());
      expect(AppImageCacheManager.stalePeriod, const Duration(days: 90));
      expect(AppImageCacheManager.maxCacheObjects, 500);
    },
  );

  testWidgets('empty URL renders the configured placeholder', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 80,
          height: 80,
          child: AppNetworkImage(
            imageUrl: null,
            fallbackIcon: Icons.person_rounded,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed resized image shows only the placeholder', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 80,
          height: 80,
          child: AppNetworkImage(
            imageUrl: 'https://example.invalid/missing.png',
            memCacheWidth: 80,
            memCacheHeight: 80,
            maxWidthDiskCache: 80,
            maxHeightDiskCache: 80,
            fallbackIcon: Icons.broken_image_outlined,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
