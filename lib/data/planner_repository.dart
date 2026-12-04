import '../models/month_goal.dart';
import '../models/planner_data.dart';
import '../models/planner_task.dart';
import '../models/year_goal.dart';

/// Operation-based persistence mirrors the Go API. The server owns identifiers
/// and validation; the client never replaces an entire database snapshot.
abstract interface class PlannerRepository {
  Future<PlannerData> load();
  Future<String> saveTask(PlannerTask task, {required bool create});
  Future<void> deleteTask(String id);
  Future<String> saveYearGoal(YearGoal goal, {required bool create});
  Future<String> saveMonthGoal(MonthGoal goal, {required bool create});
  Future<void> deleteGoal(String id);
}
