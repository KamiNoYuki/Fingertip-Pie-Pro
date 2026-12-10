import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/schedule/data/models/schedule_models.dart';
import 'package:fingertip_pie/features/schedule/domain/schedule_calendar.dart';
import 'package:fingertip_pie/features/schedule/presentation/pages/schedule_page.dart';
import 'package:fingertip_pie/features/schedule/presentation/providers/schedule_provider.dart';
import 'package:fingertip_pie/features/schedule/presentation/widgets/schedule_editor.dart';
import 'package:fingertip_pie/features/schedule/presentation/widgets/schedule_week_table.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';

import '../test/schedule_feature_test.dart'
    show fixture, compactFixture, typicalWeekFixture;
import '../test/support/memory_registration_preferences.dart';

class _NativeAuth extends Auth {
  @override
  Future<AuthSession?> build() async => const AuthSession(
    openId: 'fixture',
    littleOpenId: '',
    jwtToken: 'fixture',
    courseToken: 'fixture',
  );
}

class _NativeSchedule extends ScheduleNotifier {
  Future<void>? refreshResult;

  @override
  Future<ScheduleData> build() async => fixture();

  @override
  Future<void> refresh() async => await refreshResult;

  @override
  Future<void> save(UserSchedule item, {required bool creating}) async {
    final data = state.requireValue;
    if (creating || !data.agendas.any((agenda) => agenda.id == item.id)) {
      throw StateError('Expected to edit an existing fixture agenda.');
    }
    show(
      ScheduleData(
        term: data.term,
        courses: data.courses,
        agendas: [
          for (final agenda in data.agendas)
            agenda.id == item.id ? item : agenda,
        ],
      ),
    );
  }

  void show(ScheduleData value) => state = AsyncData(value);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'native schedule themes, resize and interactions without network or credential writes',
    (tester) async {
      if (Platform.isAndroid) {
        final package = await PackageInfo.fromPlatform();
        expect(package.packageName, 'com.sho.fingertip.pie.pro.deliverytest');
      }
      const project = String.fromEnvironment('SCHEDULE_PROJECT_DIR');
      final output = Directory(
        Platform.isWindows
            ? '$project/build/schedule-validation/native-windows'
            : '${Directory.systemTemp.path}/schedule-validation',
      )..createSync(recursive: true);
      final checks = <String>[];
      final captures = <String, String>{};
      binding.reportData = {
        'scope': 'Fixture data; no HTTP or secure storage access',
        'checks': checks,
        'output': output.path,
        'platform': Platform.operatingSystem,
        'captures': captures,
      };
      final root = GlobalKey();
      addTearDown(() => SystemChrome.setPreferredOrientations([]));
      Future<void> capture(String name) async {
        await tester.pump(const Duration(milliseconds: 150));
        final image =
            await (root.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('${output.path}/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        if (!Platform.isWindows) {
          captures[name] = base64Encode(bytes.buffer.asUint8List());
        }
        image.dispose();
        expect(tester.takeException(), isNull, reason: name);
        checks.add(name);
      }

      Future<void> resize(List<String> options) async {
        final result = await Process.run('powershell.exe', [
          '-NoProfile',
          '-WindowStyle',
          'Hidden',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          '$project/tool/test_native_window.ps1',
          '-ProcessId',
          '$pid',
          ...options,
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
        checks.add('native resize ${options.join(' ')}');
      }

      Future<void> scrollToTop() async {
        final scroll = find.descendant(
          of: find.byKey(const ValueKey('schedule-content-scroll')),
          matching: find.byType(Scrollable),
        );
        tester.state<ScrollableState>(scroll).position.jumpTo(0);
        await tester.pumpAndSettle();
      }

      for (final dark in [false, true]) {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(dark),
            overrides: [
              authProvider.overrideWith(_NativeAuth.new),
              scheduleProvider.overrideWith(_NativeSchedule.new),
              settingsRepositoryProvider.overrideWithValue(
                SettingsRepository(
                  preferences: MemoryRegistrationPreferences(),
                ),
              ),
            ],
            child: RepaintBoundary(
              key: root,
              child: MaterialApp(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                home: const SchedulePage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await scrollToTop();
        await tester.ensureVisible(find.text('第9周'));
        await tester.tap(find.text('第9周'));
        await tester.pumpAndSettle();
        expect(find.text('第1学期·共 16 周'), findsOneWidget);
        await scrollToTop();
        await capture(dark ? 'dark-header' : 'light-header');
        await tester.ensureVisible(
          find.byKey(const ValueKey('schedule-cell-1-2')),
        );
        await tester.pumpAndSettle();
        if (Platform.isWindows) {
          await resize(['-Width', '1440', '-Height', '1000']);
          await capture(dark ? 'dark-desktop' : 'light-desktop');
          await resize(['-Continuous', '-VaryHeight']);
          await resize(['-Width', '390', '-Height', '844']);
        }
        await capture(dark ? 'dark-mobile' : 'light-mobile');
        final grid = find.byType(ScheduleWeekTable);
        expect(tester.widget<ScheduleWeekTable>(grid).week, 9);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SchedulePage)),
          listen: false,
        );
        final schedule =
            container.read(scheduleProvider.notifier) as _NativeSchedule;
        final refresh = Completer<void>();
        schedule.refreshResult = refresh.future;
        await scrollToTop();
        final viewport = find.byKey(const ValueKey('schedule-content-scroll'));
        final viewportRect = tester.getRect(viewport);
        final gridRect = tester.getRect(grid);
        final lastCell = find.byKey(const ValueKey('schedule-cell-7-6'));
        expect(
          tester.getRect(lastCell).bottom,
          closeTo(viewportRect.bottom - 12, 0.1),
        );
        void expectShiftedGrid(String label) {
          expect(find.text(label), findsOneWidget);
          final shiftedViewport = tester.getRect(viewport);
          final distance = shiftedViewport.top - viewportRect.top;
          expect(distance, greaterThan(0));
          expect(shiftedViewport.bottom, closeTo(viewportRect.bottom, 0.1));
          expect(
            tester.getRect(grid),
            rectMoreOrLessEquals(gridRect.shift(Offset(0, distance))),
          );
          expect(
            tester.getBottomRight(find.text(label)).dy,
            lessThan(tester.getTopLeft(grid).dy),
          );
        }

        final pull = await tester.startGesture(viewportRect.center);
        await pull.moveBy(const Offset(0, 120));
        await tester.pump();
        expectShiftedGrid('松开刷新');
        await pull.up();
        await tester.pump();
        await capture(dark ? 'dark-refresh' : 'light-refresh');
        expectShiftedGrid('正在刷新');
        refresh.complete();
        await tester.pumpAndSettle();
        expect(find.text('正在刷新'), findsNothing);
        expect(tester.getRect(grid), gridRect);

        final swipeWidth = tester.getSize(grid).width * 0.64;
        final dayCell = find.byKey(const ValueKey('schedule-cell-4-2'));
        await tester.ensureVisible(dayCell);
        await tester.drag(dayCell, Offset(-swipeWidth, 0));
        await tester.pumpAndSettle();
        expect(tester.widget<ScheduleWeekTable>(grid).week, 10);
        await tester.drag(dayCell, Offset(swipeWidth, 0));
        await tester.pumpAndSettle();
        expect(tester.widget<ScheduleWeekTable>(grid).week, 9);
        final overlapping = find.byKey(const ValueKey('schedule-cell-1-2'));
        await tester.ensureVisible(overlapping);
        await tester.tap(overlapping);
        await tester.pumpAndSettle();
        expect(find.textContaining('2项安排').hitTestable(), findsWidgets);
        await tester.ensureVisible(find.text('创意写作').last);
        await tester.tap(find.text('创意写作').last);
        await tester.pumpAndSettle();
        expect(find.text('第2周、第9周、第16周'), findsOneWidget);
        await capture(dark ? 'dark-detail' : 'light-detail');
        await tester.tap(find.text('知道了'));
        await tester.pumpAndSettle();
        await scrollToTop();
        final agendaTab = find.byKey(const ValueKey('schedule-agenda-tab'));
        await tester.tap(agendaTab);
        await tester.pumpAndSettle();
        await scrollToTop();
        final selectedWeekRect = tester.getRect(find.text('第9周'));
        final pageRect = tester.getRect(find.byType(SchedulePage));
        expect(selectedWeekRect.left, greaterThanOrEqualTo(pageRect.left));
        expect(selectedWeekRect.right, lessThanOrEqualTo(pageRect.right));
        expect(find.text('周一 10月26日'), findsOneWidget);
        expect(find.text('周日 11月1日'), findsOneWidget);
        await capture(dark ? 'dark-agenda' : 'light-agenda');
        final weekTab = find.byKey(const ValueKey('schedule-week-tab'));
        await tester.tap(weekTab);
        await tester.pumpAndSettle();
        await scrollToTop();
        await tester.tap(find.byKey(const ValueKey('schedule-add')));
        await tester.pumpAndSettle();
        expect(find.byType(ScheduleEditor), findsOneWidget);
        await tester.tap(find.byKey(const Key('scheduleTitleField')));
        await tester.enterText(
          find.byKey(const Key('scheduleTitleField')),
          '校园阅读计划',
        );
        await tester.pumpAndSettle();
        await capture(dark ? 'dark-editor' : 'light-editor');
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();

        final sample = fixture();
        const longLocation = '丁山书院东侧阅览室';
        const longTitle = '校园跨专业阅读交流会与学期分享活动';
        schedule.show(
          ScheduleData(
            term: sample.term,
            courses: sample.courses,
            agendas: [
              sample.agendas.single.copyWith(
                title: '阅读',
                location: longLocation,
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        final personalCell = find.byKey(const ValueKey('schedule-cell-3-4'));
        await tester.ensureVisible(personalCell);
        final beforeEdit = tester.getSize(personalCell).height;
        await tester.tap(personalCell);
        await tester.pumpAndSettle();
        await tester.tap(find.text('编辑日程'));
        await tester.pumpAndSettle();
        final editor = find.byType(ScheduleEditor);
        expect(tester.widget<ScheduleEditor>(editor).initial?.title, '阅读');
        final titleField = find.byKey(const Key('scheduleTitleField'));
        await tester.enterText(titleField, longTitle);
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(titleField).controller?.text, longTitle);
        final save = find.byKey(const Key('scheduleSaveButton'));
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'saving long title');
        expect(find.text('保存失败，请稍后重试。'), findsNothing);
        expect(editor, findsNothing);
        expect(
          find.descendant(of: personalCell, matching: find.text(longTitle)),
          findsOneWidget,
        );
        final editedLocation = find.descendant(
          of: personalCell,
          matching: find.text(longLocation),
        );
        expect(tester.getSize(personalCell).height, greaterThan(beforeEdit));
        expect(
          tester.getBottomLeft(editedLocation).dy,
          lessThan(tester.getBottomLeft(personalCell).dy),
        );
        await scrollToTop();
        await capture(
          dark ? 'dark-long-agenda-title' : 'light-long-agenda-title',
        );
        schedule.show(compactFixture());
        await tester.pumpAndSettle();
        final location = find.text('仁者楼301');
        final tile = find.ancestor(
          of: location,
          matching: find.byType(ScheduleTile),
        );
        expect(tester.widget<Text>(location).maxLines, isNull);
        expect(
          tester.getRect(tile).contains(tester.getCenter(location)),
          isTrue,
        );
        expect(
          tester.getBottomLeft(location).dy,
          lessThanOrEqualTo(tester.getBottomLeft(tile).dy),
        );
        await capture(dark ? 'dark-dense-week' : 'light-dense-week');
        if (Platform.isWindows) {
          for (final size in [
            const Size(320, 568),
            const Size(375, 667),
            const Size(1440, 900),
          ]) {
            await resize([
              '-Width',
              '${size.width.toInt()}',
              '-Height',
              '${size.height.toInt()}',
            ]);
            await tester.ensureVisible(
              find.byKey(const ValueKey('schedule-cell-1-6')),
            );
            await tester.pumpAndSettle();
            await capture(
              '${dark ? 'dark' : 'light'}-dense-${size.width.toInt()}',
            );
          }
          await resize(['-Width', '360', '-Height', '756']);
        }
        schedule.show(typicalWeekFixture());
        await tester.pumpAndSettle();
        await scrollToTop();
        if (Platform.isWindows) {
          expect(
            tester.getBottomRight(lastCell).dy,
            closeTo(tester.getBottomRight(viewport).dy - 12, 0.1),
          );
          expect(lastCell.hitTestable(), findsOneWidget);
        }
        for (var day = 1; day <= 7; day++) {
          final cell = tester.getRect(
            find.byKey(ValueKey('schedule-cell-$day-1')),
          );
          expect(cell.left, greaterThanOrEqualTo(0));
          expect(
            cell.right,
            lessThanOrEqualTo(
              tester.getSize(find.byType(SchedulePage)).width + .1,
            ),
          );
        }
        await capture(dark ? 'dark-typical-week' : 'light-typical-week');
        if (!Platform.isWindows) {
          await SystemChrome.setPreferredOrientations([
            DeviceOrientation.landscapeLeft,
          ]);
          await tester.pump(const Duration(seconds: 1));
          await capture(dark ? 'dark-landscape' : 'light-landscape');
          await SystemChrome.setPreferredOrientations([
            DeviceOrientation.portraitUp,
          ]);
          await tester.pump(const Duration(seconds: 1));
        }
      }
    },
  );
}
