import 'package:flutter/animation.dart';

abstract final class AppMotion {
  static const pageTransition = Duration(milliseconds: 220);
  static const pressFeedback = Duration(milliseconds: 120);
  static const stateChange = Duration(milliseconds: 180);
  static const snackBarEnter = Duration(milliseconds: 200);
  static const snackBarExit = Duration(milliseconds: 150);
  static const loadingPulse = Duration(milliseconds: 1200);

  static const enterCurve = Curves.easeOutCubic;
  static const exitCurve = Curves.easeInCubic;
}
