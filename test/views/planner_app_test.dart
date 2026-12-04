import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:another_task_manager/app.dart';
import 'package:another_task_manager/controllers/planner_controller.dart';
import 'package:another_task_manager/core/router.dart';

import '../support/seed_data.dart';

import 'package:another_task_manager/views/widgets/planner_calendar.dart';

import '../support/memory_repository.dart';

void main() {
  final today = DateTime(2026, 11, 6);
  Future<MemoryRepository> launch(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = MemoryRepository(createSeedData(today));
    final router = createRouter(initialLocation: '/today');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(() => today),
        ],
        child: PlannerApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  Future<void> navigate(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('year and month history show the selected period', (
    tester,
  ) async {
    await launch(tester);
    await navigate(tester, 'This year');
    await tester.tap(find.byKey(const Key('period-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('year-2025')));
    await tester.pumpAndSettle();
    expect(find.text('2025 goals'), findsOneWidget);
    expect(find.text('Make space for personal projects'), findsOneWidget);
    await navigate(tester, 'This month');
    await tester.tap(find.byKey(const Key('period-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('month-2026-10-01')));
    await tester.pumpAndSettle();
    expect(find.text('Explore ideas worth building'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('capture and completion persist through screen navigation', (
    tester,
  ) async {
    final repository = await launch(tester);
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task-title')), 'A real task');
    await tester.ensureVisible(find.byKey(const Key('save-task')));
    await tester.tap(find.byKey(const Key('save-task')));
    await tester.pumpAndSettle();
    expect(repository.value.tasks.any((t) => t.title == 'A real task'), true);
    await tester.scrollUntilVisible(
      find.text('A real task'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('A real task'), findsOneWidget);
    final created = repository.value.tasks.firstWhere(
      (t) => t.title == 'A real task',
    );
    final tile = find.byKey(ValueKey(created.id));
    await tester.tap(
      find.descendant(of: tile, matching: find.byTooltip('Complete task')),
    );
    await tester.pumpAndSettle();
    expect(
      repository.value.tasks.firstWhere((t) => t.id == created.id).completed,
      true,
    );
    await navigate(tester, 'This week');
    await navigate(tester, 'Today');
    expect(find.text('A real task'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'today calendar and weekly calendar render at narrow and wide widths',
    (tester) async {
      await launch(tester, size: const Size(320, 740));
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      expect(find.byType(PlannerCalendar), findsOneWidget);
      expect(tester.takeException(), isNull);
      await navigate(tester, 'This week');
      expect(find.byType(PlannerCalendar), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await navigate(tester, 'This month');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('new goals appear in their selected period', (tester) async {
    final repository = await launch(tester);
    await navigate(tester, 'This year');
    await tester.tap(find.text('Add goal'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('goal-title')),
      'Learn to draw',
    );
    await tester.ensureVisible(find.byKey(const Key('save-goal')));
    await tester.tap(find.byKey(const Key('save-goal')));
    await tester.pumpAndSettle();
    expect(repository.value.years.any((g) => g.title == 'Learn to draw'), true);
    expect(find.text('Learn to draw'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('goal editor changes type and follows the converted resource', (
    tester,
  ) async {
    final repository = await launch(tester);
    await navigate(tester, 'This year');
    await tester.tap(find.text('Add goal'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('goal-title')),
      'A convertible goal',
    );
    await tester.ensureVisible(find.byKey(const Key('save-goal')));
    await tester.tap(find.byKey(const Key('save-goal')));
    await tester.pumpAndSettle();
    final id = repository.value.years
        .firstWhere((g) => g.title == 'A convertible goal')
        .id;
    await tester.ensureVisible(find.text('A convertible goal'));
    await tester.tap(find.text('A convertible goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('save-goal')));
    await tester.tap(find.byKey(const Key('save-goal')));
    await tester.pumpAndSettle();
    expect(repository.value.yearById(id), isNull);
    expect(repository.value.monthById(id), isNotNull);
    expect(find.text('A convertible goal'), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
