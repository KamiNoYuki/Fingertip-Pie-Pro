// 骨架屏跟随当前主题：自定义灰条底色浅色 #EEECE8、深色 #302D29，
// 与 proto_tokens 的 plazaSkeletonBlock 一致；离屏保留的分支切换
// 主题后也要跟着变（IndexedStack 两分支同测）。
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('retained activity skeletons follow the active app theme', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final mode = ValueNotifier(ThemeMode.dark);
    final branch = ValueNotifier(0);
    addTearDown(mode.dispose);
    addTearDown(branch.dispose);

    await tester.pumpWidget(
      ValueListenableBuilder<ThemeMode>(
        valueListenable: mode,
        builder: (context, value, _) => MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: value,
          themeAnimationDuration: Duration.zero,
          home: Scaffold(
            body: ValueListenableBuilder<int>(
              valueListenable: branch,
              builder: (context, index, _) => IndexedStack(
                index: index,
                children: const [
                  SingleChildScrollView(
                    child: ActivityPlaceholder(key: Key('home'), itemCount: 1),
                  ),
                  SingleChildScrollView(
                    child: ActivityPlaceholder(
                      key: Key('square'),
                      itemCount: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // 灰条底色 Container（高光渐变块用 decoration 不带 color，不会误判）。
    Finder blocks(Color color, String key) => find.descendant(
      of: find.byKey(Key(key), skipOffstage: false),
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.color == color,
        skipOffstage: false,
      ),
      skipOffstage: false,
    );
    void expectBlockColors(Color color) {
      expect(blocks(color, 'home'), findsWidgets);
      expect(blocks(color, 'square'), findsWidgets);
    }

    const lightBlock = Color(0xFFEEECE8);
    const darkBlock = Color(0xFF302D29);
    expectBlockColors(darkBlock);
    expect(blocks(lightBlock, 'home'), findsNothing);
    mode.value = ThemeMode.light;
    await tester.pump();
    await tester.pump();
    expectBlockColors(lightBlock);
    expect(blocks(darkBlock, 'home'), findsNothing);
    branch.value = 1;
    await tester.pump();
    expectBlockColors(lightBlock);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    mode.value = ThemeMode.dark;
    await tester.pump();
    await tester.pump();
    expectBlockColors(darkBlock);
    mode.value = ThemeMode.system;
    await tester.pump();
    await tester.pump();
    expectBlockColors(lightBlock);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    await tester.pump();
    expectBlockColors(darkBlock);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
