// 活动列表骨架屏（08 `widgets/skeleton_row.dart` 的 `_Block` 做法：
// 纯灰条 + 圆角 + 1.6s 扫过高光，无图标、无进度色；原型 `.skeleton-*`
// 就是灰条，封面中央不画白圈、徽章条内不带小图标、进度条不呈金色）。
//
// 刻意不用 Skeletonizer 套壳：它会把卡片里的真实图标/进度条也包进
// 闪烁，导致封面白圈、徽章图标、金色进度条（分流表 1-2）。

import 'package:flutter/material.dart';

import '../../../../app/theme/proto_tokens.dart';
import 'activity_card_grid.dart';

class ActivityPlaceholder extends StatefulWidget {
  const ActivityPlaceholder({super.key, this.itemCount});

  final int? itemCount;

  @override
  State<ActivityPlaceholder> createState() => _ActivityPlaceholderState();
}

class _ActivityPlaceholderState extends State<ActivityPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '活动列表加载中',
    child: ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) => ActivityCardGrid(
          itemCount:
              widget.itemCount ??
              (constraints.maxWidth < 600
                  ? 3
                  : constraints.maxWidth < 1200
                  ? 4
                  : 6),
          itemBuilder: (context, index) => _SkeletonRow(animation: _controller),
        ),
      ),
    ),
  );
}

/// 骨架行：封面块 + 标题块 + 徽章块 + 2 行 meta + 容量行 + 进度条，
// 几何与 `ActivityCard` 一致（封面宽 43% 上限 163、高 = 宽×232/322）。
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        final coverWidth = (constraints.maxWidth * 0.43).clamp(0.0, 163.0);
        final coverHeight = coverWidth * 232 / 322;
        return Container(
          padding: const EdgeInsets.only(bottom: 15),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.divider)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _Block(
                animation: animation,
                width: coverWidth,
                height: coverHeight,
                radius: 11,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 原型 `.skeleton-title` 宽 95%。
                    FractionallySizedBox(
                      widthFactor: 0.95,
                      alignment: Alignment.centerLeft,
                      child: _Block(
                        animation: animation,
                        width: double.infinity,
                        height: 15,
                        radius: 5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _Block(
                      animation: animation,
                      width: 56,
                      height: 16,
                      radius: 9,
                    ),
                    const SizedBox(height: 7),
                    _MetaLine(animation: animation, textWidth: 0.67),
                    _MetaLine(animation: animation, textWidth: 0.51),
                    const SizedBox(height: 0),
                    Row(
                      children: [
                        _Block(
                          animation: animation,
                          width: 14,
                          height: 14,
                          radius: 5,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          // 原型 `.skeleton-capacity.skeleton-text` 宽 44%。
                          child: FractionallySizedBox(
                            widthFactor: 0.44,
                            alignment: Alignment.centerLeft,
                            child: _Block(
                              animation: animation,
                              width: double.infinity,
                              height: 9,
                              radius: 5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(left: 21),
                      child: _Block(
                        animation: animation,
                        width: double.infinity,
                        height: 3,
                        radius: 6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.animation, required this.textWidth});
  final Animation<double> animation;
  final double textWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          _Block(animation: animation, width: 14, height: 14, radius: 5),
          const SizedBox(width: 7),
          Expanded(
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: textWidth,
              child: _Block(
                animation: animation,
                width: double.infinity,
                height: 9,
                radius: 5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 扫过块：底色 + 一道 220% 宽的高光渐变，1.6s 从右扫到左。
class _Block extends StatelessWidget {
  const _Block({
    required this.animation,
    required this.width,
    required this.height,
    required this.radius,
  });
  final Animation<double> animation;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.protoTokens;
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            // animation 0→1：高光从右侧（100%）扫到左侧（-100%）。
            final dx = 1.0 - animation.value * 2.0;
            return Stack(
              children: [
                Container(color: tokens.plazaSkeletonBlock),
                FractionallySizedBox(
                  widthFactor: 2.2,
                  alignment: Alignment(dx.clamp(-1.0, 1.0), 0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          tokens.plazaSkeletonBlock,
                          tokens.plazaSkeletonShine,
                          tokens.plazaSkeletonBlock,
                        ],
                        stops: const [0.25, 0.45, 0.65],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
