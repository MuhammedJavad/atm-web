import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:another_task_manager/core/dates.dart';

import '../support/seed_data.dart';

import 'package:another_task_manager/models/planner_data.dart';

void main() {
  test(
    'round-trips dates, goal links, completion, notes and optional fields',
    () {
      final original = createSeedData(DateTime(2026, 1, 1));
      final restored = PlannerData.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      );
      expect(restored.toJson(), original.toJson());
      expect(restored.tasks.first.date, DateTime(2026, 1, 1));
      expect(restored.monthById('explore')!.month, DateTime(2025, 12));
      expect(restored.monthById('explore')!.yearGoalId, isNull);
    },
  );
  test(
    'copyWith can clear nullable scheduling fields without changing original',
    () {
      final original = createSeedData(DateTime(2026, 11, 6)).tasks.first;
      final queued = original.copyWith(
        date: null,
        startMinute: null,
        endMinute: null,
        goalId: null,
      );
      expect(queued.scheduled, false);
      expect(queued.goalId, isNull);
      expect(original.scheduled, true);
      expect(original.goalId, 'workflow');
    },
  );
  test('calendar arithmetic crosses month/year boundaries', () {
    expect(PlannerDates.addDays(DateTime(2026, 12, 31), 1), DateTime(2027));
    expect(
      PlannerDates.weekStart(DateTime(2026, 11, 1)),
      DateTime(2026, 10, 26),
    );
    expect(PlannerDates.time(645), '10:45');
    expect(PlannerDates.duration(90), '1h 30m');
  });
}
