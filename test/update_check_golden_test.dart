// U4 更新弹窗金色图：发现新版本（浅/深）、已是最新（浅）、
// 检查失败（浅）、正在检查（浅）、强制更新（浅）。
//
// 首次生成：flutter test test/update_check_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下；只在 Linux 上生成与比对。
// 文字用 FontLoader 加载原型字体 Noto Sans SC（08 同款做法）+ MaterialIcons。
// 画布 428×926、dpr 2.0（08 金色图写法）。
// 注意：正在检查态含转圈（永不停的动画），不用 pumpAndSettle，
// 用固定时长的 pump——假时间下转圈位置确定，金色图可比对。
import 'dart:async';

import 'package:fingertip_pie/app/theme/app_theme.dart';
import 'package:fingertip_pie/core/services/update_check_service.dart';
import 'package:fingertip_pie/shared/widgets/foundation/update_check_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/golden_fonts.dart';

void main() {
  setUpAll(() async {
    await loadGoldenFonts();
  });

  void setCanvas(WidgetTester tester) {
    tester.view.physicalSize = const Size(428 * 2, 926 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  const updateResult = UpdateCheckResult(
    status: UpdateCheckStatus.updateAvailable,
    latestVersion: '0.2.0',
    latestVersionCode: 2,
    downloadUrl: 'https://example.invalid/app.apk',
    updateTitle: '新版来了',
    changelogItems: ['优化活动信息展示和浏览体验', '改进搜索与日程使用体验', '修复部分问题，提升使用稳定性'],
  );

  const forcedResult = UpdateCheckResult(
    status: UpdateCheckStatus.updateAvailable,
    latestVersion: '0.2.0',
    latestVersionCode: 2,
    downloadUrl: 'https://example.invalid/app.apk',
    updateTitle: '新版来了',
    changelogItems: ['优化活动信息展示和浏览体验', '改进搜索与日程使用体验', '修复部分问题，提升使用稳定性'],
    force: true,
  );

  const latestResult = UpdateCheckResult(
    status: UpdateCheckStatus.upToDate,
    latestVersion: '0.1.0+1',
    latestVersionCode: 1,
  );

  const failedResult = UpdateCheckResult(
    status: UpdateCheckStatus.unavailable,
    message: '检查失败，请稍后再试。',
  );

  Future<void> pumpResultDialog(
    WidgetTester tester, {
    required ThemeData theme,
    required UpdateCheckResult result,
    required String golden,
  }) async {
    setCanvas(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    unawaited(
      showUpdateResultDialog(
        tester.element(find.byType(Scaffold)),
        result: result,
        currentVersion: '0.1.0+1',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // 弹窗在 Navigator 的 overlay 里，不在 Scaffold 子树里，
    // 必须对整个 MaterialApp 截图，否则金色图是空白。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$golden'),
    );
  }

  goldenTestWidgets('update found light', (tester) async {
    await pumpResultDialog(
      tester,
      theme: AppTheme.light,
      result: updateResult,
      golden: 'proto_update_light.png',
    );
  });

  goldenTestWidgets('update found dark', (tester) async {
    await pumpResultDialog(
      tester,
      theme: AppTheme.dark,
      result: updateResult,
      golden: 'proto_update_dark.png',
    );
  });

  goldenTestWidgets('already latest light', (tester) async {
    await pumpResultDialog(
      tester,
      theme: AppTheme.light,
      result: latestResult,
      golden: 'proto_update_latest_light.png',
    );
  });

  goldenTestWidgets('check failed light', (tester) async {
    await pumpResultDialog(
      tester,
      theme: AppTheme.light,
      result: failedResult,
      golden: 'proto_update_failed_light.png',
    );
  });

  goldenTestWidgets('forced update light', (tester) async {
    await pumpResultDialog(
      tester,
      theme: AppTheme.light,
      result: forcedResult,
      golden: 'proto_update_forced_light.png',
    );
  });

  goldenTestWidgets('checking light', (tester) async {
    setCanvas(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    unawaited(showUpdateCheckingDialog(tester.element(find.byType(Scaffold))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/proto_update_checking_light.png'),
    );
  });
}
