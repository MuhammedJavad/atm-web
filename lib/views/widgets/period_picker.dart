import 'package:flutter/material.dart';

import '../../core/dates.dart';
import 'sheet_frame.dart';

Future<int?> pickYear(
  BuildContext context, {
  required int selected,
  required int current,
  required Iterable<int> existing,
}) {
  final years = {
    selected,
    current,
    ...List.generate(10, (i) => current - i),
    ...existing,
  }.toList()..sort((a, b) => b.compareTo(a));
  return showPlannerSheet<int>(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetHeading('Choose a year'),
        for (final year in years)
          ListTile(
            key: ValueKey('year-$year'),
            contentPadding: EdgeInsets.zero,
            title: Text('$year${year == current ? ' · This year' : ''}'),
            trailing: selected == year ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(context, rootNavigator: true).pop(year),
          ),
      ],
    ),
  );
}

Future<DateTime?> pickMonth(
  BuildContext context, {
  required DateTime selected,
  required DateTime current,
  required Iterable<DateTime> existing,
}) {
  final keys = {
    PlannerDates.dateKey(selected),
    ...List.generate(
      36,
      (i) => PlannerDates.dateKey(DateTime(current.year, current.month - i)),
    ),
    ...existing.map((m) => PlannerDates.dateKey(PlannerDates.month(m))),
  }.toList()..sort((a, b) => b.compareTo(a));
  return showPlannerSheet<DateTime>(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetHeading('Choose a month'),
        for (final key in keys)
          ListTile(
            key: ValueKey('month-$key'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              '${PlannerDates.monthLabel(DateTime.parse(key))}${PlannerDates.sameMonth(DateTime.parse(key), current) ? ' · This month' : ''}',
            ),
            trailing: PlannerDates.sameMonth(DateTime.parse(key), selected)
                ? const Icon(Icons.check)
                : null,
            onTap: () => Navigator.of(
              context,
              rootNavigator: true,
            ).pop(DateTime.parse(key)),
          ),
      ],
    ),
  );
}
