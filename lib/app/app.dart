import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_constants.dart';
import '../features/settings/presentation/providers/settings_provider.dart';
import 'router/app_router.dart';
import '../features/activity/presentation/providers/activity_registration_queue_provider.dart';
import 'theme/app_theme.dart';

class FingertipPiePro extends ConsumerWidget {
  const FingertipPiePro({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode =
        ref.watch(settingsProvider).asData?.value ?? ThemeMode.system;
    // 2026-11-20 用户决定：首屏不再是隐私 Gate，直进路由（未登录落登录页）。
    // 隐私同意改由登录页的勾选框把关：登录按钮仅在账号、密码、勾选都
    // 满足时可点，勾选即记录版本化同意；未同意前发不出任何登录请求，
    // P02「同意前无网络」仍成立，见隐私 P0 闭合表。
    ref.read(activityRegistrationQueueProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(appRouterProvider),
      builder: _systemOverlay,
    );
  }
}

Widget _systemOverlay(BuildContext context, Widget? child) {
  final brightness = Theme.of(context).brightness;
  return AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: brightness == Brightness.dark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarIconBrightness: brightness == Brightness.dark
          ? Brightness.light
          : Brightness.dark,
      statusBarBrightness: brightness,
    ),
    child: child ?? const SizedBox.shrink(),
  );
}
