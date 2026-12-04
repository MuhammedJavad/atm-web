import 'package:another_task_manager/core/dates.dart';
import 'package:another_task_manager/models/month_goal.dart';
import 'package:another_task_manager/models/planner_data.dart';
import 'package:another_task_manager/models/planner_task.dart';
import 'package:another_task_manager/models/year_goal.dart';

/// Examples are relative to first launch, so the first day always feels useful.
PlannerData createSeedData(DateTime now) {
  final today = PlannerDates.day(now);
  final previousMonth = DateTime(now.year, now.month - 1);
  return PlannerData(
    years: [
      YearGoal(
        id: 'product',
        year: now.year,
        title: 'Launch my own product',
        reason: 'Build something useful enough to use every day.',
      ),
      YearGoal(
        id: 'health',
        year: now.year,
        title: 'Build a healthier routine',
        reason: 'Make movement part of an ordinary week.',
      ),
      YearGoal(
        id: 'reading',
        year: now.year,
        title: 'Read with intention',
        reason: 'Make time to learn and reflect.',
      ),
      YearGoal(
        id: 'previous',
        year: now.year - 1,
        title: 'Make space for personal projects',
        reason: 'Protect time outside of work.',
      ),
    ],
    months: [
      MonthGoal(
        id: 'workflow',
        month: PlannerDates.month(now),
        title: 'Validate the planning workflow',
        yearGoalId: 'product',
      ),
      MonthGoal(
        id: 'movement',
        month: PlannerDates.month(now),
        title: 'Move four days each week',
        yearGoalId: 'health',
      ),
      MonthGoal(
        id: 'books',
        month: PlannerDates.month(now),
        title: 'Finish two books',
        yearGoalId: 'reading',
      ),
      MonthGoal(
        id: 'explore',
        month: previousMonth,
        title: 'Explore ideas worth building',
        yearGoalId: previousMonth.year == now.year ? 'product' : null,
      ),
      MonthGoal(
        id: 'past',
        month: DateTime(now.year - 1, 12),
        title: 'Make a weekly creative routine',
        yearGoalId: 'previous',
      ),
    ],
    tasks: [
      PlannerTask(
        id: 'sketch',
        title: 'Sketch the planning experience',
        goalId: 'workflow',
        date: today,
        startMinute: 540,
        endMinute: 630,
        notes: 'Focus on the nightly planning ritual.',
      ),
      PlannerTask(
        id: 'read',
        title: 'Read one chapter',
        goalId: 'books',
        date: today,
        startMinute: 660,
        endMinute: 705,
        completed: true,
      ),
      PlannerTask(
        id: 'walk',
        title: 'Go for a long walk',
        goalId: 'movement',
        date: today,
        startMinute: 960,
        endMinute: 1005,
      ),
      PlannerTask(
        id: 'dentist',
        title: 'Book a dentist appointment',
        date: today,
      ),
      const PlannerTask(
        id: 'interview',
        title: 'Write five interview questions',
        goalId: 'workflow',
      ),
      const PlannerTask(id: 'spending', title: 'Review this month’s spending'),
      PlannerTask(
        id: 'build',
        title: 'Build the first task list',
        goalId: 'workflow',
        date: PlannerDates.addDays(today, 1),
        startMinute: 540,
        endMinute: 630,
      ),
      PlannerTask(
        id: 'research',
        title: 'Compare three planning tools',
        goalId: 'explore',
        date: DateTime(previousMonth.year, previousMonth.month, 18),
        startMinute: 600,
        endMinute: 660,
        completed: true,
      ),
    ],
  );
}
