// 定位权限拒绝后仍须出「无法获取精确位置」弹窗（真机 P04 复现）。
//
// 根因：系统权限弹窗本身会让应用短暂切后台，权限结果先于 onResume
// 回到 Dart，因此刚拿到拒绝结果时 isActive() 里的前台态仍为 false。
// 旧实现在 requestPermission() 后先判 isActive()，直接 return，
// 跳过了拒绝弹窗，用户只看到页面回到初始态。
// 修复后拒绝分支不再经过 isActive() 这一关（只以 context.mounted
// 兜底），因此即便 isActive() 为 false（模拟刚切后台未恢复），
// 弹窗仍须出现；点「打开设置」应走 openAppSettings 并返回 false。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/android_location_service.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/sign_location_permission.dart';
import 'package:fingertip_pie/features/privacy/data/privacy_repository.dart';

class DenyingLocation extends AndroidLocationService {
  DenyingLocation(super.ref);
  var openAppSettingsCalled = false;
  @override
  bool get supported => true;
  @override
  Future<AndroidLocationStatus> status() async =>
      const AndroidLocationStatus(fine: false, coarse: false, enabled: true);
  @override
  Future<AndroidLocationStatus> requestPermission() async =>
      const AndroidLocationStatus(fine: false, coarse: false, enabled: true);
  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalled = true;
    return true;
  }

  @override
  Future<void> cancel() async {}
}

void main() {
  testWidgets(
    'denied permission still shows the explanation dialog even when inactive',
    (tester) async {
      late DenyingLocation service;
      bool? result;
      // isActive() 按调用次数变：前两次（requestPermission 之前两次检查）
      // 为 true，让流程走到权限申请；之后为 false，模拟系统弹窗刚关、
      // onResume 还没回来的瞬间。旧实现在申请后先判 isActive()，会
      // 直接 return 而跳过弹窗；修复后拒绝分支不再经过这一关，弹窗必须出现。
      var isActiveCalls = 0;
      bool isActive() {
        isActiveCalls++;
        return isActiveCalls <= 2;
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            privacyChoicesProvider.overrideWithBuild(
              (_, _) async =>
                  const PrivacyChoices(policy: true, location: true),
            ),
            androidLocationServiceProvider.overrideWith((ref) {
              service = DenyingLocation(ref);
              return service;
            }),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async {
                      result = await ensureSignLocationPermission(
                        context: context,
                        ref: ref,
                        service: ref.read(androidLocationServiceProvider),
                        isActive: isActive,
                      );
                    },
                    child: const Text('查找附近活动'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // 先触发 privacyChoicesProvider 构建并等它解析为 AsyncData，
      // 否则 ensure 首次读取会拿到 AsyncLoading（location 为 null）
      // 而误进「使用位置完成签到」同意弹窗，拒绝弹窗就出不来。
      final container = ProviderScope.containerOf(
        tester.element(find.text('查找附近活动')),
      );
      await container.read(privacyChoicesProvider.future);
      await tester.pumpAndSettle();
      await tester.tap(find.text('查找附近活动'));
      await tester.pumpAndSettle();
      // 拒绝后即便 isActive() 为 false，说明弹窗也必须出现。
      expect(find.text('无法获取精确位置'), findsOneWidget);
      expect(find.text('尚未开启精确位置，暂无法使用定位签到。'), findsOneWidget);
      expect(find.text('打开设置'), findsOneWidget);
      await tester.tap(find.text('打开设置'));
      await tester.pumpAndSettle();
      expect(service.openAppSettingsCalled, isTrue);
      expect(result, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'denied permission suppresses the dialog when the page is covered by another route',
    (tester) async {
      // 审查十四低发现：拒绝分支只判 context.mounted 时，页面仍挂载、
      // 却已被其他路由盖住，弹窗会出现在用户已离开的页面上。
      // 修复后拒绝分支还要求当前路由是顶层路由（ModalRoute.isCurrentOf），
      // 否则直接返回 false、不出弹窗。系统权限弹窗是模态的，用户点拒绝
      // 时当前路由仍是顶层路由，所以这道守卫不影响 P04 修复。
      late DenyingLocation service;
      late BuildContext pageContext;
      late WidgetRef pageRef;
      bool? result;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            privacyChoicesProvider.overrideWithBuild(
              (_, _) async =>
                  const PrivacyChoices(policy: true, location: true),
            ),
            androidLocationServiceProvider.overrideWith((ref) {
              service = DenyingLocation(ref);
              return service;
            }),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                pageContext = context;
                pageRef = ref;
                return const Scaffold(
                  body: Center(child: Text('查找附近活动')),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.text('查找附近活动')),
      );
      await container.read(privacyChoicesProvider.future);
      await tester.pumpAndSettle();
      // 再推一个路由盖住首页：首页仍挂载，但不再是当前路由。
      Navigator.of(pageContext).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('其他页面')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('其他页面'), findsOneWidget);
      // 用原页面的 context（已挂载、但路由不是当前）调 ensure，
      // isActive 恒为 true，唯一守卫是路由是否当前。
      result = await ensureSignLocationPermission(
        context: pageContext,
        ref: pageRef,
        service: pageRef.read(androidLocationServiceProvider),
        isActive: () => true,
      );
      await tester.pumpAndSettle();
      // 拒绝弹窗不应出现，也不调设置入口。
      expect(find.text('无法获取精确位置'), findsNothing);
      expect(find.text('打开设置'), findsNothing);
      expect(service.openAppSettingsCalled, isFalse);
      expect(result, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
