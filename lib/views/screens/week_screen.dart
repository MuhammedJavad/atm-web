import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/navigation_controller.dart';
import '../../controllers/planner_controller.dart';
import '../../core/app_theme.dart';
import '../../core/dates.dart';
import '../forms/task_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/page_header.dart';
import '../widgets/planner_calendar.dart';
import '../widgets/task_tile.dart';

class WeekScreen extends ConsumerWidget {
  const WeekScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigation = ref.watch(navigationProvider);
    final data = ref.watch(plannerProvider).requireValue;
    final dates = List.generate(
      7,
      (i) => PlannerDates.addDays(navigation.week, i),
    );
    final queue = data.queueForWeek(navigation.week);
    final now = ref.read(clockProvider)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          eyebrow: 'Make time for what matters',
          title: 'This week',
          subtitle:
              '${PlannerDates.shortDate(dates.first)} – ${PlannerDates.shortDate(dates.last)}, ${dates.last.year}',
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: () => ref
                      .read(navigationProvider.notifier)
                      .selectWeek(PlannerDates.addDays(navigation.week, -7)),
                  icon: const Icon(Icons.chevron_left),
                ),
                Flexible(
                  child: TextButton(
                    onPressed: () =>
                        ref.read(navigationProvider.notifier).selectWeek(now),
                    child: const Text(
                      'Current week',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next week',
                  onPressed: () => ref
                      .read(navigationProvider.notifier)
                      .selectWeek(PlannerDates.addDays(navigation.week, 7)),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: () => showTaskSheet(
                context,
                date: dates.any((d) => PlannerDates.sameDay(d, navigation.day))
                    ? navigation.day
                    : dates.first,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Schedule task'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Tap an open hour to schedule. Scroll across to see the week.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        PlannerCalendar(dates: dates),
        SectionHeading('Ready to schedule', trailing: '${queue.length} tasks'),
        const Text(
          'Dated tasks without a time block. Tap one to schedule it.',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        if (queue.isEmpty)
          EmptyState(
            title: 'Your queue is clear.',
            message: 'Add a task with a date in this week.',
            action: 'Add a task',
            onAction: () => showTaskSheet(context),
          ),
        for (final task in queue) TaskTile(key: ValueKey(task.id), task: task),
      ],
    );
  }
}
