import '../models/planner_task.dart';

class CalendarPlacement {
  const CalendarPlacement(this.task, this.lane, this.lanes);
  final PlannerTask task;
  final int lane;
  final int lanes;
}

/// Connected overlap groups share columns; adjacent blocks reuse a lane.
List<CalendarPlacement> placeCalendarTasks(List<PlannerTask> tasks) {
  int start(PlannerTask task) => task.startMinute! * 60 + task.startSecond;
  int end(PlannerTask task) => task.endMinute! * 60 + task.endSecond;
  final ordered = tasks.where((t) => t.scheduled).toList()
    ..sort((a, b) {
      final result = start(a).compareTo(start(b));
      return result == 0 ? end(a).compareTo(end(b)) : result;
    });
  final result = <CalendarPlacement>[];
  var group = <PlannerTask>[];
  var groupEnd = -1;
  void flush() {
    final laneEnds = <int>[];
    final placements = <(PlannerTask, int)>[];
    for (final task in group) {
      var lane = laneEnds.indexWhere((lastEnd) => lastEnd <= start(task));
      if (lane == -1) {
        lane = laneEnds.length;
        laneEnds.add(end(task));
      } else {
        laneEnds[lane] = end(task);
      }
      placements.add((task, lane));
    }
    result.addAll(
      placements.map((p) => CalendarPlacement(p.$1, p.$2, laneEnds.length)),
    );
    group = [];
  }

  for (final task in ordered) {
    if (group.isNotEmpty && start(task) >= groupEnd) flush();
    if (group.isEmpty) groupEnd = end(task);
    group.add(task);
    if (end(task) > groupEnd) groupEnd = end(task);
  }
  if (group.isNotEmpty) flush();
  return result;
}
