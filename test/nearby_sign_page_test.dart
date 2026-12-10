import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:fingertip_pie/features/activity/data/models/nearby_sign_activity.dart';
import 'package:fingertip_pie/features/activity/domain/activity_sign_in.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/nearby_sign_page.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_out_evaluation_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/nearby_sign_provider.dart';
import 'package:fingertip_pie/shared/widgets/proto_icon.dart';
import 'package:fingertip_pie/features/auth/data/models/auth_session.dart';
import 'package:fingertip_pie/features/auth/presentation/providers/auth_provider.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';

class TestLocation extends AndroidLocationService {
  TestLocation(super.ref);
  @override
  bool get supported => true;
  @override
  Future<AndroidLocationStatus> status() async =>
      const AndroidLocationStatus(fine: true, coarse: true, enabled: true);
  @override
  Future<void> cancel() async {}
}

class StubNearby extends NearbySignController {
  @override
  AsyncValue<List<NearbySignActivity>>? build() => null;
  @override
  Future<SignInResult?> search({
    required bool Function() isActive,
    NearbySignActivity? selected,
  }) async {
    if (selected != null) {
      state = null;
      return const SignInResult(SignInResultKind.succeeded);
    }
    state = const AsyncData([
      NearbySignActivity(
        activityId: 1,
        signId: 2,
        buttonType: 1,
        name: '附近活动',
        buttonName: '第一次签到',
        beginTime: '2026-11-06 09:00',
      ),
      NearbySignActivity(
        activityId: 2,
        signId: 3,
        buttonType: 2,
        name: '签退活动',
        buttonName: '签退',
        beginTime: '',
      ),
    ]);
    return null;
  }
}

class UnknownNearby extends NearbySignController {
  @override
  AsyncValue<List<NearbySignActivity>>? build() => const AsyncData([
    NearbySignActivity(
      activityId: 1,
      signId: 1,
      buttonType: null,
      name: '类型缺失',
      buttonName: '',
      beginTime: '09:00',
    ),
    NearbySignActivity(
      activityId: 2,
      signId: 2,
      buttonType: 9,
      name: '未知类型',
      buttonName: '',
      beginTime: '10:00',
    ),
    NearbySignActivity(
      activityId: 3,
      signId: 3,
      buttonType: 2,
      name: '签退批次',
      buttonName: '',
      beginTime: '11:00',
    ),
  ]);
}

class InvalidNearby extends NearbySignController {
  @override
  AsyncValue<List<NearbySignActivity>>? build() => const AsyncData([
    NearbySignActivity(
      activityId: 0,
      signId: 3,
      buttonType: 2,
      name: '无效活动',
      buttonName: '',
      beginTime: '',
    ),
    NearbySignActivity(
      activityId: 2,
      signId: 0,
      buttonType: 2,
      name: '无效批次',
      buttonName: '',
      beginTime: '',
    ),
  ]);
}

void main() {
  testWidgets('unknown nearby button types stay neutral and cannot sign in', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [nearbySignProvider.overrideWith(UnknownNearby.new)],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const NearbySignPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('类型待确认'), findsNWidgets(2));
    expect(find.text('批次开始 09:00'), findsOneWidget);
    expect(find.text('批次开始 10:00'), findsOneWidget);
    expect(find.text('开始签退 11:00'), findsOneWidget);
    // 未知类型没有签到按钮（「定位签到」只剩 AppBar 标题一个 Text，
    // 不在任何 TextButton 里）；卡片本身可点，右侧是箭头。
    expect(
      find.ancestor(of: find.text('定位签到'), matching: find.byType(TextButton)),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate((w) => w is ProtoIcon && w.name == 'arrow'),
      findsNWidgets(2),
    );
    expect(find.text('评价并签退', skipOffstage: false), findsOneWidget);
    for (var width = 1280.0; width >= 320; width -= 40) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets('nearby cards use the <350px compact rules at 320px', (
    tester,
  ) async {
    // 1-18：11 `@media(max-width:350px)`：卡片 padding 12、gap 6、按钮字 10。
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [nearbySignProvider.overrideWith(UnknownNearby.new)],
        child: const MaterialApp(home: NearbySignPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is Padding && w.padding == const EdgeInsets.all(12),
      ),
      findsNWidgets(3),
    );
    final previewButton = tester.widget<TextButton>(
      find.ancestor(of: find.text('评价并签退'), matching: find.byType(TextButton)),
    );
    expect(previewButton.style?.textStyle?.resolve({})?.fontSize, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('declining location consent keeps the nearby list unopened', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async => const PrivacyChoices(policy: true, location: false),
          ),
          androidLocationServiceProvider.overrideWith(
            (ref) => TestLocation(ref),
          ),
          nearbySignProvider.overrideWith(StubNearby.new),
        ],
        child: const MaterialApp(home: NearbySignPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('查找附近活动'));
    await tester.pumpAndSettle();
    expect(find.text('使用位置完成签到'), findsOneWidget);
    await tester.tap(find.text('暂不使用'));
    await tester.pumpAndSettle();
    expect(find.text('附近活动'), findsNothing);
    expect(find.text('使用当前位置发现可签到的活动。'), findsOneWidget);
  });
  testWidgets('nearby list and sign-in reflow while resizing', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          privacyChoicesProvider.overrideWithBuild(
            (_, _) async => const PrivacyChoices(policy: true, location: true),
          ),
          androidLocationServiceProvider.overrideWith(
            (ref) => TestLocation(ref),
          ),
          nearbySignProvider.overrideWith(StubNearby.new),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const NearbySignPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('查找附近活动'));
    await tester.pumpAndSettle();
    expect(find.text('附近活动'), findsOneWidget);
    expect(find.text('评价并签退'), findsOneWidget);
    for (var width = 1280.0; width >= 320; width -= 40) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
    // 卡片上的「定位签到」是 TextButton（AppBar 标题同名，
    // 用 ancestor 定位按钮）；点后先弹确认 sheet。
    final signInButton = find.ancestor(
      of: find.text('定位签到'),
      matching: find.byType(TextButton),
    );
    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pumpAndSettle();
    expect(find.text('确认签到'), findsOneWidget);
    await tester.tap(find.text('确认签到'));
    await tester.pumpAndSettle();
    expect(find.text('签到成功。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'nearby sign-out opens the preview with the listed ids and session',
    (tester) async {
      const session = AuthSession(
        openId: 'open',
        littleOpenId: '',
        jwtToken: 'token',
      );
      SignOutEvaluationRouteContext? received;
      final router = GoRouter(
        initialLocation: '/profile/nearby-sign',
        routes: [
          GoRoute(
            path: '/profile/nearby-sign',
            builder: (_, _) => const NearbySignPage(),
          ),
          GoRoute(
            path: '/activity/:id/evaluation-preview',
            builder: (_, state) {
              received = state.extra as SignOutEvaluationRouteContext;
              return const Scaffold(body: Text('评价预览页面'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWithBuild((_, _) async => session),
            privacyChoicesProvider.overrideWithBuild(
              (_, _) async =>
                  const PrivacyChoices(policy: true, location: true),
            ),
            androidLocationServiceProvider.overrideWith(
              (ref) => TestLocation(ref),
            ),
            nearbySignProvider.overrideWith(StubNearby.new),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('查找附近活动'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('评价并签退'));
      await tester.pumpAndSettle();
      expect(find.text('评价预览页面'), findsOneWidget);
      expect(received!.query.toQueryParameters(), {
        'activityId': 2,
        'signId': 3,
      });
      expect(identical(received!.session, session), isTrue);
    },
  );
  testWidgets('expired session disables the sign-out preview', (tester) async {
    const session = AuthSession(
      openId: 'open',
      littleOpenId: '',
      jwtToken: 'token',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild((_, _) async => session),
          nearbySignProvider.overrideWith(UnknownNearby.new),
        ],
        child: const MaterialApp(home: NearbySignPage()),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NearbySignPage)),
    );
    container.read(authProvider.notifier).invalidateSession('token');
    await tester.pumpAndSettle();
    final button = tester.widget<TextButton>(
      find.ancestor(of: find.text('评价并签退'), matching: find.byType(TextButton)),
    );
    expect(button.onPressed, isNull);
  });
  testWidgets('invalid activity or batch ids cannot open a preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithBuild(
            (_, _) async => const AuthSession(
              openId: 'open',
              littleOpenId: '',
              jwtToken: 'token',
            ),
          ),
          nearbySignProvider.overrideWith(InvalidNearby.new),
        ],
        child: const MaterialApp(home: NearbySignPage()),
      ),
    );
    await tester.pumpAndSettle();
    final buttons = tester
        .widgetList<TextButton>(
          find.ancestor(
            of: find.text('评价并签退'),
            matching: find.byType(TextButton),
          ),
        )
        .toList();
    expect(buttons, hasLength(2));
    expect(buttons.every((button) => button.onPressed == null), isTrue);
  });
}
