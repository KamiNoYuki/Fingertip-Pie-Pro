import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../shared/widgets/app_navigation.dart';
import 'route_names.dart';

/// Keeps the mobile navigation bar stationary while branch pages animate.
class AppNavigationShell extends StatelessWidget {
  const AppNavigationShell({
    super.key,
    required this.navigationShell,
    required this.location,
  });

  final StatefulNavigationShell navigationShell;
  final String location;

  @override
  Widget build(BuildContext context) {
    final isBranchRoot = switch (location) {
      RouteNames.activity || RouteNames.schedule || RouteNames.profile => true,
      _ => false,
    };
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AppNavigationScope(child: navigationShell),
      bottomNavigationBar: !AppBreakpoints.isDesktop(context) && isBranchRoot
          ? AppNavigation(selectedIndex: navigationShell.currentIndex)
          : null,
    );
  }
}
