import '../core/dates.dart';
import '../models/month_goal.dart';
import '../models/planner_data.dart';
import '../models/planner_task.dart';
import '../models/planner_time.dart';
import '../models/year_goal.dart';
import 'api_json.dart';
import 'atm_api.dart';
import 'planner_repository.dart';

class ApiPlannerRepository implements PlannerRepository {
  ApiPlannerRepository(this.api);
  final AtmApi api;

  @override
  Future<PlannerData> load() async {
    final results = await Future.wait([api.list('goals'), api.list('tasks')]);
    final goals = results[0];
    return PlannerData(
      years: goals.where((g) => g['type'] == 'year').map(yearFromApi),
      months: goals.where((g) => g['type'] == 'month').map(monthFromApi),
      tasks: results[1].map(taskFromApi),
    );
  }

  Future<Map<String, dynamic>> getGoal(String id) =>
      api.object('GET', 'goals/${ApiId(id).value}');
  Future<PlannerTask> getTask(String id) async =>
      taskFromApi(await api.object('GET', 'tasks/${ApiId(id).value}'));

  @override
  Future<String> saveTask(PlannerTask task, {required bool create}) async {
    if (task.date == null) {
      throw const ApiException('Choose a date for this task.');
    }
    final result = await api.object(
      create ? 'POST' : 'PUT',
      create ? 'tasks' : 'tasks/${ApiId(task.id).value}',
      body: {
        'title': task.title.trim(),
        'description': task.description,
        'goalId': task.goalId == null ? null : ApiId(task.goalId!),
        'on': PlannerDates.dateKey(task.date!),
        'weekStart': PlannerDates.dateKey(PlannerDates.weekStart(task.date!)),
        'start': task.startTime,
        'end': task.endTime,
        if (!create) 'completed': task.completed,
      },
    );
    return ApiJson.id(result['entityId']);
  }

  @override
  Future<void> deleteTask(String id) async {
    await api.request('DELETE', 'tasks/${ApiId(id).value}');
  }

  @override
  Future<String> saveYearGoal(YearGoal goal, {required bool create}) =>
      _saveGoal(goal.id, create, {
        'title': goal.title.trim(),
        'description': goal.description,
        'type': 'year',
        'in': '${goal.year.toString().padLeft(4, '0')}-01-01',
        'parentId': null,
      });
  @override
  Future<String> saveMonthGoal(MonthGoal goal, {required bool create}) =>
      _saveGoal(goal.id, create, {
        'title': goal.title.trim(),
        'description': goal.description,
        'type': 'month',
        'in': PlannerDates.dateKey(goal.month),
        'parentId': goal.yearGoalId == null ? null : ApiId(goal.yearGoalId!),
      });
  Future<String> _saveGoal(
    String id,
    bool create,
    Map<String, Object?> body,
  ) async {
    final result = await api.object(
      create ? 'POST' : 'PUT',
      create ? 'goals' : 'goals/${ApiId(id).value}',
      body: body,
    );
    return ApiJson.id(result['entityId']);
  }

  @override
  Future<void> deleteGoal(String id) async {
    await api.request('DELETE', 'goals/${ApiId(id).value}');
  }

  static YearGoal yearFromApi(Map<String, dynamic> value) => YearGoal(
    id: ApiJson.id(value['id']),
    title: value['title'] as String,
    description: value['description'] as String?,
    year: _date(value['in']).year,
  );
  static MonthGoal monthFromApi(Map<String, dynamic> value) => MonthGoal(
    id: ApiJson.id(value['id']),
    title: value['title'] as String,
    description: value['description'] as String?,
    month: _date(value['in']),
    yearGoalId: value['parentId'] == null
        ? null
        : ApiJson.id(value['parentId']),
  );
  static PlannerTask taskFromApi(Map<String, dynamic> value) {
    final start = _time(value['start']);
    final end = _time(value['end']);
    return PlannerTask(
      id: ApiJson.id(value['id']),
      title: value['title'] as String,
      description: value['description'] as String?,
      goalId: value['goalId'] == null ? null : ApiJson.id(value['goalId']),
      date: _date(value['on']),
      startMinute: start?.minute,
      endMinute: end?.minute,
      startSecond: start?.second ?? 0,
      endSecond: end?.second ?? 0,
      completed: value['completed'] as bool,
    );
  }

  static DateTime _date(Object? value) =>
      DateTime.parse((value as String).substring(0, 10));
  static PlannerTime? _time(Object? value) => value == null
      ? null
      : PlannerTime.parse((value as String).split('.').first);
}
