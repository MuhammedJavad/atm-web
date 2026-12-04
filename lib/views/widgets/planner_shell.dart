import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_session.dart';
import '../../controllers/navigation_controller.dart';
import '../../controllers/planner_controller.dart';
import '../../core/app_theme.dart';
import '../forms/task_sheet.dart';
import 'api_feedback.dart';

class PlannerShell extends ConsumerWidget {
  const PlannerShell({required this.child, required this.location, super.key});
  final Widget child;
  final String location;
  static const paths = ['/today', '/week', '/month', '/year'];
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planner = ref.watch(plannerProvider);
    final index = paths.indexWhere(location.startsWith);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              children: [
                const BrandHeader(),
                Expanded(
                  child: planner.when(
                    data: (_) => child,
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Your plan could not be loaded.',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              planningError(error),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: () => ref.invalidate(plannerProvider),
                              child: const Text('Try again'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: planner.hasValue
          ? FloatingActionButton.extended(
              elevation: 0,
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              onPressed: () {
                final monthId =
                    location.startsWith('/month/') ||
                        location.startsWith('/year/')
                    ? location.split('/').last
                    : null;
                unawaited(
                  showTaskSheet(
                    context,
                    date: index == 1
                        ? ref.read(navigationProvider).week
                        : ref.read(navigationProvider).day,
                    goalId: monthId,
                  ),
                );
              },
              label: const Text('Add task'),
              icon: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: NavigationBar(
                height: 76,
                selectedIndex: index < 0 ? 0 : index,
                onDestinationSelected: (value) => context.go(paths[value]),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.check_circle_outline),
                    label: 'Today',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.calendar_view_week_outlined),
                    label: 'This week',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    label: 'This month',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.track_changes_outlined),
                    label: 'This year',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrandHeader extends ConsumerWidget {
  const BrandHeader({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 21),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      children: [
        SvgPicture.asset(
          'assets/branding/ascent.svg',
          width: 28,
          height: 28,
          semanticsLabel: 'ATM Ascent logo',
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'another task manager.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -.4,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Refresh from server',
          onPressed: () => ref.invalidate(plannerProvider),
          icon: const Icon(Icons.sync, size: 20),
        ),
        IconButton(
          tooltip: 'Sign out',
          onPressed: () => ref.read(authSessionProvider).signOut(),
          icon: const Icon(Icons.logout, size: 20),
        ),
        if (MediaQuery.sizeOf(context).width >= 480)
          const Text(
            'Personal planner',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
      ],
    ),
  );
}
