import '../l10n/app_strings.dart';

/// Computes task and project statuses following CampusLife Product Overview rules:
/// Completion is ALWAYS checked before deadline so finished tasks are never flagged Overdue.
abstract final class StatusEvaluator {
  static AcademicTaskStatus computeAssignmentStatus({
    required bool isCompleted,
    required DateTime originalDeadline,
    DateTime? extendedDeadline,
    int checklistDoneCount = 0,
    int checklistTotalCount = 0,
    DateTime? now,
  }) {
    if (isCompleted) {
      return AcademicTaskStatus.completed;
    }
    final clock = now ?? DateTime.now();
    final effectiveDeadline = extendedDeadline ?? originalDeadline;
    if (effectiveDeadline.isBefore(clock)) {
      return AcademicTaskStatus.overdue;
    }
    if (extendedDeadline != null) {
      return AcademicTaskStatus.extended;
    }
    if (checklistTotalCount > 0 && checklistDoneCount > 0) {
      return AcademicTaskStatus.inProgress;
    }
    return AcademicTaskStatus.notStarted;
  }

  static AcademicTaskStatus computeProjectStatus({
    required int totalPhases,
    required int completedPhases,
    required int totalTasks,
    required int completedTasks,
    DateTime? nearestPendingPhaseDeadline,
    DateTime? now,
  }) {
    if (totalPhases > 0 && completedPhases >= totalPhases) {
      return AcademicTaskStatus.completed;
    }
    final clock = now ?? DateTime.now();
    if (nearestPendingPhaseDeadline != null &&
        nearestPendingPhaseDeadline.isBefore(clock)) {
      return AcademicTaskStatus.overdue;
    }
    if (completedPhases > 0 || completedTasks > 0) {
      return AcademicTaskStatus.inProgress;
    }
    return AcademicTaskStatus.notStarted;
  }
}
