import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/navigation_controller.dart';
import '../../controllers/planner_controller.dart';
import '../../core/app_theme.dart';
import '../../core/dates.dart';
import '../../core/calendar_layout.dart';
import '../../models/planner_task.dart';
import '../forms/task_sheet.dart';

class PlannerCalendar extends ConsumerWidget {
  const PlannerCalendar({required this.dates, super.key});
  final List<DateTime> dates;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(plannerProvider).requireValue;
    final today = ref.read(clockProvider)();
    final events = dates
        .expand(data.tasksOn)
        .where((t) => t.scheduled)
        .toList();
    final startHour = events.fold(
      8,
      (value, t) => math.min(value, t.startMinute! ~/ 60),
    );
    final endHour = events.fold(
      20,
      (value, t) => math.max(value, (t.endMinute! / 60).ceil()),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(
          constraints.maxWidth,
          dates.length == 1 ? 0.0 : 820.0,
        );
        final dayWidth = (width - 48) / dates.length;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                child: Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 48),
                        for (final date in dates)
                          SizedBox(
                            width: dayWidth,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor:
                                    PlannerDates.sameDay(date, today)
                                    ? AppColors.soft
                                    : null,
                                shape: const RoundedRectangleBorder(),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () {
                                ref
                                    .read(navigationProvider.notifier)
                                    .selectDay(date);
                                context.go('/today');
                              },
                              child: Column(
                                children: [
                                  Text(
                                    PlannerDates.weekdays[date.weekday - 1],
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  Text(
                                    '${date.day}',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Divider(),
                    SizedBox(
                      height: 480,
                      child: SingleChildScrollView(
                        child: SizedBox(
                          height: (endHour - startHour) * 64.0,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 48,
                                child: Stack(
                                  children: [
                                    for (
                                      var hour = startHour;
                                      hour < endHour;
                                      hour++
                                    )
                                      Positioned(
                                        top: (hour - startHour) * 64.0 + 5,
                                        left: 7,
                                        child: Text(
                                          '${hour.toString().padLeft(2, '0')}:00',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              for (final date in dates)
                                CalendarDayColumn(
                                  key: ValueKey(PlannerDates.dateKey(date)),
                                  date: date,
                                  width: dayWidth,
                                  startHour: startHour,
                                  endHour: endHour,
                                  tasks: data
                                      .tasksOn(date)
                                      .where((t) => t.scheduled)
                                      .toList(),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class CalendarDayColumn extends StatelessWidget {
  const CalendarDayColumn({
    required this.date,
    required this.width,
    required this.startHour,
    required this.endHour,
    required this.tasks,
    super.key,
  });
  final DateTime date;
  final double width;
  final int startHour;
  final int endHour;
  final List<PlannerTask> tasks;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.line)),
      ),
      child: Stack(
        children: [
          for (var hour = startHour; hour < endHour; hour++)
            Positioned(
              top: (hour - startHour) * 64.0,
              left: 0,
              right: 0,
              height: 64,
              child: Semantics(
                label:
                    'Add task ${PlannerDates.shortDate(date)} at ${PlannerDates.time(hour * 60)}',
                button: true,
                child: InkWell(
                  onTap: () => showTaskSheet(
                    context,
                    date: date,
                    startMinute: hour * 60,
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.line)),
                    ),
                  ),
                ),
              ),
            ),
          for (final placement in placeCalendarTasks(tasks))
            Positioned(
              top:
                  ((placement.task.startMinute! - startHour * 60) * 60 +
                          placement.task.startSecond) /
                      3600 *
                      64 +
                  2,
              left: placement.lane * width / placement.lanes + 4,
              width: width / placement.lanes - 8,
              height: math.max(
                26,
                (placement.task.duration * 60 +
                            placement.task.endSecond -
                            placement.task.startSecond) /
                        3600 *
                        64 -
                    4,
              ),
              child: CalendarEvent(
                key: ValueKey(placement.task.id),
                task: placement.task,
              ),
            ),
        ],
      ),
    ),
  );
}

class CalendarEvent extends StatelessWidget {
  const CalendarEvent({required this.task, super.key});
  final PlannerTask task;
  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${task.title}, ${PlannerDates.time(task.startMinute!)} to ${PlannerDates.time(task.endMinute!)}',
    child: Material(
      color: task.completed ? const Color(0xFFF1F2EE) : AppColors.soft,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showTaskSheet(context, task: task),
        child: Container(
          padding: const EdgeInsets.fromLTRB(7, 4, 5, 3),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: AppColors.accent, width: 3)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${task.completed ? '✓ ' : ''}${task.title}',
                    maxLines: math.max(
                      1,
                      ((constraints.maxHeight - 18) / 16).floor(),
                    ),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                ),
                if (constraints.maxHeight >= 40)
                  Text(
                    '${PlannerDates.time(task.startMinute!)}–${PlannerDates.time(task.endMinute!)}',
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
