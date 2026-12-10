import 'package:fingertip_pie/app/app.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/pages/login_page.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';
import 'package:fingertip_pie/features/profile/data/models/user_model.dart';
import 'package:fingertip_pie/features/profile/presentation/providers/user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app renders its startup shell', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async =>
                const PrivacyChoices(policy: false, location: false),
          ),
          // 真实 Auth / 身份读取走安全存储，测试环境无 mock 会一直挂起、
          // 路由永远停在 splash；用已登出桩让重定向走到登录页。
          authProvider.overrideWithBuild(
            (_, _) async => null as AuthSession?,
          ),
          currentUserProvider.overrideWithBuild(
            (_, _) async => null as UserModel?,
          ),
          savedLoginIdentityProvider.overrideWith((ref) async => null),
        ],
        child: const FingertipPiePro(),
      ),
    );
    // 登录页雾光动画永不 settle，用有界 pump 不用 pumpAndSettle。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    // Gate 已删（用户 2026-11-20）：首屏直进登录页，不再有独立同意页。
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('欢迎回来'), findsOneWidget);
    expect(find.text('欢迎使用指尖派Pro'), findsNothing);
  });
}
