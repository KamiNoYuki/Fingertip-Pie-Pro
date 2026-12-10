import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fingertip_pie/features/activity/data/repositories/sign_history_repository.dart';
import 'package:fingertip_pie/features/activity/presentation/pages/sign_history_page.dart';
import 'package:fingertip_pie/features/activity/presentation/providers/sign_history_provider.dart';
import 'package:fingertip_pie/shared/widgets/foundation/proto_pf.dart';

void main() {
  testWidgets(
    'history load more remains usable during resizing at large text',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final records = List.generate(
        10,
        (i) => SignHistoryRecord(
          activityId: i + 1,
          name: '需要换行的较长活动名称 $i',
          beginTime: '',
          siteName: '',
          signedNumber: 0,
          signNumber: 1,
          signOutNumber: 0,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            signHistoryPageProvider(1).overrideWith(
              (ref) async => SignHistoryPageResult(records: records, total: 11),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const SignHistoryPage(),
          ),
        ),
      );
      for (var width = 1280.0; width >= 320; width -= 40) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
      await tester.scrollUntilVisible(find.text('加载更多'), 300);
      expect(find.text('加载更多'), findsOneWidget);
    },
  );
  for (final total in <int?>[10, 11, null]) {
    testWidgets(
      'history full page respects total $total and can load the next page',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({});
        var secondPageReads = 0;
        final firstPage = List.generate(
          10,
          (i) => SignHistoryRecord(
            activityId: i + 1,
            name: '活动 $i',
            beginTime: '',
            siteName: '',
            signedNumber: 0,
            signNumber: 1,
            signOutNumber: 0,
          ),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              signHistoryPageProvider(1).overrideWith(
                (ref) async =>
                    SignHistoryPageResult(records: firstPage, total: total),
              ),
              signHistoryPageProvider(2).overrideWith((ref) async {
                secondPageReads++;
                return const SignHistoryPageResult(records: [], total: 10);
              }),
            ],
            child: const MaterialApp(home: SignHistoryPage()),
          ),
        );
        await tester.pumpAndSettle();
        final load = find.text('加载更多');
        if (total == 10) {
          expect(load, findsNothing);
          expect(secondPageReads, 0);
        } else {
          await tester.scrollUntilVisible(load, 300);
          await tester.tap(load);
          await tester.pumpAndSettle();
          expect(secondPageReads, 1);
          expect(load, findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final width in [320.0, 800.0, 1280.0]) {
    testWidgets('history and batch sheet work at width $width', (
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
            signHistoryPageProvider(1).overrideWith(
              (ref) async => const SignHistoryPageResult(
                records: [
                  SignHistoryRecord(
                    activityId: 12,
                    name: '测试活动',
                    beginTime: '2026-11-05',
                    siteName: '教室',
                    signedNumber: 1,
                    signNumber: 2,
                    signOutNumber: 0,
                  ),
                ],
              ),
            ),
            signBatchesProvider((activityId: 12, type: 2)).overrideWith(
              (ref) async => [
                const SignBatch(
                  name: '签退',
                  beginTime: '',
                  endTime: '',
                  statusName: '未签退',
                ),
              ],
            ),
          ],
          child: const MaterialApp(home: SignHistoryPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('测试活动'), findsOneWidget);
      // 批次按钮是 ProtoPfBatchButton（标签与数值分开渲染），
      // 按 label 定位签退按钮；点后弹 bottom sheet（G8）。
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is ProtoPfBatchButton && w.label == '签退',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('签退批次'), findsOneWidget);
      expect(find.text('未签退'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final scenario in [
    (type: 1, status: 1, name: '', expected: '已签到'),
    (type: 1, status: '0', name: '', expected: '未签到'),
    (type: 2, status: '1', name: '', expected: '已签退'),
    (type: 2, status: 0, name: '', expected: '未签退'),
    (type: 2, status: 9, name: '', expected: '未签到'),
    (type: 1, status: null, name: '', expected: '未签到'),
    (type: 2, status: 0, name: '服务端状态', expected: '服务端状态'),
  ]) {
    testWidgets(
      'history type ${scenario.type} status ${scenario.status} displays ${scenario.expected}',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({});
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              signHistoryPageProvider(1).overrideWith(
                (ref) async => const SignHistoryPageResult(
                  records: [
                    SignHistoryRecord(
                      activityId: 12,
                      name: '测试活动',
                      beginTime: '',
                      siteName: '',
                      signedNumber: 1,
                      signNumber: 2,
                      signOutNumber: 0,
                    ),
                  ],
                ),
              ),
              signBatchesProvider((activityId: 12, type: scenario.type))
                  .overrideWith(
                    (ref) async => [
                      SignBatch.fromJson({
                        'name': '批次',
                        'signStatus': scenario.status,
                        'signStatusName': scenario.name,
                      }),
                    ],
                  ),
            ],
            child: const MaterialApp(home: SignHistoryPage()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byWidgetPredicate(
            (w) =>
                w is ProtoPfBatchButton &&
                w.label == (scenario.type == 1 ? '签到' : '签退'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(scenario.expected), findsOneWidget);
        expect(find.text('状态未知'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
