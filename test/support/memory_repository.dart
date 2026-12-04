import 'package:another_task_manager/data/planner_repository.dart';
import 'package:another_task_manager/data/atm_api.dart';
import 'package:another_task_manager/models/planner_data.dart';
import 'package:another_task_manager/models/planner_task.dart';
import 'package:another_task_manager/models/year_goal.dart';
import 'package:another_task_manager/models/month_goal.dart';

class MemoryRepository implements PlannerRepository {
  MemoryRepository([PlannerData? value]) : value = value ?? PlannerData();
  PlannerData value;
  bool failWrites = false;
  bool failReads = false;
  bool failReadAfterWrite = false;
  int writeCount = 0;
  int _id = 0;
  @override
  Future<PlannerData> load() async {
    if (failReads) throw const ApiException('Read failed');
    return value;
  }

  Future<void> _write() async {
    await Future<void>.delayed(Duration.zero);
    if (failWrites) throw StateError('Write failed');
    writeCount++;
    if (failReadAfterWrite) failReads = true;
  }

  String _nextId() => 'server-${++_id}';
  @override
  Future<String> saveTask(PlannerTask task, {required bool create}) async {
    await _write();
    final id = create ? _nextId() : task.id;
    final saved = PlannerTask.fromJson({...task.toJson(), 'id': id});
    value = value.copyWith(
      tasks: [...value.tasks.where((t) => t.id != id), saved],
    );
    return id;
  }

  @override
  Future<void> deleteTask(String id) async {
    await _write();
    value = value.copyWith(tasks: value.tasks.where((t) => t.id != id));
  }

  @override
  Future<String> saveYearGoal(YearGoal goal, {required bool create}) async {
    if (value.monthsForYear(goal.id).any((g) => g.month.year != goal.year)) {
      throw const ApiException('Unlink child goals first.', statusCode: 422);
    }
    await _write();
    final id = create ? _nextId() : goal.id;
    final saved = YearGoal.fromJson({...goal.toJson(), 'id': id});
    value = value.copyWith(
      years: [...value.years.where((g) => g.id != id), saved],
      months: value.months.where((g) => g.id != id),
    );
    return id;
  }

  @override
  Future<String> saveMonthGoal(MonthGoal goal, {required bool create}) async {
    if (value.monthsForYear(goal.id).isNotEmpty) {
      throw const ApiException('Unlink child goals first.', statusCode: 422);
    }
    await _write();
    final id = create ? _nextId() : goal.id;
    final saved = MonthGoal.fromJson({...goal.toJson(), 'id': id});
    value = value.copyWith(
      months: [...value.months.where((g) => g.id != id), saved],
      years: value.years.where((g) => g.id != id),
    );
    return id;
  }

  @override
  Future<void> deleteGoal(String id) async {
    await _write();
    value = value.copyWith(
      years: value.years.where((g) => g.id != id),
      months: value.months
          .where((g) => g.id != id)
          .map((g) => g.yearGoalId == id ? g.copyWith(yearGoalId: null) : g),
      tasks: value.tasks.map(
        (t) => t.goalId == id ? t.copyWith(goalId: null) : t,
      ),
    );
  }
}
