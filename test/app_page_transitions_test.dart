import 'package:fingertip_pie/app/theme/app_motion.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.windows]) {
    testWidgets('pages slide in and out on $platform', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 600);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: AppTheme.light.copyWith(platform: platform),
          home: const Scaffold(key: Key('firstPage'), body: Text('首页')),
        ),
      );
      navigator.currentState!.push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              const Scaffold(key: Key('secondPage'), body: Text('详情')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(find.byKey(const Key('firstPage'))).dx,
        lessThan(0),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('secondPage'))).dx,
        greaterThan(0),
      );
      await tester.pumpAndSettle();
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(find.byKey(const Key('firstPage'))).dx,
        lessThan(0),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('secondPage'))).dx,
        greaterThan(0),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(const Key('firstPage'))).dx, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('reduced motion removes the page slide', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        theme: AppTheme.light.copyWith(platform: TargetPlatform.android),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const Scaffold(body: Text('首页')),
      ),
    );
    navigator.currentState!.push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            const Scaffold(key: Key('secondPage'), body: Text('详情')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(tester.getTopLeft(find.byKey(const Key('secondPage'))).dx, 0);
    await tester.pump(AppMotion.pageTransition);
    expect(tester.takeException(), isNull);
  });

  test('iOS retains the native edge back gesture builder', () {
    expect(
      AppTheme.light.pageTransitionsTheme.builders[TargetPlatform.iOS],
      isA<CupertinoPageTransitionsBuilder>(),
    );
  });
}
