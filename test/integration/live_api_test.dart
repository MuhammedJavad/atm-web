import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:another_task_manager/data/atm_api.dart';
import 'package:another_task_manager/data/api_planner_repository.dart';
import 'package:another_task_manager/models/year_goal.dart';
import 'package:another_task_manager/models/month_goal.dart';
import 'package:another_task_manager/models/planner_task.dart';

void main() {
  test(
    'Go + PostgreSQL goal/task flows through the Flutter repository',
    () async {
      final client = http.Client();
      final api = AtmApi(
        baseUrl: Uri.parse('http://127.0.0.1:5100/api/v1'),
        client: client,
      );
      final repo = ApiPlannerRepository(api);
      final suffix = DateTime.now().microsecondsSinceEpoch;
      final goalIds = <String>[];
      final taskIds = <String>[];
      try {
        final year = await repo.saveYearGoal(
          YearGoal(id: 'draft', year: 2091, title: 'API verification $suffix'),
          create: true,
        );
        goalIds.add(year);
        final month = await repo.saveMonthGoal(
          MonthGoal(
            id: 'draft',
            month: DateTime(2091, 11),
            title: 'Monthly verification',
            yearGoalId: year,
          ),
          create: true,
        );
        goalIds.add(month);
        var task = PlannerTask(
          id: 'draft',
          title: 'Verify full task',
          goalId: month,
          date: DateTime(2091, 11, 8),
          startMinute: 540,
          endMinute: 600,
          startSecond: 15,
          endSecond: 30,
          notes: 'Notes from the Flutter client',
        );
        final id = await repo.saveTask(task, create: true);
        taskIds.add(id);
        expect(id.length, greaterThan(15));
        task = await repo.getTask(id);
        expect(task.goalId, month);
        expect(task.notes, 'Notes from the Flutter client');
        expect(task.startTime, '09:00:15');
        await repo.saveTask(
          task.copyWith(completed: true, title: 'Verified completion'),
          create: false,
        );
        expect((await repo.getTask(id)).completed, true);
        final filtered = await api.list(
          'tasks',
          query: {'on': '2091-11-08', 'completed': 'true', 'goalId': month},
        );
        expect(filtered.any((t) => t['title'] == 'Verified completion'), true);
        expect(
          (await api.list(
            'goals',
            query: {
              'type': 'month',
              'year': '2091',
              'month': '11',
              'parentId': year,
            },
          )).any((g) => g['title'] == 'Monthly verification'),
          true,
        );
        await repo.saveTask(
          task.copyWith(
            goalId: year,
            startMinute: null,
            endMinute: null,
            notes: '',
          ),
          create: false,
        );
        expect((await repo.getTask(id)).goalId, year);
        await repo.deleteGoal(year);
        goalIds.remove(year);
        final unlinked = await repo.load();
        expect(unlinked.monthById(month)!.yearGoalId, isNull);
        expect(unlinked.tasks.firstWhere((t) => t.id == id).goalId, isNull);
        await repo.saveYearGoal(
          YearGoal(id: month, year: 2090, title: 'Converted yearly goal'),
          create: false,
        );
        expect((await repo.load()).yearById(month)!.year, 2090);
        await repo.saveMonthGoal(
          MonthGoal(
            id: month,
            month: DateTime(2090, 12),
            title: 'Converted monthly goal',
          ),
          create: false,
        );
        expect((await repo.load()).monthById(month)!.month, DateTime(2090, 12));
        final first = PlannerTask(
          id: 'draft',
          title: 'Overlap A',
          date: DateTime(2091, 11, 9),
          startMinute: 600,
          endMinute: 660,
        );
        final a = await repo.saveTask(first, create: true);
        taskIds.add(a);
        final b = await repo.saveTask(
          first.copyWith(title: 'Overlap B', startMinute: 630, endMinute: 690),
          create: true,
        );
        taskIds.add(b);
        expect(
          (await repo.load()).tasksOn(DateTime(2091, 11, 9)),
          hasLength(2),
        );
      } finally {
        for (final id in taskIds) {
          await repo.deleteTask(id);
        }
        for (final id in goalIds.reversed) {
          await repo.deleteGoal(id);
        }
        client.close();
      }
    },
    skip: !const bool.fromEnvironment('LIVE_API_TEST'),
  );
}
