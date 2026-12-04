import 'package:flutter/foundation.dart';

const _notProvided = Object();

@immutable
class YearGoal {
  const YearGoal({
    required this.id,
    required this.year,
    required this.title,
    this.description,
    this.reason = '',
  });
  final String id;
  final int year;
  final String title;
  final String? description;
  final String reason;

  YearGoal copyWith({
    String? title,
    int? year,
    String? reason,
    Object? description = _notProvided,
  }) => YearGoal(
    id: id,
    description: identical(description, _notProvided)
        ? this.description
        : description as String?,
    year: year ?? this.year,
    title: title ?? this.title,
    reason: reason ?? this.reason,
  );
  Map<String, Object?> toJson() => {
    'id': id,
    'year': year,
    'title': title,
    'description': description,
    'reason': reason,
  };
  factory YearGoal.fromJson(Map<String, dynamic> json) => YearGoal(
    id: json['id'] as String,
    year: json['year'] as int,
    title: json['title'] as String,
    description: json['description'] as String?,
    reason: json['reason'] as String? ?? '',
  );
}
