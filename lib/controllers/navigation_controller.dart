import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/dates.dart';
import 'planner_controller.dart';

@immutable
class PlannerNavigation {
  const PlannerNavigation({
    required this.day,
    required this.week,
    required this.month,
    required this.year,
    this.calendarView = false,
  });
  final DateTime day;
  final DateTime week;
  final DateTime month;
  final int year;
  final bool calendarView;
  PlannerNavigation copyWith({
    DateTime? day,
    DateTime? week,
    DateTime? month,
    int? year,
    bool? calendarView,
  }) => PlannerNavigation(
    day: day ?? this.day,
    week: week ?? this.week,
    month: month ?? this.month,
    year: year ?? this.year,
    calendarView: calendarView ?? this.calendarView,
  );
}

final navigationProvider =
    NotifierProvider<NavigationController, PlannerNavigation>(
      NavigationController.new,
    );

class NavigationController extends Notifier<PlannerNavigation> {
  @override
  PlannerNavigation build() {
    final now = PlannerDates.day(ref.read(clockProvider)());
    return PlannerNavigation(
      day: now,
      week: PlannerDates.weekStart(now),
      month: PlannerDates.month(now),
      year: now.year,
    );
  }

  void selectDay(DateTime day) =>
      state = state.copyWith(day: PlannerDates.day(day));
  void selectWeek(DateTime day) =>
      state = state.copyWith(week: PlannerDates.weekStart(day));
  void selectMonth(DateTime month) =>
      state = state.copyWith(month: PlannerDates.month(month));
  void selectYear(int year) => state = state.copyWith(year: year);
  void showCalendar(bool value) => state = state.copyWith(calendarView: value);
}
