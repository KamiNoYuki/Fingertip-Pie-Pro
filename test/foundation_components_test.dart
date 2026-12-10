import 'package:fingertip_pie/app/theme/app_radius.dart';
import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child, {ThemeData? theme}) => MaterialApp(
    theme: theme ?? AppTheme.light,
    home: Scaffold(body: child),
  );

  testWidgets('AppButton renders variants and loading disables interaction', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      host(
        Column(
          children: [
            AppButton(label: '主要操作', onPressed: () => presses++),
            AppButton(
              label: '次要操作',
              variant: AppButtonVariant.secondary,
              onPressed: () => presses++,
            ),
            AppButton(
              label: '加载中',
              isLoading: true,
              onPressed: () => presses++,
            ),
          ],
        ),
      ),
    );

    expect(find.text('主要操作'), findsOneWidget);
    expect(find.text('次要操作'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('主要操作'));
    expect(presses, 1);
    expect(
      tester.widgetList<FilledButton>(find.byType(FilledButton)).last.onPressed,
      isNull,
    );
  });

  testWidgets('AppCard uses the card radius and renders content', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const AppCard(variant: AppCardVariant.outlined, child: Text('卡片内容')),
      ),
    );

    expect(find.text('卡片内容'), findsOneWidget);
    final card = tester.widget<Card>(find.byType(Card));
    final shape = card.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(AppRadius.card));
    expect(shape.side.style, BorderStyle.solid);
  });

  testWidgets('dialog filled actions match text button dimensions', (
    tester,
  ) async {
    var presses = 0;
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        host(
          AlertDialog(
            actions: [
              TextButton(onPressed: () {}, child: const Text('操作')),
              AppDialogAction(
                child: FilledButton(
                  key: const Key('dialogFilledAction'),
                  onPressed: () => presses++,
                  child: const Text('操作'),
                ),
              ),
            ],
          ),
          theme: theme,
        ),
      );
      expect(
        tester.getSize(find.byType(FilledButton)),
        tester.getSize(find.byType(TextButton)),
      );
      expect(tester.getSize(find.byType(FilledButton)).height, 48);
      await tester.tap(find.byKey(const Key('dialogFilledAction')));
    }
    expect(presses, 2);

    await tester.pumpWidget(
      host(FilledButton(onPressed: () {}, child: const Text('普通按钮'))),
    );
    expect(tester.getSize(find.byType(FilledButton)).height, 52);
  });

  testWidgets('AppText maps semantic style and overflow', (tester) async {
    await tester.pumpWidget(
      host(
        const AppText(
          '语义标题',
          style: AppTextStyle.headline,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    final text = tester.widget<Text>(find.text('语义标题'));
    final expected = Theme.of(tester.element(find.text('语义标题')))
        .textTheme
        .headlineMedium!;
    expect(text.style?.fontSize, expected.fontSize);
    expect(text.style?.fontWeight, expected.fontWeight);
    expect(text.style?.height, expected.height);
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('AppSectionHeader uses the theme titleMedium style', (
    tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        host(
          const AppSectionHeader(title: '分组标题', subtitle: '说明'),
          theme: theme,
        ),
      );
      final text = tester.widget<Text>(find.text('分组标题'));
      final actualTheme = Theme.of(tester.element(find.text('分组标题')));
      expect(text.style, actualTheme.textTheme.titleMedium);
      expect(find.text('说明'), findsOneWidget);
    }
  });

  testWidgets('AppEmptyState renders optional action', (tester) async {
    var acted = false;
    await tester.pumpWidget(
      host(
        AppEmptyState(
          icon: Icons.event_busy_outlined,
          title: '暂无内容',
          description: '换个条件再试试',
          actionLabel: '清除筛选',
          onAction: () => acted = true,
        ),
      ),
    );

    expect(find.text('暂无内容'), findsOneWidget);
    expect(find.text('换个条件再试试'), findsOneWidget);
    await tester.tap(find.text('清除筛选'));
    expect(acted, isTrue);
  });

  testWidgets('native dialogs inherit compact campus typography', (
    tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        host(
          const AlertDialog(title: Text('确认操作'), content: Text('请检查活动时间和地点。')),
          theme: theme,
        ),
      );
      expect(
        DefaultTextStyle.of(tester.element(find.text('确认操作'))).style.fontSize,
        17,
      );
      expect(
        DefaultTextStyle.of(tester.element(find.text('请检查活动时间和地点。')))
            .style
            .fontSize,
        14,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('AppErrorState exposes retry action', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      host(
        AppErrorState(message: '网络连接失败', onRetry: () => retries++),
        theme: AppTheme.dark,
      ),
    );

    expect(find.text('加载失败'), findsOneWidget);
    expect(find.text('网络连接失败'), findsOneWidget);
    await tester.tap(find.text('重试'));
    expect(retries, 1);
  });
}
