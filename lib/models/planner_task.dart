import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import 'planner_time.dart';

const _notProvided = Object();

@immutable
class PlannerTask {
  const PlannerTask({
    required this.id,
    required this.title,
    this.description,
    this.goalId,
    this.date,
    this.startMinute,
    this.endMinute,
    this.startSecond = 0,
    this.endSecond = 0,
    this.completed = false,
  });
  final String id;
  final String title;
  final String? description;
  final String? goalId;
  final DateTime? date;
  final int? startMinute;
  final int? endMinute;
  final int startSecond;
  final int endSecond;
  String? get startTime => startMinute == null
      ? null
      : PlannerTime(startMinute!, startSecond).toString();
  String? get endTime =>
      endMinute == null ? null : PlannerTime(endMinute!, endSecond).toString();
  final bool completed;
  bool get scheduled =>
      date != null && startMinute != null && endMinute != null;
  int get duration => scheduled ? endMinute! - startMinute! : 0;

  PlannerTask copyWith({
    String? title,
    Object? description = _notProvided,
    Object? goalId = _notProvided,
    Object? date = _notProvided,
    Object? startMinute = _notProvided,
    Object? endMinute = _notProvided,
    int? startSecond,
    int? endSecond,
    bool? completed,
  }) => PlannerTask(
    id: id,
    description: identical(description, _notProvided)
        ? this.description
        : description as String?,
    title: title ?? this.title,
    goalId: identical(goalId, _notProvided) ? this.goalId : goalId as String?,
    date: identical(date, _notProvided) ? this.date : date as DateTime?,
    startMinute: identical(startMinute, _notProvided)
        ? this.startMinute
        : startMinute as int?,
    endMinute: identical(endMinute, _notProvided)
        ? this.endMinute
        : endMinute as int?,
    startSecond: startSecond ?? this.startSecond,
    endSecond: endSecond ?? this.endSecond,
    completed: completed ?? this.completed,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'goalId': goalId,
    'date': date == null ? null : PlannerDates.dateKey(date!),
    'startMinute': startMinute,
    'endMinute': endMinute,
    'startSecond': startSecond,
    'endSecond': endSecond,
    'completed': completed,
  };
  factory PlannerTask.fromJson(Map<String, dynamic> json) => PlannerTask(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    goalId: json['goalId'] as String?,
    date: json['date'] == null ? null : DateTime.parse(json['date'] as String),
    startMinute: json['startMinute'] as int?,
    endMinute: json['endMinute'] as int?,
    startSecond: json['startSecond'] as int? ?? 0,
    endSecond: json['endSecond'] as int? ?? 0,
    completed: json['completed'] as bool? ?? false,
  );
}
