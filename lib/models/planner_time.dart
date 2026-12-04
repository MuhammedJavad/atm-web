import 'package:flutter/foundation.dart';

import '../core/dates.dart';

/// A time within a day, preserving the API's second precision.
@immutable
class PlannerTime {
  const PlannerTime(this.minute, [this.second = 0]);

  final int minute;
  final int second;

  static final _pattern = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d(?::[0-5]\d)?$');

  static PlannerTime? tryParse(String text) {
    final value = text.trim();
    if (!_pattern.hasMatch(value)) return null;
    final parts = value.split(':').map(int.parse).toList();
    return PlannerTime(
      parts[0] * 60 + parts[1],
      parts.length == 3 ? parts[2] : 0,
    );
  }

  static PlannerTime parse(String text) =>
      tryParse(text) ?? (throw FormatException('Invalid planner time', text));

  @override
  String toString() =>
      '${PlannerDates.time(minute)}:${second.toString().padLeft(2, '0')}';
}
