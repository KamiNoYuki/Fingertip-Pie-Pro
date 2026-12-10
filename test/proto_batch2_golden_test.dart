// 批 2 金色图：登录 / 登录页同意把关（Gate 已删，见批 2 测试注释）/
// 设置（浅色 + 深色）。
//
// 首次生成：flutter test test/proto_batch2_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下，随代码一起提交；只在 Linux 上
// 生成与比对。文字用 FontLoader 加载原型字体 Noto Sans SC（08 同款做法），
// 否则测试默认字体会把中文画成方块。
//
// 登录页雾光在动：只 pump 一帧（100ms），不定 pumpAndSettle（雾光动画
// 永不 settle）；100ms 处的相位由 fake async 时钟决定，可复现。

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/settings_page.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_registration_preferences.dart';
import 'support/golden_fonts.dart';

class _NoUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

class _Theme extends Settings {
  @override
  Future<ThemeMode> build() async => ThemeMode.light;
}

class _SignedOutAuth extends Auth {
  @override
  Future<AuthSession?> build() async => null;
}

class _GateChoices extends PrivacyChoicesController {
  @override
  Future<PrivacyChoices> build() async =>
      const PrivacyChoices(policy: false, location: false);

  @override
  Future<void> acceptPolicy() async {
    state = const AsyncData(PrivacyChoices(policy: true, location: false));
  }
}

void main() {
  setUpAll(() async {
    await loadGoldenFonts();
  });

  void setCanvas(
    WidgetTester tester, {
    double width = 390,
    double height = 844,
  }) {
    tester.view.physicalSize = Size(width * 2, height * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpLogin(WidgetTester tester, ThemeData theme) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_SignedOutAuth.new),
          savedLoginIdentityProvider.overrideWith((ref) async => null),
          currentUserProvider.overrideWith(_NoUser.new),
        ],
        child: MaterialApp(theme: theme, home: const LoginPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> pumpLoginConsent(WidgetTester tester, ThemeData theme) async {
    // 同意把关金色图：填好账号密码 + 勾选同意，登录按钮呈可用金色态。
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_SignedOutAuth.new),
          savedLoginIdentityProvider.overrideWith((ref) async => null),
          currentUserProvider.overrideWith(_NoUser.new),
          privacyChoicesProvider.overrideWith(_GateChoices.new),
        ],
        child: MaterialApp(theme: theme, home: const LoginPage()),
      ),
    );
    // 首帧未 settle 时直接 enterText 会丢输入（实测 openId 仍为空），
    // 先 pump 一帧再填。
    await tester.pump();
    await tester.enterText(find.byKey(const Key('openIdField')), 'open');
    await tester.enterText(find.byKey(const Key('passwordField')), 'secret');
    await tester.tap(find.byKey(const ValueKey('login-consent')));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> pumpSettings(WidgetTester tester, ThemeData theme) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith(_NoUser.new),
          settingsProvider.overrideWith(_Theme.new),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(preferences: MemoryRegistrationPreferences()),
          ),
        ],
        child: MaterialApp(theme: theme, home: const SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  goldenTestWidgets('proto login golden: light', (tester) async {
    setCanvas(tester);
    await pumpLogin(tester, AppTheme.light);
    await expectLater(
      find.byType(LoginPage),
      matchesGoldenFile('goldens/proto_login_light.png'),
    );
  });

  goldenTestWidgets('proto login golden: dark', (tester) async {
    setCanvas(tester);
    await pumpLogin(tester, AppTheme.dark);
    await expectLater(
      find.byType(LoginPage),
      matchesGoldenFile('goldens/proto_login_dark.png'),
    );
  });

  goldenTestWidgets('proto login consent golden: light', (tester) async {
    setCanvas(tester);
    await pumpLoginConsent(tester, AppTheme.light);
    await expectLater(
      find.byType(LoginPage),
      matchesGoldenFile('goldens/proto_login_consent_light.png'),
    );
  });

  goldenTestWidgets('proto login consent golden: dark', (tester) async {
    setCanvas(tester);
    await pumpLoginConsent(tester, AppTheme.dark);
    await expectLater(
      find.byType(LoginPage),
      matchesGoldenFile('goldens/proto_login_consent_dark.png'),
    );
  });

  goldenTestWidgets('proto settings golden: light', (tester) async {
    setCanvas(tester, height: 1200);
    await pumpSettings(tester, AppTheme.light);
    await expectLater(
      find.byType(SettingsPage),
      matchesGoldenFile('goldens/proto_settings_light.png'),
    );
  });

  goldenTestWidgets('proto settings golden: dark', (tester) async {
    setCanvas(tester, height: 1200);
    await pumpSettings(tester, AppTheme.dark);
    await expectLater(
      find.byType(SettingsPage),
      matchesGoldenFile('goldens/proto_settings_dark.png'),
    );
  });
}
