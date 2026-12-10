import 'package:flutter/material.dart';

import 'app_motion.dart';

/// Slides pushed pages in from the right and the previous page to the left.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.pageTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curve = route.popGestureInProgress
        ? Curves.linear
        : AppMotion.enterCurve;
    final incoming = animation.drive(
      Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).chain(CurveTween(curve: curve)),
    );
    final outgoing = secondaryAnimation.drive(
      Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-1, 0),
      ).chain(CurveTween(curve: curve)),
    );
    return ClipRect(
      child: SlideTransition(
        position: outgoing,
        child: SlideTransition(position: incoming, child: child),
      ),
    );
  }
}
