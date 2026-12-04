import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import 'year_goal.dart';
import 'month_goal.dart';
import 'planner_task.dart';

@immutable
class PlannerData {
  PlannerData({
    Iterable<YearGoal> years = const [],
    Iterable<MonthGoal> months = const [],
    Iterable<PlannerTask> tasks = const [],
  }) : years = List.unmodifiable(years),
       months = List.unmodifiable(months),
       tasks = List.unmodifiable(tasks);
  final List<YearGoal> years;
  final List<MonthGoal> months;
  final List<PlannerTask> tasks;

  PlannerData copyWith({
    Iterable<YearGoal>? years,
    Iterable<MonthGoal>? months,
    Iterable<PlannerTask>? tasks,
  }) => PlannerData(
    years: years ?? this.years,
    months: months ?? this.months,
    tasks: tasks ?? this.tasks,
  );

  YearGoal? yearById(String? id) => years.where((g) => g.id == id).firstOrNull;
  MonthGoal? monthById(String? id) =>
      months.where((g) => g.id == id).firstOrNull;
  YearGoal? goalForTask(PlannerTask task) =>
      yearById(task.goalId) ?? yearById(monthById(task.goalId)?.yearGoalId);
  String? goalLabelForTask(PlannerTask task) =>
      yearById(task.goalId)?.title ?? monthById(task.goalId)?.title;
  bool hasGoal(String id) => yearById(id) != null || monthById(id) != null;
  List<PlannerTask> tasksOn(DateTime date) =>
      tasks
          .where((t) => t.date != null && PlannerDates.sameDay(t.date!, date))
          .toList()
        ..sort(
          (a, b) => (a.startMinute ?? 1440).compareTo(b.startMinute ?? 1440),
        );
  List<PlannerTask> queueForWeek(DateTime week) {
    final start = PlannerDates.weekStart(week);
    return tasks.where((task) {
      final date = task.date;
      return !task.scheduled &&
          !task.completed &&
          date != null &&
          PlannerDates.sameDay(PlannerDates.weekStart(date), start);
    }).toList();
  }

  List<PlannerTask> tasksForMonth(String id) =>
      tasks.where((t) => t.goalId == id).toList();
  List<MonthGoal> monthsForYear(String id) =>
      months.where((m) => m.yearGoalId == id).toList()
        ..sort((a, b) => b.month.compareTo(a.month));
  List<PlannerTask> tasksForYear(String id) {
    final monthIds = monthsForYear(id).map((m) => m.id).toSet();
    return tasks
        .where((t) => t.goalId == id || monthIds.contains(t.goalId))
        .toList();
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'years': years.map((g) => g.toJson()).toList(),
    'months': months.map((g) => g.toJson()).toList(),
    'tasks': tasks.map((t) => t.toJson()).toList(),
  };
  factory PlannerData.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Unsupported planner data version.');
    }
    return PlannerData(
      years: (json['years'] as List).map(
        (g) => YearGoal.fromJson(Map<String, dynamic>.from(g as Map)),
      ),
      months: (json['months'] as List).map(
        (g) => MonthGoal.fromJson(Map<String, dynamic>.from(g as Map)),
      ),
      tasks: (json['tasks'] as List).map(
        (t) => PlannerTask.fromJson(Map<String, dynamic>.from(t as Map)),
      ),
    );
  }
}
