import 'package:flutter/material.dart';

/// Route contents scroll inside the bounded shell Navigator, not around it.
class PlannerPage extends StatelessWidget {
  const PlannerPage({required this.name, required this.child, super.key});
  final String name;
  final Widget child;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: PageStorageKey(name),
    padding: const EdgeInsets.fromLTRB(24, 4, 24, 110),
    child: child,
  );
}
