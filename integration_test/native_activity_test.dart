import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/providers/core_providers.dart';
import 'package:fingertip_pie/core/config/api_endpoints.dart';
import 'package:fingertip_pie/core/image/app_image_cache_manager.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_detail_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/activity_page.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/ranked_activity_grid.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/home/presentation/pages/home_page.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('real login activity navigation sorting resize and scrolling', (
    tester,
  ) async {
    final root = GlobalKey();
    final container = ProviderContainer();
    final platform = Platform.operatingSystem;
    final output = Directory(
      Platform.isWindows
          ? const String.fromEnvironment('NATIVE_TEST_ARTIFACT_DIR')
          : '${Directory.systemTemp.path}/native-device-tests',
    )..createSync(recursive: true);
    final report = <String, dynamic>{
      'platform': platform,
      'mode': kProfileMode ? 'profile' : 'debug',
      'checks': <String>[],
      'requests': <Map<String, Object?>>[],
      'screenshots': <String>[],
      'passed': false,
    };
    binding.reportData = report;
    const isolatedIndex = String.fromEnvironment(
      'NATIVE_TEST_WINDOWS_CACHE_PATH',
    );
    if (Platform.isWindows && isolatedIndex.isNotEmpty) {
      // 仅隔离测试索引，保留真实文件缓存/HTTP，默认路径的失败单独记录。
      final repository =
          (AppImageCacheManager.instance as CacheManager).config.repo
              as JsonCacheInfoRepository;
      repository.path = isolatedIndex;
      report['isolatedImageIndex'] = true;
    }
    void step(String name) {
      report['stage'] = name;
      debugPrint('native.step: $name');
    }

    void passed(String name) => (report['checks'] as List<String>).add(name);
    void noErrors() {
      final error = tester.takeException();
      if (error != null) throw TestFailure('Native framework error: $error');
    }

    Future<void> waitFor(bool Function() condition, String name) async {
      final elapsed = Stopwatch()..start();
      while (true) {
        await tester.pump(const Duration(milliseconds: 250));
        noErrors();
        if (condition()) {
          await tester.pump(const Duration(milliseconds: 250));
          noErrors();
          if (condition()) return;
        }
        if (elapsed.elapsed > const Duration(seconds: 90)) {
          throw TestFailure('Timed out: $name');
        }
      }
    }

    Future<void> capture(String name) async {
      await tester.pump(const Duration(milliseconds: 500));
      final boundary =
          root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final path = '${output.path}/$platform-$name.png';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
      (report['screenshots'] as List<String>).add(path);
    }

    Future<void> enterText(Finder finder, String text) async {
      await tester.tap(finder);
      await tester.pump();
      // Profile 拒绝测试输入的 -1 client ID，直接使用同一 IME 客户端入口。
      tester
          .state<EditableTextState>(
            find.descendant(of: finder, matching: find.byType(EditableText)),
          )
          .updateEditingValue(
            TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            ),
          );
      await tester.pump(const Duration(milliseconds: 250));
    }

    Finder getList() => find.byKey(const Key('activityList'));
    ScrollPosition position() => tester
        .state<ScrollableState>(
          find
              .descendant(of: getList(), matching: find.byType(Scrollable))
              .first,
        )
        .position;
    Future<void> top() async {
      position().jumpTo(0);
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> loaded() => waitFor(
      () =>
          find.byType(RankedActivityGrid).evaluate().isNotEmpty &&
          find.byType(ActivityCard).evaluate().isNotEmpty,
      'real activity records',
    );

    final client = container.read(dioClientProvider).dio;
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final write =
              options.path == ApiEndpoints.confirmEnroll ||
              options.path == ApiEndpoints.cancelEnroll;
          if (write) {
            handler.reject(
              DioException(
                requestOptions: options,
                error: 'Native read-only test blocked a business write',
              ),
            );
            return;
          }
          final rows = report['requests'] as List<Map<String, Object?>>;
          options.extra['nativeTestRequestIndex'] = rows.length;
          rows.add({'path': options.path, 'method': options.method});
          handler.next(options);
        },
        onResponse: (response, handler) {
          final index =
              response.requestOptions.extra['nativeTestRequestIndex'] as int;
          final row = (report['requests'] as List<Map<String, Object?>>)[index];
          row['httpStatus'] = response.statusCode;
          if (response.data is Map) {
            row['code'] = (response.data as Map)['code'];
          }
          handler.next(response);
        },
      ),
    );
    ThemeMode? previousTheme;
    try {
      step('native startup');
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      runApp(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(key: root, child: const FingertipPiePro()),
        ),
      );
      await waitFor(
        () =>
            find.byType(LoginPage).evaluate().isNotEmpty ||
            find.byType(HomePage).evaluate().isNotEmpty,
        'login or restored home',
      );
      if (find.byType(LoginPage).evaluate().isNotEmpty) {
        step('real login through native form');
        const open = String.fromEnvironment('NATIVE_TEST_OPEN_ID');
        const little = String.fromEnvironment('NATIVE_TEST_LITTLE_OPEN_ID');
        expect(
          open.isNotEmpty && little.isNotEmpty,
          isTrue,
          reason: 'Supply the test identity with --dart-define-from-file',
        );
        await enterText(find.byKey(const Key('openIdField')), open);
        await enterText(find.byKey(const Key('littleOpenIdField')), little);
        await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
        await tester.ensureVisible(find.byKey(const Key('loginButton')));
        await tester.tap(find.byKey(const Key('loginButton')));
        await waitFor(
          () => find.byType(HomePage).evaluate().isNotEmpty,
          'real login success',
        );
        passed('real login and native secure storage');
      } else {
        passed('native persisted session restored');
      }
      await waitFor(
        () => find.byType(ActivityCard).evaluate().isNotEmpty,
        'home real activity records',
      );
      passed('home live activities');
      final initialTheme = await container.read(settingsProvider.future);
      previousTheme = initialTheme;
      report['initialThemeMode'] = initialTheme.name;
      await container
          .read(settingsProvider.notifier)
          .setThemeMode(ThemeMode.light);
      await tester.pump(const Duration(milliseconds: 600));

      step('activity square and actual card states');
      await tester.tap(find.text('活动').last);
      await loaded();
      final grid = tester.widget<RankedActivityGrid>(
        find.byType(RankedActivityGrid),
      );
      expect(grid.activities, isNotEmpty);
      report['initialRecords'] = grid.activities.length;
      for (final card in tester.widgetList<ActivityCard>(
        find.byType(ActivityCard),
      )) {
        expect(card.businessState?.presentation, isNotNull);
        if (card.activity.participates == true) {
          expect(card.businessState!.presentation!.personalLabel, isNotNull);
        }
      }
      passed('square real records and state projection');
      await capture('square-light');

      for (final order in ['最新发布', '最早发布', '智能排序']) {
        step('sort $order');
        await top();
        await tester.tap(find.byKey(const Key('activityOrderMenu')));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text(order).last);
        await loaded();
        expect(
          tester
              .widget<RankedActivityGrid>(find.byType(RankedActivityGrid))
              .smartSort,
          order == '智能排序',
        );
        passed('native sort $order');
        await tester.pump(const Duration(milliseconds: 2300));
      }

      step('detail navigation and list position');
      await top();
      final cardFinder = find.byType(ActivityCard).first;
      await tester.ensureVisible(cardFinder);
      await tester.pump(const Duration(milliseconds: 400));
      final selected = tester.widget<ActivityCard>(cardFinder).activity;
      final offset = position().pixels;
      await tester.tap(cardFinder);
      await waitFor(
        () => find.byType(ActivityDetailPage).evaluate().isNotEmpty,
        'native detail route',
      );
      await waitFor(
        () => find.text(selected.title).evaluate().isNotEmpty,
        'real detail content',
      );
      passed('real detail API and content');
      await capture('detail');
      await tester.tap(find.byType(BackButton).first);
      await loaded();
      expect(position().pixels, closeTo(offset, 2));
      passed('detail back preserves scroll');

      step('real search empty state and restore');
      await top();
      await enterText(
        find.byKey(const Key('activitySearchField')),
        'native-test-no-match-20261016',
      );
      await tester.tap(find.byKey(const Key('activitySearchButton')));
      await waitFor(
        () => find.text('暂时没有符合条件的活动').evaluate().isNotEmpty,
        'real empty results',
      );
      passed('real search empty state');
      await tester.pump(const Duration(milliseconds: 2300));
      await tester.tap(find.byTooltip('清除搜索'));
      await loaded();
      passed('clear search restores real records');

      step('native scrolling frame sample');
      final frames = <ui.FrameTiming>[];
      void timings(List<ui.FrameTiming> values) => frames.addAll(values);
      binding.addTimingsCallback(timings);
      final rssBefore = ProcessInfo.currentRss;
      try {
        for (var i = 0; i < 10; i++) {
          await tester.fling(getList(), Offset(0, i.isEven ? -600 : 600), 1800);
          await tester.pump(const Duration(milliseconds: 600));
          noErrors();
        }
        await tester.pump(const Duration(seconds: 2));
      } finally {
        binding.removeTimingsCallback(timings);
      }
      final raster =
          frames.map((f) => f.rasterDuration.inMicroseconds / 1000).toList()
            ..sort();
      report['scrollSample'] = {
        'frames': frames.length,
        'mode': kProfileMode ? 'profile' : 'debug',
        'rasterP90Ms': raster.isEmpty
            ? null
            : raster[((raster.length - 1) * .9).round()],
        'rasterOver16Ms': raster.where((ms) => ms > 16.67).length,
        'rssBefore': rssBefore,
        'rssAfter': ProcessInfo.currentRss,
      };
      expect(frames, isNotEmpty);
      passed('native repeated scrolling without framework errors');
      await top();

      if (Platform.isWindows) {
        step('actual Windows client resize');
        Future<Map<String, dynamic>> resize({
          int width = 1280,
          bool continuous = false,
        }) async {
          final result = await Process.run('powershell.exe', [
            '-NoProfile',
            '-ExecutionPolicy',
            'Bypass',
            '-File',
            '${const String.fromEnvironment('NATIVE_TEST_PROJECT_DIR')}/tool/test_native_window.ps1',
            '-ProcessId',
            '$pid',
            '-Width',
            '$width',
            if (continuous) '-Continuous',
          ]);
          expect(result.exitCode, 0, reason: '${result.stderr}');
          return jsonDecode('${result.stdout}') as Map<String, dynamic>;
        }

        for (final width in [320, 600, 960, 1280, 1600]) {
          await resize(width: width);
          await tester.pump(const Duration(milliseconds: 500));
          noErrors();
          final view = View.of(tester.element(find.byType(ActivityPage)));
          expect(
            view.physicalSize.width / view.devicePixelRatio,
            closeTo(width, 3),
          );
          await capture('width-$width');
        }
        report['nativeResize'] = await resize(continuous: true);
        await tester.pump(const Duration(milliseconds: 500));
        noErrors();
        await resize();
        passed('66 actual Windows client resizes and five checkpoints');
      }

      step('dark theme with native preferences');
      await container
          .read(settingsProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        Theme.of(tester.element(find.byType(ActivityPage))).brightness,
        Brightness.dark,
      );
      await capture('square-dark');
      passed('native theme persistence and dark layout');
      await container
          .read(settingsProvider.notifier)
          .setThemeMode(initialTheme);
      previousTheme = null;
      await tester.pump(const Duration(milliseconds: 500));
      await top();
      step('real refresh');
      final before = (report['requests'] as List).length;
      await tester.drag(getList(), const Offset(0, 500));
      await waitFor(
        () => (report['requests'] as List).length > before,
        'pull-to-refresh sends request',
      );
      await loaded();
      passed('native pull-to-refresh and success');
      noErrors();
      report['passed'] = true;
      step('complete');
    } finally {
      if (previousTheme != null) {
        await container
            .read(settingsProvider.notifier)
            .setThemeMode(previousTheme);
      }
      File(
        '${output.path}/$platform-result.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
      binding.reportData = report;
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
