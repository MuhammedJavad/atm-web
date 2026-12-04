import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'auth/auth_session.dart';
import 'controllers/planner_controller.dart';
import 'controllers/navigation_controller.dart';
import 'core/router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  final session = container.read(authSessionProvider);
  session.addListener(() {
    container.invalidate(plannerProvider);
    container.invalidate(navigationProvider);
  });
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: PlannerApp(router: createRouter(session: session)),
    ),
  );
}
