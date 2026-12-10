import 'package:flutter/material.dart';

@immutable
class NavigationTokens {
  const NavigationTokens({
    required this.label,
    required this.selectedLabel,
    required this.selectedFill,
  });

  static const light = NavigationTokens(
    label: Color(0xFF323B43),
    selectedLabel: Color(0xFFA35C00),
    selectedFill: Color(0xFFFFF2DF),
  );

  static const dark = NavigationTokens(
    label: Color(0xFFC7BEB4),
    selectedLabel: Color(0xFFFFBC5A),
    selectedFill: Color(0xFF4B3821),
  );

  final Color label;
  final Color selectedLabel;
  final Color selectedFill;

  NavigationTokens lerp(NavigationTokens other, double t) => NavigationTokens(
    label: Color.lerp(label, other.label, t)!,
    selectedLabel: Color.lerp(selectedLabel, other.selectedLabel, t)!,
    selectedFill: Color.lerp(selectedFill, other.selectedFill, t)!,
  );
}
