import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_session.dart';
import '../data/api_planner_repository.dart';
import '../data/atm_api.dart';
import '../data/planner_repository.dart';
import '../domain/planner_validation.dart';
import '../domain/planning_exception.dart';
import '../models/month_goal.dart';
import '../models/planner_data.dart';
import '../models/planner_task.dart';
import '../models/year_goal.dart';

export '../domain/planning_exception.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final apiProvider = Provider<AtmApi>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  const endpoint = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:5100/api/v1',
  );
  final session = ref.read(authSessionProvider);
  return AtmApi(
    baseUrl: Uri.parse(endpoint),
    client: client,
    token: () => session.token,
    onUnauthorized: session.signOut,
  );
});
final repositoryProvider = Provider<PlannerRepository>(
  (ref) => ApiPlannerRepository(ref.watch(apiProvider)),
);
final plannerProvider = AsyncNotifierProvider<PlannerController, PlannerData>(
  PlannerController.new,
);

/// Serializes operations and reloads server-owned IDs, normalization and links.
/// A successful write is never retried merely because its follow-up read failed.
class PlannerController extends AsyncNotifier<PlannerData> {
  Future<void> _pending = Future<void>.value();
  @override
  Future<PlannerData> build() => ref.read(repositoryProvider).load();
  String newId() => 'new-${DateTime.now().microsecondsSinceEpoch}';

  Future<String> _mutate(
    Future<String> Function(PlannerRepository, PlannerData) operation,
  ) {
    final future = _pending.then((_) async {
      if (!ref.mounted) {
        throw const ApiException('Your session changed. Please sign in again.');
      }
      final before = state.requireValue;
      final repository = ref.read(repositoryProvider);
      final id = await operation(repository, before);
      if (!ref.mounted) return id;
      try {
        final latest = await repository.load();
        if (ref.mounted) state = AsyncData(latest);
      } catch (error, stack) {
        if (ref.mounted) {
          state = AsyncError(
            const ApiException(
              'Your change was saved, but the updated plan could not be loaded. Refresh to continue.',
            ),
            stack,
          );
        }
      }
      return id;
    });
    _pending = future.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return future;
  }

  Future<String> saveTask(PlannerTask task) => _mutate((repository, data) {
    PlannerValidation.task(task, data);
    return repository.saveTask(
      task.copyWith(title: task.title.trim()),
      create: !data.tasks.any((t) => t.id == task.id),
    );
  });
  Future<void> toggleTask(String id) async {
    await _mutate((repository, data) {
      final task = data.tasks.where((t) => t.id == id).firstOrNull;
      if (task == null) {
        throw const PlanningException('This task no longer exists.');
      }
      return repository.saveTask(
        task.copyWith(completed: !task.completed),
        create: false,
      );
    });
  }

  Future<void> deleteTask(String id) async {
    await _mutate((repository, _) async {
      await repository.deleteTask(id);
      return id;
    });
  }

  Future<String> saveYearGoal(YearGoal goal) => _mutate((repository, data) {
    PlannerValidation.goalTitle(goal.title);
    PlannerValidation.description(goal.description);
    return repository.saveYearGoal(
      goal.copyWith(title: goal.title.trim()),
      create: !data.hasGoal(goal.id),
    );
  });
  Future<String> saveMonthGoal(MonthGoal goal) => _mutate((repository, data) {
    PlannerValidation.monthGoal(goal, data);
    return repository.saveMonthGoal(
      goal.copyWith(title: goal.title.trim()),
      create: !data.hasGoal(goal.id),
    );
  });
  Future<void> deleteYearGoal(String id) => _deleteGoal(id);
  Future<void> deleteMonthGoal(String id) => _deleteGoal(id);
  Future<void> _deleteGoal(String id) async {
    await _mutate((repository, _) async {
      await repository.deleteGoal(id);
      return id;
    });
  }
}
