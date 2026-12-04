import 'package:another_task_manager/models/planner_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses minute and second precision, including day boundaries', () {
    for (final (text, minute, second) in [
      ('00:00', 0, 0),
      ('09:15', 555, 0),
      (' 09:15:07 ', 555, 7),
      ('23:59:59', 1439, 59),
    ]) {
      final time = PlannerTime.parse(text);
      expect(time.minute, minute);
      expect(time.second, second);
      final restored = PlannerTime.parse(time.toString());
      expect(restored.minute, minute);
      expect(restored.second, second);
    }
  });

  test('rejects malformed or out-of-day times', () {
    for (final text in [
      '',
      '9:00',
      '24:00',
      '12:60',
      '12:00:60',
      '-1:00',
      '12:00:00:01',
    ]) {
      expect(PlannerTime.tryParse(text), isNull, reason: text);
      expect(() => PlannerTime.parse(text), throwsFormatException);
    }
  });
}
