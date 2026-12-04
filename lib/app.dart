import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/app_theme.dart';

class PlannerApp extends StatelessWidget {
  const PlannerApp({required this.router, super.key});
  final GoRouter router;
  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'another task manager',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    routerConfig: router,
    scrollBehavior: const PlannerScrollBehavior(),
  );
}

/// Keep the weekly calendar usable with touch, trackpads and mouse dragging.
class PlannerScrollBehavior extends MaterialScrollBehavior {
  const PlannerScrollBehavior();
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };
}
