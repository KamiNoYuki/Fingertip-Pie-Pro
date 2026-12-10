// 最小样例（已落到 test/，见 docs/testing/test-system.md）：
// ActivityCard Golden Test —— 辅助检查 UI 回归
// 复用 test/activity_card_test.dart 已有的 pump 方式（MaterialApp + Scaffold）。
//
// 首次生成：flutter test test/activity_card_golden_test.dart --update-goldens
// 之后每次比对。基准图在 test/goldens/ 下，随代码一起提交；只在 Linux 上
// 生成与比对。文字用 FontLoader 加载原型字体 Noto Sans SC（08 同款做法），
// 否则测试默认字体会把中文画成方块；另加载 MaterialIcons（图标用）。
// 注意：2026-11-05 的旧基准图是旧版卡片，批 3 卡片按原型重建后已失效，
// 注意：封面 coverUrl 置空，避免 Golden 测试发起真实图片请求；
// 如需覆盖有图状态，改用内存图片或 Mock 图片加载，不直接连生产图床。

import 'package:fingertip_pie/features/activity/data/models/activity.dart';
import 'package:fingertip_pie/features/activity/domain/activity_ranking_service.dart';
import 'package:fingertip_pie/features/activity/presentation/widgets/activity_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/golden_fonts.dart';

void main() {
  setUpAll(() async {
    await loadGoldenFonts();
  });

  goldenTestWidgets('activity card golden: normal variant, 390px', (
    tester,
  ) async {
    const service = ActivityRankingService();
    final now = DateTime(2026, 9, 25, 12);
    final activity = Activity(
      id: '41032',
      title: '校园志愿服务活动',
      location: '校园活动中心',
      startsAt: DateTime(2026, 9, 26, 19),
      endsAt: DateTime(2026, 9, 26, 21),
      enrollBeginAt: DateTime(2026, 9, 23, 12),
      enrollEndAt: DateTime(2026, 9, 25, 18),
      organizer: '信息安全学院青年志愿者协会',
      applicantsNumber: 68,
      totalNumber: 100,
      statusName: '报名中',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 390,
            child: ActivityCard(
              activity: activity,
              businessState: service.evaluate(activity, now),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(ActivityCard),
      matchesGoldenFile('goldens/activity_card_normal_390.png'),
    );
  });
}
