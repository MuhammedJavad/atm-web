import '../../domain/planning_exception.dart';
import '../../data/atm_api.dart';

String planningError(Object error) => switch (error) {
  PlanningException(:final message) => message,
  ApiException(:final message) => message,
  _ => 'Could not reach the server. Please try again.',
};
