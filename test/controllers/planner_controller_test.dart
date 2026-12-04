import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:another_task_manager/controllers/planner_controller.dart';
import 'package:another_task_manager/data/atm_api.dart';
import 'package:another_task_manager/models/month_goal.dart';
import 'package:another_task_manager/models/planner_data.dart';
import 'package:another_task_manager/models/planner_task.dart';
import 'package:another_task_manager/models/year_goal.dart';

import '../support/memory_repository.dart';

void main() {
  late MemoryRepository repository;
  late ProviderContainer container;
  late PlannerController controller;
  final date = DateTime(2026, 11, 8);
  setUp(() async {
    repository = MemoryRepository(
      PlannerData(
        years: const [
          YearGoal(id: 'year', year: 2026, title: 'Build a product'),
        ],
        months: [
          MonthGoal(
            id: 'month',
            month: DateTime(2026, 11),
            title: 'Validate it',
            yearGoalId: 'year',
          ),
        ],
        tasks: [
          PlannerTask(
            id: 'existing',
            title: 'Research',
            goalId: 'month',
            date: date,
            startMinute: 540,
            endMinute: 600,
          ),
        ],
      ),
    );
    container = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => date),
      ],
    );
    await container.read(plannerProvider.future);
    controller = container.read(plannerProvider.notifier);
  });
  tearDown(() => container.dispose());

  test('permits overlapping blocks like Go and adopts server IDs', () async {
    final id = await controller.saveTask(
      PlannerTask(
        id: 'draft',
        title: 'New',
        date: date,
        startMinute: 570,
        endMinute: 630,
      ),
    );
    expect(id, 'server-1');
    expect(
      container
          .read(plannerProvider)
          .requireValue
          .tasks
          .any((t) => t.id == 'draft'),
      false,
    );
    expect(repository.value.tasks, hasLength(2));
  });
  test('completion sends full task and preserves seconds/goal links', () async {
    await controller.saveTask(
      repository.value.tasks.first.copyWith(startSecond: 15),
    );
    await controller.toggleTask('existing');
    final task = repository.value.tasks.single;
    expect(task.completed, true);
    expect(task.startSecond, 15);
    expect(task.goalId, 'month');
    expect(task.endMinute, 600);
  });
  test(
    'requires a date, valid title, notes and both time boundaries',
    () async {
      for (final task in [
        const PlannerTask(id: 'a', title: 'No date'),
        PlannerTask(
          id: 'b',
          title: 'Missing end',
          date: date,
          startMinute: 540,
        ),
        PlannerTask(
          id: 'c',
          title: 'Reversed',
          date: date,
          startMinute: 600,
          endMinute: 540,
        ),
        PlannerTask(id: 'd', title: '   ', date: date),
        PlannerTask(
          id: 'e',
          title: 'Long notes',
          date: date,
          notes: 'a' * 1001,
        ),
      ]) {
        await expectLater(
          controller.saveTask(task),
          throwsA(isA<PlanningException>()),
        );
      }
    },
  );
  test('supports links directly to yearly or monthly goals', () async {
    final id = await controller.saveTask(
      PlannerTask(id: 'draft', title: 'Year task', goalId: 'year', date: date),
    );
    expect(repository.value.tasks.firstWhere((t) => t.id == id).goalId, 'year');
    expect(repository.value.tasksForYear('year'), hasLength(2));
  });
  test('serializes concurrent operations without losing tasks', () async {
    await Future.wait([
      controller.saveTask(PlannerTask(id: 'a', title: 'A', date: date)),
      controller.saveTask(PlannerTask(id: 'b', title: 'B', date: date)),
    ]);
    expect(repository.value.tasks, hasLength(3));
  });
  test(
    'write failure preserves display and subsequent operations can recover',
    () async {
      repository.failWrites = true;
      await expectLater(controller.toggleTask('existing'), throwsStateError);
      expect(
        container.read(plannerProvider).requireValue.tasks.single.completed,
        false,
      );
      repository.failWrites = false;
      await controller.toggleTask('existing');
      expect(repository.value.tasks.single.completed, true);
    },
  );
  test('does not retry a committed write when reload fails', () async {
    repository.failReadAfterWrite = true;
    final id = await controller.saveTask(
      PlannerTask(id: 'draft', title: 'Saved', date: date),
    );
    expect(id, 'server-1');
    expect(repository.writeCount, 1);
    expect(container.read(plannerProvider).hasError, true);
    repository.failReads = false;
    container.invalidate(plannerProvider);
    expect((await container.read(plannerProvider.future)).tasks, hasLength(2));
  });
  test('deleting goals preserves linked work', () async {
    await controller.deleteYearGoal('year');
    expect(repository.value.months.single.yearGoalId, isNull);
    await controller.deleteMonthGoal('month');
    expect(repository.value.tasks.single.goalId, isNull);
  });
  test('allows goal type changes with same resource identity', () async {
    await controller.deleteMonthGoal('month');
    await controller.saveMonthGoal(
      MonthGoal(id: 'year', month: DateTime(2026, 11), title: 'Converted'),
    );
    expect(repository.value.yearById('year'), isNull);
    expect(repository.value.monthById('year')!.title, 'Converted');
  });
  test(
    'server validation errors propagate without changing displayed data',
    () async {
      await expectLater(
        controller.saveYearGoal(
          const YearGoal(id: 'year', year: 2025, title: 'Moved'),
        ),
        throwsA(isA<ApiException>()),
      );
      expect(
        container.read(plannerProvider).requireValue.yearById('year')!.year,
        2026,
      );
    },
  );
  test('empty API stays empty without publishing demo records', () async {
    final repository = MemoryRepository();
    final fresh = ProviderContainer(
      overrides: [repositoryProvider.overrideWithValue(repository)],
    );
    final data = await fresh.read(plannerProvider.future);
    expect(data.tasks, isEmpty);
    expect(repository.writeCount, 0);
    fresh.dispose();
  });
}
