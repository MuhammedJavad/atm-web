import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/planner_controller.dart';
import '../../core/dates.dart';
import '../forms/task_sheet.dart';
import '../widgets/description/description_panel.dart';
import '../widgets/empty_state.dart';
import '../widgets/page_header.dart';

class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({required this.id, super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(plannerProvider).requireValue;
    final task = data.tasks.where((task) => task.id == id).firstOrNull;
    if (task == null) {
      return EmptyState(
        title: 'This task is no longer here.',
        message: 'Return to your planner to choose another task.',
        action: 'Back to today',
        onAction: () => context.go('/today'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => context.go('/today'),
            icon: const Icon(Icons.chevron_left),
            label: const Text('Back to today'),
          ),
        ),
        PageHeader(
          eyebrow: task.completed ? 'Completed task' : 'Task',
          title: task.title,
          subtitle: [
            if (task.date != null)
              '${PlannerDates.shortDate(task.date!)} ${task.date!.year}',
            if (task.scheduled) '${task.startTime}–${task.endTime}',
            if (data.goalLabelForTask(task) case final String label) '◎ $label',
          ].join(' · '),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => showTaskSheet(context, task: task),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit task'),
          ),
        ),
        DescriptionPanel(
          key: ValueKey('task-description-$id'),
          value: task.description,
          onSave: (description) async {
            final latest = ref
                .read(plannerProvider)
                .requireValue
                .tasks
                .where((task) => task.id == id)
                .firstOrNull;
            if (latest == null) {
              throw const PlanningException('This task no longer exists.');
            }
            await ref
                .read(plannerProvider.notifier)
                .saveTask(latest.copyWith(description: description));
          },
        ),
      ],
    );
  }
}
