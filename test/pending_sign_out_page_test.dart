import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/data/repositories/activity_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/pending_sign_out_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/pending_sign_out_provider.dart';

void main() {
  for (final width in [320.0, 800.0, 1280.0]) {
    testWidgets('groups show correct data and organized activities at $width', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({});
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pendingSignOutProvider((status: 2, page: 1)).overrideWith(
              (ref) async =>
                  const PendingSignOutPage(records: [], total: 0, rawCount: 0),
            ),
            pendingSignOutProvider((status: 3, page: 1)).overrideWith(
              (ref) async => const PendingSignOutPage(
                records: [
                  PendingSignOutActivity(
                    Activity(id: '5', title: '组织活动', location: ''),
                    true,
                  ),
                ],
                total: 1,
                rawCount: 1,
              ),
            ),
          ],
          child: const MaterialApp(home: PendingSignOutPageView()),
        ),
      );
      await tester.pumpAndSettle();
      // 两组同屏（U27），不再用 tab 切换：签退中组为空，未签退组有 1 条。
      expect(find.text('签退中'), findsOneWidget);
      expect(find.text('0 项'), findsOneWidget);
      // 「未签退」出现两次：组头 + 卡片上的组标签。
      expect(find.text('未签退'), findsNWidgets(2));
      expect(find.text('1 项'), findsOneWidget);
      expect(find.text('暂无活动'), findsOneWidget);
      expect(find.text('组织活动'), findsOneWidget);
      expect(find.text('组织活动请在小程序中查看'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('late response for one group does not disturb the other group', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final delayed = Completer<PendingSignOutPage>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pendingSignOutProvider((status: 2, page: 1))
              .overrideWith((ref) => delayed.future),
          pendingSignOutProvider((status: 3, page: 1)).overrideWith(
            (ref) async => const PendingSignOutPage(
              records: [
                PendingSignOutActivity(
                  Activity(id: '3', title: '未签退活动', location: ''),
                  false,
                ),
              ],
              total: 1,
              rawCount: 1,
            ),
          ),
        ],
        child: const MaterialApp(home: PendingSignOutPageView()),
      ),
    );
    // 两组同屏：签退中组还在加载（转圈，pumpAndSettle 会超时），
    // 用有界 pump 等未签退组出数据。
    await tester.pump();
    await tester.pump();
    expect(find.text('未签退活动'), findsOneWidget);
    expect(find.text('签退中活动'), findsNothing);
    delayed.complete(
      const PendingSignOutPage(
        records: [
          PendingSignOutActivity(
            Activity(id: '2', title: '签退中活动', location: ''),
            false,
          ),
        ],
        total: 1,
        rawCount: 1,
      ),
    );
    await tester.pumpAndSettle();
    // 迟到响应落在自己组里，未签退组的内容不受影响。
    expect(find.text('未签退活动'), findsOneWidget);
    expect(find.text('签退中活动'), findsOneWidget);
  });

  testWidgets('returning from details refreshes both lists', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    var calls = 0;
    final router = GoRouter(
      initialLocation: '/pending',
      routes: [
        GoRoute(
          path: '/pending',
          builder: (_, _) => const PendingSignOutPageView(),
        ),
        GoRoute(
          path: '/activity/:id',
          builder: (_, state) =>
              Scaffold(body: Text('详情 ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pendingSignOutProvider((status: 2, page: 1))
              .overrideWith((ref) async {
                calls++;
                return const PendingSignOutPage(
                  records: [
                    PendingSignOutActivity(
                      Activity(id: '5', title: '活动', location: ''),
                      false,
                    ),
                  ],
                  total: 1,
                  rawCount: 1,
                );
              }),
          pendingSignOutProvider((status: 3, page: 1)).overrideWith(
            (ref) async =>
                const PendingSignOutPage(records: [], total: 0, rawCount: 0),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('活动'));
    await tester.pumpAndSettle();
    expect(find.text('详情 5'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(calls, 2);
  });

  testWidgets('continuous resizing with large text stays usable', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          for (final status in [2, 3])
            pendingSignOutProvider((status: status, page: 1)).overrideWith(
              (ref) async => const PendingSignOutPage(
                records: [
                  PendingSignOutActivity(
                    Activity(
                      id: '5',
                      title: '这是一个需要自动换行的较长活动名称',
                      location: '校园活动地点',
                    ),
                    true,
                  ),
                ],
                total: 1,
                rawCount: 1,
              ),
            ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const PendingSignOutPageView(),
        ),
      ),
    );
    for (var width = 1280.0; width >= 320; width -= 80) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
  });
}
