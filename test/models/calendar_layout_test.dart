import 'package:flutter_test/flutter_test.dart';
import 'package:another_task_manager/core/calendar_layout.dart';
import 'package:another_task_manager/models/planner_task.dart';

void main() {
  PlannerTask task(String id, int start, int end) => PlannerTask(
    id: id,
    title: id,
    date: DateTime(2026, 11, 8),
    startMinute: start,
    endMinute: end,
  );
  test(
    'overlapping blocks use separate lanes and adjacent blocks reuse them',
    () {
      final positions = placeCalendarTasks([
        task('a', 540, 630),
        task('b', 570, 600),
        task('c', 600, 660),
        task('d', 720, 780),
      ]);
      final a = positions.firstWhere((p) => p.task.id == 'a');
      final b = positions.firstWhere((p) => p.task.id == 'b');
      final c = positions.firstWhere((p) => p.task.id == 'c');
      final d = positions.firstWhere((p) => p.task.id == 'd');
      expect(a.lanes, 2);
      expect(a.lane, isNot(b.lane));
      expect(b.lane, c.lane);
      expect(d.lanes, 1);
    },
  );
}
