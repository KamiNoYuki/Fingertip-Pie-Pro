import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/app/theme/proto_tokens.dart';
import 'package:fingertip_pie/core/constants/app_constants.dart';
import 'package:fingertip_pie/core/widgets/app_logo.dart';
import 'package:fingertip_pie/features/home/presentation/pages/splash_page.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/about_page.dart';
import 'package:fingertip_pie/shared/widgets/app_navigation.dart';
import 'package:fingertip_pie/shared/widgets/foundation/brand_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Unified M2 brand logo & mark', () {
    testWidgets('BrandMark renders across light, dark, and monochrome modes', (
      tester,
    ) async {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: Row(
                children: [
                  BrandMark(size: 16),
                  BrandMark(size: 23),
                  BrandMark(size: 28),
                  BrandMark(size: 48, color: Color(0xFFC77A19)),
                ],
              ),
            ),
          ),
        );
        expect(find.byType(BrandMark), findsNWidgets(4));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('SplashPage uses warm theme surface and displays AppLogo', (
      tester,
    ) async {
      for (final entry in [
        (AppTheme.light, ProtoTokens.light.extraViewBg),
        (AppTheme.dark, ProtoTokens.dark.extraViewBg),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(entry.$1.brightness),
            theme: entry.$1,
            home: const SplashPage(),
          ),
        );
        expect(find.byType(AppLogo), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppLogo),
            matching: find.bySemanticsLabel(AppConstants.appName),
          ),
          findsOneWidget,
        );
        final decorated = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(SplashPage),
            matching: find.byType(DecoratedBox),
          ),
        );
        expect((decorated.decoration as BoxDecoration).color, entry.$2);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('DesktopNavigation displays BrandMark instead of placeholder', (
      tester,
    ) async {
      for (final width in [1000.0, 1280.0]) {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: Row(
                children: [
                  DesktopNavigation(selectedIndex: 0),
                  Expanded(child: SizedBox()),
                ],
              ),
            ),
          ),
        );
        expect(find.byType(BrandMark), findsOneWidget);
        expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('AboutPage displays AppLogo instead of BrandMark', (
      tester,
    ) async {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(theme.brightness),
            theme: theme,
            home: const AboutPage(),
          ),
        );
        await tester.pump();
        expect(find.byType(AppLogo), findsOneWidget);
        expect(find.byType(BrandMark), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
