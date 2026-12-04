import 'package:flutter/foundation.dart';

const _notProvided = Object();

@immutable
class MonthGoal {
  const MonthGoal({
    required this.id,
    required this.month,
    required this.title,
    this.description,
    this.yearGoalId,
  });
  final String id;
  final DateTime month;
  final String title;
  final String? description;
  final String? yearGoalId;

  MonthGoal copyWith({
    String? title,
    Object? description = _notProvided,
    DateTime? month,
    Object? yearGoalId = _notProvided,
  }) => MonthGoal(
    id: id,
    description: identical(description, _notProvided)
        ? this.description
        : description as String?,
    title: title ?? this.title,
    month: month ?? this.month,
    yearGoalId: identical(yearGoalId, _notProvided)
        ? this.yearGoalId
        : yearGoalId as String?,
  );
  Map<String, Object?> toJson() => {
    'id': id,
    'month': month.toIso8601String(),
    'title': title,
    'description': description,
    'yearGoalId': yearGoalId,
  };
  factory MonthGoal.fromJson(Map<String, dynamic> json) => MonthGoal(
    id: json['id'] as String,
    month: DateTime.parse(json['month'] as String),
    title: json['title'] as String,
    description: json['description'] as String?,
    yearGoalId: json['yearGoalId'] as String?,
  );
}
