import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/image/app_image_cache_manager.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/activity_provider.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    'home pull refresh reads real activities with the stored session',
    (tester) async {
      final container = ProviderContainer();
      final requests = <Map<String, Object?>>[];
      final report = <String, Object?>{
        'platform': Platform.operatingSystem,
        'scope': 'home refresh, stored session, real HTTP, no business writes',
        'requests': requests,
        'passed': false,
      };
      binding.reportData = report;
      const isolatedIndex = String.fromEnvironment(
        'NATIVE_TEST_WINDOWS_CACHE_PATH',
      );
      if (Platform.isWindows && isolatedIndex.isNotEmpty) {
        // Reuse the existing native-test workaround; report the default-path failure.
        final repository =
            (AppImageCacheManager.instance as CacheManager).config.repo
                as JsonCacheInfoRepository;
        repository.path = isolatedIndex;
        report['isolatedImageIndex'] = true;
      }
      final client = container.read(dioClientProvider).dio;
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.method != 'GET' &&
                options.path != ApiEndpoints.myActivities) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  error: 'Home refresh regression only permits reads',
                ),
              );
              return;
            }
            if (options.path == ApiEndpoints.myActivities) {
              requests.add({'current': (options.data as Map)['current']});
              options.extra['homeRefreshRequest'] = requests.length - 1;
            }
            handler.next(options);
          },
          onResponse: (response, handler) {
            final index =
                response.requestOptions.extra['homeRefreshRequest'] as int?;
            if (index != null) {
              requests[index]['httpStatus'] = response.statusCode;
              requests[index]['code'] = (response.data as Map)['code'];
            }
            handler.next(response);
          },
        ),
      );
      Future<void> waitFor(bool Function() ready) async {
        final elapsed = Stopwatch()..start();
        while (!ready()) {
          if (elapsed.elapsed > const Duration(seconds: 60)) {
            throw TestFailure('Home refresh timed out');
          }
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        }
      }

      try {
        expect(
          await container.read(authProvider.future),
          isNotNull,
          reason: 'Use the existing native login; this test never replaces it',
        );
        runApp(
          UncontrolledProviderScope(
            container: container,
            child: const FingertipPiePro(),
          ),
        );
        await waitFor(
          () =>
              find.byType(HomePage).evaluate().isNotEmpty &&
              container.read(activityProvider).hasValue,
        );
        report['beforeCount'] = container
            .read(activityProvider)
            .requireValue
            .length;
        final before = requests.length;
        // Avoid probing the server's unconfirmed list rate limit.
        await tester.pump(const Duration(seconds: 3));
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
        await waitFor(() => requests.length > before);
        await waitFor(() => !container.read(activityProvider).isLoading);
        expect(container.read(activityProvider).hasError, isFalse);
        expect(requests[before]['current'], 1);
        for (final row in requests) {
          expect(row['httpStatus'], 200);
          expect(row['code'], 0);
        }
        await waitFor(
          () => find.byType(RefreshProgressIndicator).evaluate().isEmpty,
        );
        report['afterCount'] = container
            .read(activityProvider)
            .requireValue
            .length;
        report['initialPages'] = before;
        report['refreshPages'] = requests.length - before;
        if (Platform.isWindows) {
          final reads = requests.length;
          final project = const String.fromEnvironment(
            'NATIVE_TEST_PROJECT_DIR',
          );
          expect(project, isNotEmpty);
          for (final width in [320, 600, 960, 1280, 1600, 1280]) {
            final result = await Process.run('powershell.exe', [
              '-NoProfile',
              '-ExecutionPolicy',
              'Bypass',
              '-File',
              '$project/tool/test_native_window.ps1',
              '-ProcessId',
              '$pid',
              '-Width',
              '$width',
              if (width == 1600) '-Continuous',
            ]);
            expect(result.exitCode, 0, reason: '${result.stderr}');
            if (width == 1600) {
              report['nativeResize'] = jsonDecode('${result.stdout}');
            }
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull);
          }
          expect(requests.length, reads);
        }
        report['passed'] = true;
        expect(tester.takeException(), isNull);
      } finally {
        binding.reportData = report;
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
      }
    },
  );
}
