import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/navigation_controller.dart';
import '../../controllers/planner_controller.dart';
import '../../core/dates.dart';
import '../forms/task_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/page_header.dart';
import '../widgets/planner_calendar.dart';
import '../widgets/task_tile.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigation = ref.watch(navigationProvider);
    final data = ref.watch(plannerProvider).requireValue;
    final today = PlannerDates.day(ref.read(clockProvider)());
    final day = navigation.day;
    final tasks = data.tasksOn(day);
    final scheduled = tasks.where((t) => t.scheduled).toList();
    final unscheduled = tasks.where((t) => !t.scheduled).toList();
    final duration = scheduled.fold(0, (sum, t) => sum + t.duration);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          eyebrow:
              '${PlannerDates.weekdays[day.weekday - 1]}, ${PlannerDates.months[day.month - 1]} ${day.day}',
          title: PlannerDates.sameDay(day, today)
              ? 'Today'
              : PlannerDates.shortDate(day),
          subtitle:
              '${tasks.where((t) => t.completed).length} of ${tasks.length} completed${duration == 0 ? '' : ' · ${PlannerDates.duration(duration)} planned'}',
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous day',
                  onPressed: () => ref
                      .read(navigationProvider.notifier)
                      .selectDay(PlannerDates.addDays(day, -1)),
                  icon: const Icon(Icons.chevron_left),
                ),
                TextButton(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: day,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100, 12, 31),
                    );
                    if (selected != null) {
                      ref.read(navigationProvider.notifier).selectDay(selected);
                    }
                  },
                  child: Text('${PlannerDates.shortDate(day)} ⌄'),
                ),
                IconButton(
                  tooltip: 'Next day',
                  onPressed: () => ref
                      .read(navigationProvider.notifier)
                      .selectDay(PlannerDates.addDays(day, 1)),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('List')),
                ButtonSegment(value: true, label: Text('Calendar')),
              ],
              selected: {navigation.calendarView},
              onSelectionChanged: (values) => ref
                  .read(navigationProvider.notifier)
                  .showCalendar(values.first),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (navigation.calendarView)
          PlannerCalendar(dates: [day])
        else if (scheduled.isNotEmpty) ...[
          const SectionHeading('Your schedule'),
          for (final task in scheduled)
            TaskTile(key: ValueKey(task.id), task: task),
        ],
        if (unscheduled.isNotEmpty) ...[
          const SectionHeading('Without a time'),
          for (final task in unscheduled)
            TaskTile(key: ValueKey(task.id), task: task),
        ],
        if (tasks.isEmpty && !navigation.calendarView)
          EmptyState(
            title: 'A little room for what matters.',
            message: 'Choose a task from your week or capture something new.',
            action: 'Add a task',
            onAction: () => showTaskSheet(context, date: day),
          ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: () {
              final tomorrow = PlannerDates.addDays(today, 1);
              ref.read(navigationProvider.notifier)
                ..selectDay(tomorrow)
                ..selectWeek(tomorrow);
              context.go('/week');
            },
            icon: const Icon(Icons.north_east, size: 17),
            label: const Text('Plan tomorrow'),
          ),
        ),
      ],
    );
  }
}
