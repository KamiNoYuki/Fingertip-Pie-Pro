import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// Slides between mounted branch navigators without discarding their state.
class AnimatedBranchContainer extends StatefulWidget {
  const AnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<AnimatedBranchContainer> createState() =>
      _AnimatedBranchContainerState();
}

class _AnimatedBranchContainerState extends State<AnimatedBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.pageTransition,
    value: 1,
  );
  late List<double> _starts = _settledPositions(widget.currentIndex);
  late List<double> _ends = _settledPositions(widget.currentIndex);

  List<double> _settledPositions(int selected) => List.generate(
    widget.children.length,
    (index) => index == selected ? 0 : (index < selected ? -1 : 1),
  );

  List<double> _currentPositions() {
    final progress = AppMotion.enterCurve.transform(_controller.value);
    return List.generate(
      _starts.length,
      (index) => lerpDouble(_starts[index], _ends[index], progress)!,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant AnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.children.length != widget.children.length) {
      _starts = _settledPositions(widget.currentIndex);
      _ends = _starts;
      _controller.value = 1;
      return;
    }
    if (oldWidget.currentIndex == widget.currentIndex) return;

    if (MediaQuery.disableAnimationsOf(context)) {
      _starts = _settledPositions(widget.currentIndex);
      _ends = _starts;
      _controller.value = 1;
      return;
    }

    final current = _currentPositions();
    final direction = widget.currentIndex > oldWidget.currentIndex ? 1.0 : -1.0;
    _starts = List.generate(widget.children.length, (index) {
      final position = current[index];
      if (index == widget.currentIndex && position.abs() >= 1) {
        return direction;
      }
      return position;
    });
    _ends = List.generate(widget.children.length, (index) {
      if (index == widget.currentIndex) return 0;
      if (current[index].abs() < 1 || index == oldWidget.currentIndex) {
        return -direction;
      }
      // Offscreen branches stay offscreen when switching across several tabs.
      _starts[index] = index < widget.currentIndex ? -1 : 1;
      return _starts[index];
    });
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final positions = _currentPositions();
        return Stack(
          fit: StackFit.expand,
          children: [
            for (var index = 0; index < widget.children.length; index++)
              Offstage(
                offstage:
                    index != widget.currentIndex && positions[index].abs() >= 1,
                child: TickerMode(
                  enabled: index == widget.currentIndex,
                  child: ExcludeSemantics(
                    excluding: index != widget.currentIndex,
                    child: ExcludeFocus(
                      excluding: index != widget.currentIndex,
                      child: IgnorePointer(
                        ignoring: index != widget.currentIndex,
                        child: FractionalTranslation(
                          translation: Offset(positions[index], 0),
                          child: widget.children[index],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
