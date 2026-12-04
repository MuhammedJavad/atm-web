import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/planner_controller.dart';
import '../../core/app_theme.dart';
import '../../core/dates.dart';
import '../../models/planner_task.dart';
import '../forms/task_sheet.dart';
import 'feedback.dart';

class TaskTile extends ConsumerWidget {
  const TaskTile({required this.task, this.showDate = false, super.key});
  final PlannerTask task;
  final bool showDate;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(
      plannerProvider.select(
        (value) => value.asData?.value.goalLabelForTask(task),
      ),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                tooltip: task.completed ? 'Mark incomplete' : 'Complete task',
                onPressed: () async {
                  try {
                    await ref
                        .read(plannerProvider.notifier)
                        .toggleTask(task.id);
                  } catch (_) {
                    if (context.mounted) {
                      showMessage(context, 'Could not save. Please try again.');
                    }
                  }
                },
                icon: Icon(
                  task.completed
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: task.completed ? AppColors.accent : AppColors.muted,
                  size: 23,
                ),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => context.go('/task/${task.id}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                            decoration: task.completed
                                ? TextDecoration.lineThrough
                                : null,
                            color: task.completed
                                ? AppColors.muted
                                : AppColors.ink,
                          ),
                        ),
                        if (task.scheduled ||
                            (showDate && task.date != null)) ...[
                          const SizedBox(height: 4),
                          Text(
                            [
                              if (showDate && task.date != null)
                                PlannerDates.shortDate(task.date!),
                              if (task.scheduled)
                                '${PlannerDates.time(task.startMinute!)}–${PlannerDates.time(task.endMinute!)}',
                            ].join(' · '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        if (goal != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            '◎ $goal',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit task',
                onPressed: () => showTaskSheet(context, task: task),
                icon: const Icon(
                  Icons.north_east,
                  size: 17,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }
}
