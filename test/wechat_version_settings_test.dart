import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/features/settings/presentation/widgets/wechat_version_dialog.dart';

// ignore: must_be_immutable
class MemoryVersions implements SharedPreferencesAsync {
  String? value;
  bool failWrites = false;
  Completer<void>? writeGate;
  @override
  Future<String?> getString(String key) async => value;
  @override
  Future<void> setString(String key, String value) async {
    await writeGate?.future;
    if (failWrites) throw StateError('write failed');
    this.value = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestScreen extends ConsumerWidget {
  const TestScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(wechatVersionProvider).asData?.value;
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: version == null
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => WechatVersionDialog(initialVersion: version),
                ),
          child: Text(version ?? 'loading'),
        ),
      ),
    );
  }
}

void main() {
  testWidgets(
    'version dialog validates, saves, persists, cancels and resizes',
    (tester) async {
      final prefs = MemoryVersions();
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsRepositoryProvider.overrideWithValue(
              SettingsRepository(preferences: prefs),
            ),
          ],
          child: const MaterialApp(home: TestScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('8.0.80'), findsOneWidget);
      await tester.tap(find.text('8.0.80'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('wechatVersionField')),
        '8.0*bad',
      );
      await tester.tap(find.byKey(const Key('saveWechatVersion')));
      await tester.pumpAndSettle();
      expect(find.textContaining('请输入由数字和点'), findsOneWidget);
      expect(prefs.value, isNull);
      await tester.enterText(
        find.byKey(const Key('wechatVersionField')),
        ' 8.0.81.123 ',
      );
      prefs.failWrites = true;
      await tester.tap(find.byKey(const Key('saveWechatVersion')));
      await tester.pumpAndSettle();
      expect(find.text('保存失败，请重试。'), findsOneWidget);
      prefs.failWrites = false;
      for (var width = 320; width <= 1280; width += 40) {
        tester.view.physicalSize = Size(width.toDouble(), 800);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('saveWechatVersion')));
      await tester.pumpAndSettle();
      expect(prefs.value, '8.0.81.123');
      expect(find.text('8.0.81.123'), findsOneWidget);
      await tester.tap(find.text('8.0.81.123'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('wechatVersionField')),
        '9.0.0',
      );
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(prefs.value, '8.0.81.123');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('cannot dismiss while a save is in progress', (tester) async {
    final prefs = MemoryVersions()..writeGate = Completer<void>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: prefs),
          ),
        ],
        child: const MaterialApp(home: TestScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('8.0.80'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveWechatVersion')));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byKey(const Key('wechatVersionField')), findsOneWidget);
    prefs.writeGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wechatVersionField')), findsNothing);
  });
}
