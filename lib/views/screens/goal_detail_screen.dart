import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/navigation_controller.dart';
import '../../controllers/planner_controller.dart';
import '../../core/app_theme.dart';
import '../../core/dates.dart';
import '../forms/goal_sheet.dart';
import '../forms/task_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/goal_card.dart';
import '../widgets/page_header.dart';
import '../widgets/task_tile.dart';
import '../widgets/description/description_panel.dart';

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({required this.id, required this.monthly, super.key});
  final String id;
  final bool monthly;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(plannerProvider).requireValue;
    final yearGoal = monthly ? null : data.yearById(id);
    final monthGoal = monthly ? data.monthById(id) : null;
    if (yearGoal == null && monthGoal == null) {
      return EmptyState(
        title: 'This goal is no longer here.',
        message: 'Your linked work is still in your planner.',
        action: 'Back to goals',
        onAction: () => context.go(monthly ? '/month' : '/year'),
      );
    }
    final title = yearGoal?.title ?? monthGoal!.title;
    final tasks = monthly ? data.tasksForMonth(id) : data.tasksForYear(id);
    final months = monthly ? null : data.monthsForYear(id);
    final parent = monthGoal == null
        ? null
        : data.yearById(monthGoal.yearGoalId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go(monthly ? '/month' : '/year'),
            icon: const Icon(Icons.chevron_left),
            label: Text(monthly ? 'Monthly goals' : 'Yearly goals'),
          ),
        ),
        PageHeader(
          eyebrow: monthly
              ? '${PlannerDates.monthLabel(monthGoal!.month)} · Monthly outcome'
              : '${yearGoal!.year} · Yearly goal',
          title: title,
          subtitle: monthly
              ? (parent == null
                    ? 'A personal monthly outcome.'
                    : '◎ ${parent.title}')
              : yearGoal!.reason,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton.icon(
              onPressed: () => monthly
                  ? showMonthGoalSheet(
                      context,
                      goal: monthGoal,
                      month: monthGoal!.month,
                    )
                  : showYearGoalSheet(
                      context,
                      goal: yearGoal,
                      year: yearGoal!.year,
                    ),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit goal'),
            ),
            if (monthly)
              FilledButton.icon(
                onPressed: () => showTaskSheet(context, goalId: id),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add linked task'),
              )
            else
              FilledButton.icon(
                onPressed: () {
                  final selected = ref.read(navigationProvider).month;
                  unawaited(
                    showMonthGoalSheet(
                      context,
                      month: DateTime(yearGoal!.year, selected.month),
                      yearGoalId: id,
                    ),
                  );
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Monthly outcome'),
              ),
          ],
        ),
        if (!monthly)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => showTaskSheet(context, goalId: id),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add linked task'),
            ),
          ),
        DescriptionPanel(
          key: ValueKey('goal-description-$id'),
          value: monthly ? monthGoal!.description : yearGoal!.description,
          onSave: (description) async {
            final controller = ref.read(plannerProvider.notifier);
            // Read the latest snapshot so a description PUT preserves other edits.
            final latest = ref.read(plannerProvider).requireValue;
            if (monthly) {
              final goal = latest.monthById(id);
              if (goal == null) {
                throw const PlanningException('This goal no longer exists.');
              }
              await controller.saveMonthGoal(
                goal.copyWith(description: description),
              );
            } else {
              final goal = latest.yearById(id);
              if (goal == null) {
                throw const PlanningException('This goal no longer exists.');
              }
              await controller.saveYearGoal(
                goal.copyWith(description: description),
              );
            }
          },
        ),
        if (months != null) ...[
          const SectionHeading('Monthly outcomes'),
          if (months.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Choose a small outcome for this month to get started.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          GoalGrid(
            children: months.map((goal) {
              final linked = data.tasksForMonth(goal.id);
              return GoalCard(
                key: ValueKey(goal.id),
                title: goal.title,
                label: PlannerDates.monthLabel(goal.month),
                caption: 'View tasks',
                taskCount: linked.length,
                completedCount: linked.where((t) => t.completed).length,
                onTap: () => context.go('/month/${goal.id}'),
              );
            }).toList(),
          ),
        ],
        SectionHeading(
          monthly ? 'Tasks' : 'All linked tasks',
          trailing: '${tasks.length}',
        ),
        for (final task in tasks)
          TaskTile(key: ValueKey(task.id), task: task, showDate: true),
        if (monthly && tasks.isEmpty)
          EmptyState(
            title: 'One small step to begin.',
            message: 'Add a task that helps move this outcome forward.',
            action: 'Add linked task',
            onAction: () => showTaskSheet(context, goalId: id),
          ),
      ],
    );
  }
}
