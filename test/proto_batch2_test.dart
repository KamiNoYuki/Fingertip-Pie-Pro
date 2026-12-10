// 批 2  widget 测试：登录（雾光/同意勾选/校验/加载/错误/保存身份）、
// 登录页同意把关 P02（Gate 已删：首屏直进登录页，按钮三条件齐备才可点）、
// 设置行、外观 sheet、导航选中态。
//
// 登录页挂载用精简 ProviderScope：authProvider 与 savedLoginIdentity
// 用假实现覆盖；currentUserProvider 用空用户覆盖，避免登录成功后
// invalidate 触发真实会话读取。

import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/app/theme/proto_tokens.dart';
import 'package:fingertip_pie/core/network/api_exception.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/data/models/saved_login_identity.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/auth/presentation/widgets/login_fog.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/features/privacy/presentation/privacy_pages.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:fingertip_pie/features/settings/data/settings_repository.dart';
import 'package:fingertip_pie/features/settings/presentation/pages/settings_page.dart';
import 'package:fingertip_pie/features/settings/presentation/providers/settings_provider.dart';
import 'package:fingertip_pie/features/settings/presentation/widgets/theme_mode_sheet.dart';
import 'package:fingertip_pie/shared/widgets/app_navigation.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:fingertip_pie/shared/widgets/proto_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_registration_preferences.dart';

class _NoUser extends CurrentUser {
  @override
  Future<UserModel?> build() async => null;
}

class _Theme extends Settings {
  @override
  Future<ThemeMode> build() async => ThemeMode.light;
}

class _FixedUser extends CurrentUser {
  _FixedUser(this.user);
  final UserModel user;
  @override
  Future<UserModel?> build() async => user;
}

class _SignedOutAuth extends Auth {
  void show(AsyncValue<AuthSession?> value) => state = value;

  @override
  Future<AuthSession?> build() async => null;

  @override
  Future<bool> login({
    required String openId,
    String littleOpenId = '',
    String password = '',
  }) async => false;
}

class _SucceedingAuth extends Auth {
  int loginCalls = 0;

  @override
  Future<AuthSession?> build() async => null;

  @override
  Future<bool> login({
    required String openId,
    String littleOpenId = '',
    String password = '',
  }) async {
    loginCalls++;
    state = const AsyncData(null);
    return true;
  }
}

class _GateChoices extends PrivacyChoicesController {
  bool accepted = false;

  @override
  Future<PrivacyChoices> build() async =>
      const PrivacyChoices(policy: false, location: false);

  @override
  Future<void> acceptPolicy() async {
    accepted = true;
    state = const AsyncData(PrivacyChoices(policy: true, location: false));
  }
}

void main() {
  testWidgets(
    'login fog pauses in background and resumes from the same phase',
    (tester) async {
      final binding = tester.binding;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(
        () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
      );
      await tester.pumpWidget(const MaterialApp(home: LoginFog()));
      final builders = find.descendant(
        of: find.byType(LoginFog),
        matching: find.byType(AnimatedBuilder),
      );
      final controller =
          tester.widget<AnimatedBuilder>(builders.first).listenable
              as AnimationController;
      await tester.pump(const Duration(seconds: 1));
      final phase = controller.value;
      expect(phase, greaterThan(0));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(controller.isAnimating, isFalse);
      await tester.pump(const Duration(seconds: 8));
      expect(controller.value, phase);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(controller.value, phase);
      await tester.pump(const Duration(seconds: 1));
      expect(controller.value, greaterThan(phase));
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );

  Future<void> mountLogin(
    WidgetTester tester, {
    Auth Function()? auth,
    SavedLoginIdentity? savedIdentity,
    ThemeData? theme,
    PrivacyChoicesController Function()? choices,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(auth ?? _SignedOutAuth.new),
          savedLoginIdentityProvider.overrideWith((ref) async => savedIdentity),
          currentUserProvider.overrideWith(_NoUser.new),
          privacyChoicesProvider.overrideWith(choices ?? _GateChoices.new),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          home: const LoginPage(),
        ),
      ),
    );
    await tester.pump();
  }

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('login privacy icon uses the muted color in ${theme.brightness}', (
      tester,
    ) async {
      await mountLogin(tester, theme: theme);
      final icon = tester.widget<ProtoIcon>(
        find.byKey(const Key('loginPrivacyIcon')),
      );
      final text = tester.widget<Text>(
        find.byKey(const Key('loginPrivacyText')),
      );
      expect(icon.color, theme.extension<ProtoTokens>()!.loginMuted);
      expect(icon.color, text.style?.color);
    });
  }

  group('login fog', () {
    testWidgets('three blobs animate; reduced motion stays at initial phase', (
      tester,
    ) async {
      await mountLogin(tester);
      expect(find.byType(LoginFog), findsOneWidget);
      // 三团雾光，各一个 AnimationController（一个 AnimatedBuilder 一团）。
      expect(
        find.descendant(
          of: find.byType(LoginFog),
          matching: find.byType(AnimatedBuilder),
        ),
        findsNWidgets(3),
      );
      await tester.pump(const Duration(seconds: 22));
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduced motion does not advance the fog', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_SignedOutAuth.new),
            savedLoginIdentityProvider.overrideWith((ref) async => null),
            currentUserProvider.overrideWith(_NoUser.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: const LoginPage(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      Finder fogTransform() => find.descendant(
        of: find.byType(LoginFog),
        matching: find.byType(Transform),
      );
      final before = tester.widget<Transform>(fogTransform().first).transform;
      await tester.pump(const Duration(seconds: 30));
      // 减弱动效时控制器不启动：30 秒后雾光位移矩阵不变。
      expect(tester.widget<Transform>(fogTransform().first).transform, before);
      expect(tester.takeException(), isNull);
    });
  });

  group('login form', () {
    testWidgets('login button stays disabled until all three conditions hold', (
      tester,
    ) async {
      // 用户 2026-11-20 定：按钮仅在账号、密码、勾选同意三者都满足时可点；
      // 未满足时点按无事发生，hint 文案按缺失项依次提示。
      await mountLogin(tester);
      Finder loginButton() => find.byKey(const Key('loginButton'));
      expect(tester.widget<AppButton>(loginButton()).onPressed, isNull);
      expect(find.text('请填写 OpenId'), findsOneWidget);
      await tester.tap(loginButton());
      await tester.pump();
      expect(find.text('请填写 OpenId'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('openIdField')), 'open');
      await tester.pump();
      expect(tester.widget<AppButton>(loginButton()).onPressed, isNull);
      expect(find.text('请填写智慧移通密码'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('passwordField')), 'secret');
      await tester.pump();
      expect(tester.widget<AppButton>(loginButton()).onPressed, isNull);
      expect(find.text('请阅读并同意隐私政策'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('login-consent')));
      await tester.pump();
      expect(tester.widget<AppButton>(loginButton()).onPressed, isNotNull);
      expect(find.text('账号已填写，开启校园精彩'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('consent alone does not enable the button', (tester) async {
      await mountLogin(tester);
      await tester.tap(find.byKey(const ValueKey('login-consent')));
      await tester.pump();
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .onPressed,
        isNull,
      );
      expect(find.text('请填写 OpenId'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('openIdField')), 'open');
      await tester.enterText(find.byKey(const Key('passwordField')), 'secret');
      await tester.pump();
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('eye toggles password visibility', (tester) async {
      await mountLogin(tester);
      final field = find.byKey(const Key('passwordField'));
      expect(tester.widget<TextField>(field).obscureText, isTrue);
      await tester.tap(find.byTooltip('显示密码'));
      await tester.pump();
      expect(tester.widget<TextField>(field).obscureText, isFalse);
      await tester.tap(find.byTooltip('隐藏密码'));
      await tester.pump();
      expect(tester.widget<TextField>(field).obscureText, isTrue);
    });

    testWidgets('loading disables fields and shows 正在登录', (tester) async {
      await mountLogin(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LoginPage)),
      );
      final auth = container.read(authProvider.notifier) as _SignedOutAuth;
      auth.show(const AsyncLoading());
      await tester.pump();
      expect(find.text('正在登录'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(const Key('openIdField'))).enabled,
        isFalse,
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('passwordField')))
            .enabled,
        isFalse,
      );
    });

    testWidgets('auth failure shows inline without navigation', (tester) async {
      await mountLogin(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LoginPage)),
      );
      final auth = container.read(authProvider.notifier) as _SignedOutAuth;
      auth.show(
        AsyncError(const ApiException('账号信息不正确，请检查后重试。'), StackTrace.current),
      );
      await tester.pump();
      expect(find.text('账号信息不正确，请检查后重试。'), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('saved identity autofills and keeps its hint key', (
      tester,
    ) async {
      await mountLogin(
        tester,
        savedIdentity: const SavedLoginIdentity(
          openId: 'saved-open',
          littleOpenId: '',
          password: 'saved-pass',
        ),
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('openIdField')))
            .controller!
            .text,
        'saved-open',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('passwordField')))
            .controller!
            .text,
        'saved-pass',
      );
      expect(find.byKey(const Key('savedLoginIdentityHint')), findsOneWidget);
    });
  });

  group('login consent', () {
    testWidgets('toggle checks the box and policy opens the policy page', (
      tester,
    ) async {
      await mountLogin(tester);
      expect(find.byKey(const ValueKey('login-consent')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('login-consent')));
      await tester.pump();
      final box = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const ValueKey('login-consent')),
          matching: find.byType(Container),
        ),
      );
      expect(
        (box.decoration as BoxDecoration).color,
        ProtoTokens.light.loginConsentChecked,
      );
      await tester.tap(find.text('我已阅读并同意《隐私政策与第三方SDK》'));
      // 雾光动画永不 settle，用定量 pump 不用 pumpAndSettle。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PrivacyPolicyPage), findsOneWidget);
    });

    testWidgets('unchecked consent blocks login, checking it unblocks', (
      tester,
    ) async {
      final auth = _SucceedingAuth();
      await mountLogin(tester, auth: () => auth);
      await tester.enterText(find.byKey(const Key('openIdField')), 'open');
      await tester.enterText(find.byKey(const Key('passwordField')), 'secret');
      await tester.pump();
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.pump();
      expect(auth.loginCalls, 0);
      await tester.tap(find.byKey(const ValueKey('login-consent')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('loginButton')));
      // 雾光动画永不 settle，用定量 pump 不用 pumpAndSettle。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(auth.loginCalls, 1);
      expect(find.text('登录成功，欢迎回来。'), findsOneWidget);
    });
  });

  group('login consent gate (P02)', () {
    // Gate 已删（用户 2026-11-20 决定）：首屏直进登录页，同意改由
    // 登录页勾选框把关。P02 新实现：同意前唯一网络入口是被禁用的
    // 登录按钮，勾选即版本化记录（privacyPolicyVersion）。

    testWidgets('unaccepted policy lands on login with a disabled button', (
      tester,
    ) async {
      // P02 证据：整机挂载，未同意时首屏就是登录页（不再有 Gate），
      // 登录按钮禁用，点按发不出任何请求。
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            privacyChoicesProvider.overrideWith(_GateChoices.new),
            settingsProvider.overrideWith(_Theme.new),
            // 真实 Auth / 身份读取走安全存储，测试环境无 mock 会一直挂起、
            // 路由永远停在 splash；用已登出桩让重定向走到登录页。
            authProvider.overrideWith(_SignedOutAuth.new),
            currentUserProvider.overrideWith(_NoUser.new),
            savedLoginIdentityProvider.overrideWith((ref) async => null),
          ],
          child: const FingertipPiePro(),
        ),
      );
      // 雾光动画永不 settle，用定量 pump 不用 pumpAndSettle。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('欢迎使用指尖派Pro'), findsNothing);
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('loginButton')))
            .onPressed,
        isNull,
      );
      expect(find.text('请填写 OpenId'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('checking consent on the login page records the consent', (
      tester,
    ) async {
      final choices = _GateChoices();
      await mountLogin(tester, choices: () => choices);
      expect(choices.accepted, isFalse);
      await tester.tap(find.byKey(const ValueKey('login-consent')));
      await tester.pump();
      expect(choices.accepted, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('policy link opens the policy page', (tester) async {
      await mountLogin(tester);
      await tester.tap(find.text('我已阅读并同意《隐私政策与第三方SDK》'));
      // 雾光动画永不 settle，用定量 pump 不用 pumpAndSettle。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PrivacyPolicyPage), findsOneWidget);
    });
  });

  group('settings rows', () {
    Future<void> mountSettings(
      WidgetTester tester, {
      CurrentUser Function()? user,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1200);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWith(user ?? _NoUser.new),
            settingsProvider.overrideWith(_Theme.new),
            settingsRepositoryProvider.overrideWithValue(
              SettingsRepository(preferences: MemoryRegistrationPreferences()),
            ),
          ],
          child: MaterialApp(theme: AppTheme.light, home: const SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('all rows present with keys', (tester) async {
      await mountSettings(tester);
      expect(find.text('设置'), findsOneWidget);
      expect(find.byKey(const Key('appearanceSettingsItem')), findsOneWidget);
      expect(find.text('外观设置'), findsOneWidget);
      expect(
        find.byKey(const Key('wechatVersionSettingsItem')),
        findsOneWidget,
      );
      expect(find.text('微信版本'), findsOneWidget);
      expect(find.byKey(const Key('privacySettingsItem')), findsOneWidget);
      expect(find.text('隐私与权限'), findsOneWidget);
      expect(find.byKey(const Key('aboutSettingsItem')), findsOneWidget);
      expect(find.text('关于指尖派Pro'), findsOneWidget);
      expect(find.byKey(const Key('logoutSettingsItem')), findsOneWidget);
      expect(find.text('退出登录'), findsOneWidget);
      // 「登录状态」行已按用户 2026-11-20 决定删除（原型里没有），
      // 不再断言「已登录」；登录信息改由「登录信息」行弹窗查看。
      expect(find.text('已登录'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('login info row opens the dialog with masked identity', (
      tester,
    ) async {
      // 用户 2026-11-20 定：「登录信息」行可点，弹框显示当前登录信息。
      await mountSettings(
        tester,
        user: () => _FixedUser(
          const UserModel(openId: 'test-open-123', studyNumber: '20240001'),
        ),
      );
      expect(find.byKey(const Key('loginInfoSettingsItem')), findsOneWidget);
      expect(find.text('test••••-123'), findsOneWidget);
      await tester.tap(find.byKey(const Key('loginInfoSettingsItem')));
      await tester.pumpAndSettle();
      expect(find.text('登录信息'), findsWidgets);
      expect(find.text('test••••-123'), findsWidgets);
      expect(find.text('20240001'), findsOneWidget);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      expect(find.text('20240001'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('appearance row opens the theme sheet', (tester) async {
      await mountSettings(tester);
      await tester.tap(find.byKey(const Key('appearanceSettingsItem')));
      await tester.pumpAndSettle();
      final sheet = find.byType(ThemeModeSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('跟随系统')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('浅色模式')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('深色模式')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('wechat row opens the version dialog', (tester) async {
      await mountSettings(tester);
      await tester.tap(find.byKey(const Key('wechatVersionSettingsItem')));
      await tester.pumpAndSettle();
      expect(find.text('微信版本'), findsWidgets);
      expect(find.byKey(const Key('wechatVersionField')), findsOneWidget);
      expect(find.text('保存'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('navigation', () {
    testWidgets('mobile nav: 81 high, selected item gold', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            bottomNavigationBar: AppNavigation(selectedIndex: 1),
            body: SizedBox.shrink(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final nav = find.byType(AppNavigation);
      expect(tester.getSize(nav).height, 81);
      expect(find.text('活动'), findsOneWidget);
      expect(find.text('日程'), findsOneWidget);
      expect(find.text('我的'), findsOneWidget);
      final selectedLabel = tester.widget<Text>(find.text('日程'));
      expect(
        selectedLabel.style?.color,
        ProtoTokens.light.navigation.selectedLabel,
      );
      final unselectedLabel = tester.widget<Text>(find.text('活动'));
      expect(unselectedLabel.style?.color, ProtoTokens.light.navigation.label);
      final selected = find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.selected == true,
      );
      expect(selected, findsOneWidget);
      expect(tester.getSize(selected).height, greaterThanOrEqualTo(48));
      final difference = ProtoTokens.light.navigation.selectedLabel
          .computeLuminance();
      final surface = ProtoTokens.light.surface.computeLuminance();
      expect((surface + 0.05) / (difference + 0.05), greaterThanOrEqualTo(4.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('desktop rail keeps 3 destinations and selected index', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Row(
              children: [
                DesktopNavigation(selectedIndex: 2),
                Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.selectedIndex, 2);
      expect(find.text('活动'), findsOneWidget);
      expect(find.text('日程'), findsOneWidget);
      expect(find.text('我的'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
