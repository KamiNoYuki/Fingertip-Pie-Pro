// 批 1 基础组件金色图：Toast / StateArtwork / AppPullRefresh 就绪态。
//
// 首次生成：flutter test test/proto_foundation_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下，随代码一起提交；只在 Linux 上
// 生成与比对。文字用 FontLoader 加载原型字体 Noto Sans SC（08 同款做法），
// 否则测试默认字体会把中文画成方块。

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/shared/widgets/foundation/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/golden_fonts.dart';

void main() {
  setUpAll(() async {
    await loadGoldenFonts(materialIcons: false);
  });

  void setCanvas(
    WidgetTester tester, {
    double width = 390,
    double height = 200,
  }) {
    tester.view.physicalSize = Size(width * 2, height * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget host(Widget child, {ThemeData? theme}) => MaterialApp(
    theme: theme ?? AppTheme.light,
    home: Scaffold(body: Center(child: child)),
  );

  goldenTestWidgets('proto toast golden: light', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(host(const AppToast(message: '已加入预报名')));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(AppToast),
      matchesGoldenFile('goldens/proto_toast_light.png'),
    );
  });

  goldenTestWidgets('proto toast golden: dark', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(
      host(const AppToast(message: '已加入预报名'), theme: AppTheme.dark),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(AppToast),
      matchesGoldenFile('goldens/proto_toast_dark.png'),
    );
  });

  goldenTestWidgets('proto state artwork golden: light', (tester) async {
    setCanvas(tester, height: 120);
    await tester.pumpWidget(
      host(
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StateArtwork(isError: false),
            SizedBox(width: 32),
            StateArtwork(isError: true),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Row),
      matchesGoldenFile('goldens/proto_state_artwork_light.png'),
    );
  });

  goldenTestWidgets('proto state artwork golden: dark', (tester) async {
    setCanvas(tester, height: 120);
    await tester.pumpWidget(
      host(
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StateArtwork(isError: false),
            SizedBox(width: 32),
            StateArtwork(isError: true),
          ],
        ),
        theme: AppTheme.dark,
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Row),
      matchesGoldenFile('goldens/proto_state_artwork_dark.png'),
    );
  });

  // 金色图只验提示区（圆环 + 文案）；列表项用无文字色块，避免主题默认字体
  // 在测试里渲染成 tofu 方块污染基线（提示文本已显式指定原型字体）。
  Widget plainList() => ListView.builder(
    itemCount: 30,
    itemBuilder: (context, index) => Container(
      height: 48,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE5E5E8))),
      ),
    ),
  );

  goldenTestWidgets('proto pull refresh ready golden: light', (tester) async {
    setCanvas(tester, height: 300);
    await tester.pumpWidget(
      host(AppPullRefresh(onRefresh: () async {}, child: plainList())),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await gesture.moveBy(const Offset(0, 70));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(AppPullRefresh),
      matchesGoldenFile('goldens/proto_pull_refresh_ready_light.png'),
    );
    await gesture.up();
  });

  goldenTestWidgets('proto pull refresh ready golden: dark', (tester) async {
    setCanvas(tester, height: 300);
    await tester.pumpWidget(
      host(
        AppPullRefresh(onRefresh: () async {}, child: plainList()),
        theme: AppTheme.dark,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await gesture.moveBy(const Offset(0, 70));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(AppPullRefresh),
      matchesGoldenFile('goldens/proto_pull_refresh_ready_dark.png'),
    );
    await gesture.up();
  });
}
