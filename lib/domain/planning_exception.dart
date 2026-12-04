class PlanningException implements Exception {
  const PlanningException(this.message);
  final String message;
  @override
  String toString() => message;
}
