import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/navigation_controller.dart';
import '../../controllers/planner_controller.dart';
import '../../core/dates.dart';
import '../forms/goal_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/goal_card.dart';
import '../widgets/page_header.dart';
import '../widgets/period_picker.dart' as periods;

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({required this.monthly, super.key});
  final bool monthly;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(plannerProvider).requireValue;
    final navigation = ref.watch(navigationProvider);
    final now = ref.read(clockProvider)();
    final yearGoals = data.years
        .where((g) => g.year == navigation.year)
        .toList();
    final monthGoals = data.months
        .where((g) => PlannerDates.sameMonth(g.month, navigation.month))
        .toList();
    final cards = monthly
        ? monthGoals.map((g) {
            final tasks = data.tasksForMonth(g.id);
            return GoalCard(
              key: ValueKey(g.id),
              title: g.title,
              label: 'Monthly outcome',
              caption: 'View tasks',
              description: data.yearById(g.yearGoalId)?.title,
              taskCount: tasks.length,
              completedCount: tasks.where((t) => t.completed).length,
              onTap: () => context.go('/month/${g.id}'),
            );
          }).toList()
        : yearGoals.map((g) {
            final tasks = data.tasksForYear(g.id);
            return GoalCard(
              key: ValueKey(g.id),
              title: g.title,
              label: 'Yearly goal',
              description: g.reason,
              caption: '${data.monthsForYear(g.id).length} monthly outcomes',
              taskCount: tasks.length,
              completedCount: tasks.where((t) => t.completed).length,
              onTap: () => context.go('/year/${g.id}'),
            );
          }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          eyebrow: monthly ? 'Small steps forward' : 'Your bigger picture',
          title: monthly
              ? (PlannerDates.sameMonth(navigation.month, now)
                    ? 'This month’s goals'
                    : PlannerDates.monthLabel(navigation.month))
              : navigation.year == now.year
              ? 'This year’s goals'
              : '${navigation.year} goals',
          subtitle: monthly
              ? 'Decide what meaningful progress looks like.'
              : 'Keep a little direction in your everyday.',
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: TextButton.icon(
                key: const Key('period-picker'),
                onPressed: () async {
                  if (monthly) {
                    final month = await periods.pickMonth(
                      context,
                      selected: navigation.month,
                      current: now,
                      existing: data.months.map((g) => g.month),
                    );
                    if (month != null) {
                      ref.read(navigationProvider.notifier).selectMonth(month);
                    }
                  } else {
                    final year = await periods.pickYear(
                      context,
                      selected: navigation.year,
                      current: now.year,
                      existing: data.years.map((g) => g.year),
                    );
                    if (year != null) {
                      ref.read(navigationProvider.notifier).selectYear(year);
                    }
                  }
                },
                label: Text(
                  monthly
                      ? PlannerDates.monthLabel(navigation.month)
                      : '${navigation.year}',
                  overflow: TextOverflow.ellipsis,
                ),
                icon: const Icon(Icons.expand_more, size: 19),
              ),
            ),
            TextButton.icon(
              onPressed: () => monthly
                  ? showMonthGoalSheet(context, month: navigation.month)
                  : showYearGoalSheet(context, year: navigation.year),
              icon: const Icon(Icons.add, size: 19),
              label: const Text('Add goal'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (cards.isNotEmpty)
          GoalGrid(children: cards)
        else
          EmptyState(
            title: monthly
                ? 'Give this month a direction.'
                : 'What would you like to move toward?',
            message: monthly
                ? 'Choose a small outcome that moves a yearly goal forward.'
                : 'Start with one goal that matters to you.',
            action: 'Add a goal',
            onAction: () => monthly
                ? showMonthGoalSheet(context, month: navigation.month)
                : showYearGoalSheet(context, year: navigation.year),
          ),
      ],
    );
  }
}
