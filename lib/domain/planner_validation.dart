import '../models/planner_data.dart';
import '../models/month_goal.dart';
import '../models/planner_task.dart';
import 'planning_exception.dart';
import 'markdown_description.dart';

/// Business rules shared by planner commands, independent of UI and storage.
abstract final class PlannerValidation {
  static const maxTitleLength = 300;

  static void task(PlannerTask task, PlannerData data) {
    description(task.description);
    if (task.title.trim().isEmpty || task.title.runes.length > maxTitleLength) {
      throw const PlanningException('Use a task title of 1–300 characters.');
    }
    if (task.goalId != null && !data.hasGoal(task.goalId!)) {
      throw const PlanningException('The linked goal no longer exists.');
    }
    if (task.date == null) {
      throw const PlanningException('Choose a date for this task.');
    }
    if ((task.startMinute == null) != (task.endMinute == null)) {
      throw const PlanningException('Choose both a start and an end time.');
    }
    if (task.startMinute != null &&
        (task.startMinute! < 0 ||
            task.endMinute! > 1439 ||
            task.startSecond < 0 ||
            task.startSecond > 59 ||
            task.endSecond < 0 ||
            task.endSecond > 59 ||
            task.endMinute! * 60 + task.endSecond <=
                task.startMinute! * 60 + task.startSecond)) {
      throw const PlanningException(
        'End time must be after start time, within the same day.',
      );
    }
  }

  static void description(String? value) {
    final error = MarkdownDescription.validate(value);
    if (error != null) throw PlanningException(error);
  }

  static void goalTitle(String title) {
    if (title.trim().isEmpty || title.runes.length > maxTitleLength) {
      throw const PlanningException('Use a goal title of 1–300 characters.');
    }
  }

  static void monthGoal(MonthGoal goal, PlannerData data) {
    description(goal.description);
    goalTitle(goal.title);
    if (goal.yearGoalId != null &&
        data.yearById(goal.yearGoalId)?.year != goal.month.year) {
      throw const PlanningException('Choose a yearly goal from the same year.');
    }
  }
}
