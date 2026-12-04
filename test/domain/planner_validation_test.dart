import 'package:another_task_manager/domain/planner_validation.dart';
import 'package:another_task_manager/domain/planning_exception.dart';
import 'package:another_task_manager/models/month_goal.dart';
import 'package:another_task_manager/models/planner_data.dart';
import 'package:another_task_manager/models/planner_task.dart';
import 'package:another_task_manager/models/year_goal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final date = DateTime(2026, 11);
  final data = PlannerData(
    years: const [YearGoal(id: 'year', title: 'Goal', year: 2026)],
  );

  test('title and notes limits count Unicode code points', () {
    final task = PlannerTask(
      id: 'draft',
      title: '😀' * 300,
      notes: '😀' * 1000,
      date: date,
    );
    expect(() => PlannerValidation.task(task, data), returnsNormally);
    expect(() => PlannerValidation.goalTitle(task.title), returnsNormally);
    expect(
      () =>
          PlannerValidation.task(task.copyWith(title: '${task.title}x'), data),
      throwsA(isA<PlanningException>()),
    );
    expect(
      () =>
          PlannerValidation.task(task.copyWith(notes: '${task.notes}x'), data),
      throwsA(isA<PlanningException>()),
    );
  });

  test('time ordering preserves seconds within the same minute', () {
    final task = PlannerTask(
      id: 'draft',
      title: 'Task',
      date: date,
      startMinute: 600,
      endMinute: 600,
      startSecond: 1,
      endSecond: 2,
    );
    expect(() => PlannerValidation.task(task, data), returnsNormally);
    expect(
      () => PlannerValidation.task(task.copyWith(endSecond: 1), data),
      throwsA(isA<PlanningException>()),
    );
  });

  test('monthly parent must exist and belong to the same year', () {
    final goal = MonthGoal(id: 'draft', title: 'Month', month: date);
    expect(() => PlannerValidation.monthGoal(goal, data), returnsNormally);
    expect(
      () =>
          PlannerValidation.monthGoal(goal.copyWith(yearGoalId: 'year'), data),
      returnsNormally,
    );
    for (final invalid in [
      goal.copyWith(yearGoalId: 'missing'),
      goal.copyWith(yearGoalId: 'year', month: DateTime(2025, 11)),
    ]) {
      expect(
        () => PlannerValidation.monthGoal(invalid, data),
        throwsA(isA<PlanningException>()),
      );
    }
  });
}
