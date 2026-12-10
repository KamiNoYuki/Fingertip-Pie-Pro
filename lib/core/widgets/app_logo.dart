import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: AppConstants.appName,
    image: true,
    child: SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/app_logo.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    ),
  );
}
