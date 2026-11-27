import 'package:flutter/foundation.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/status_evaluator.dart';

/// Immutable domain models exposed to Riverpod providers and UI screens.
@immutable
class CourseSummary {
  const CourseSummary({
    required this.id,
    required this.semesterId,
    required this.title,
    required this.code,
    required this.instructor,
    required this.credits,
    required this.colorHex,
    this.defaultRoom,
    this.grade,
    required this.createdAt,
    required this.pendingAssignments,
    required this.activeProjects,
    required this.upcomingExams,
    required this.nextSessionLabel,
  });

  final int id;
  final int semesterId;
  final String title;
  final String code;
  final String instructor;
  final int credits;
  final String colorHex;
  final String? defaultRoom;
  final double? grade;
  final int createdAt;
  final int pendingAssignments;
  final int activeProjects;
  final int upcomingExams;
  final String? nextSessionLabel;
}

@immutable
class ChecklistItemModel {
  const ChecklistItemModel({
    required this.id,
    required this.assignmentId,
    required this.title,
    required this.isDone,
    required this.sortOrder,
  });

  final int id;
  final int assignmentId;
  final String title;
  final bool isDone;
  final int sortOrder;
}

@immutable
class DeadlineExtensionModel {
  const DeadlineExtensionModel({
    required this.id,
    required this.assignmentId,
    required this.previousDeadline,
    required this.newDeadline,
    this.reason,
    required this.extendedAt,
  });

  final int id;
  final int assignmentId;
  final DateTime previousDeadline;
  final DateTime newDeadline;
  final String? reason;
  final DateTime extendedAt;
}

@immutable
class AssignmentDetailModel {
  const AssignmentDetailModel({
    required this.id,
    required this.courseId,
    required this.courseTitle,
    required this.courseCode,
    required this.courseColorHex,
    required this.title,
    this.description,
    required this.originalDeadline,
    this.extendedDeadline,
    this.extensionReason,
    required this.isCompleted,
    required this.createdAt,
    required this.checklist,
    required this.extensions,
  });

  final int id;
  final int courseId;
  final String courseTitle;
  final String courseCode;
  final String courseColorHex;
  final String title;
  final String? description;
  final DateTime originalDeadline;
  final DateTime? extendedDeadline;
  final String? extensionReason;
  final bool isCompleted;
  final DateTime createdAt;
  final List<ChecklistItemModel> checklist;
  final List<DeadlineExtensionModel> extensions;

  DateTime get effectiveDeadline => extendedDeadline ?? originalDeadline;

  int get doneChecklistCount => checklist.where((c) => c.isDone).length;

  double get checklistProgress =>
      checklist.isEmpty ? (isCompleted ? 1.0 : 0.0) : doneChecklistCount / checklist.length;

  AcademicTaskStatus statusAt(DateTime now) => StatusEvaluator.computeAssignmentStatus(
        isCompleted: isCompleted,
        originalDeadline: originalDeadline,
        extendedDeadline: extendedDeadline,
        checklistDoneCount: doneChecklistCount,
        checklistTotalCount: checklist.length,
        now: now,
      );
}

@immutable
class ProjectTaskModel {
  const ProjectTaskModel({
    required this.id,
    required this.phaseId,
    required this.title,
    required this.isCompleted,
  });

  final int id;
  final int phaseId;
  final String title;
  final bool isCompleted;
}

@immutable
class ProjectPhaseModel {
  const ProjectPhaseModel({
    required this.id,
    required this.projectId,
    required this.phaseNumber,
    required this.title,
    required this.deadline,
    required this.isCompleted,
    required this.tasks,
  });

  final int id;
  final int projectId;
  final int phaseNumber;
  final String title;
  final DateTime deadline;
  final bool isCompleted;
  final List<ProjectTaskModel> tasks;

  int get completedTaskCount => tasks.where((t) => t.isCompleted).length;
}

@immutable
class ProjectDetailModel {
  const ProjectDetailModel({
    required this.id,
    required this.courseId,
    required this.courseTitle,
    required this.courseColorHex,
    required this.title,
    this.description,
    required this.createdAt,
    required this.phases,
  });

  final int id;
  final int courseId;
  final String courseTitle;
  final String courseColorHex;
  final String title;
  final String? description;
  final DateTime createdAt;
  final List<ProjectPhaseModel> phases;

  int get completedPhasesCount => phases.where((p) => p.isCompleted).length;

  int get totalTasksCount =>
      phases.fold<int>(0, (acc, p) => acc + p.tasks.length);

  int get completedTasksCount =>
      phases.fold<int>(0, (acc, p) => acc + p.completedTaskCount);

  double get overallProgress {
    if (phases.isEmpty) return 0;
    if (totalTasksCount > 0) {
      return completedTasksCount / totalTasksCount;
    }
    return completedPhasesCount / phases.length;
  }

  DateTime? get nearestPendingDeadline {
    final pending = phases.where((p) => !p.isCompleted).toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
    return pending.isEmpty ? null : pending.first.deadline;
  }

  AcademicTaskStatus statusAt(DateTime now) => StatusEvaluator.computeProjectStatus(
        totalPhases: phases.length,
        completedPhases: completedPhasesCount,
        totalTasks: totalTasksCount,
        completedTasks: completedTasksCount,
        nearestPendingPhaseDeadline: nearestPendingDeadline,
        now: now,
      );
}

@immutable
class TimetableSessionDetail {
  const TimetableSessionDetail({
    required this.id,
    required this.courseId,
    required this.courseTitle,
    required this.courseCode,
    required this.instructor,
    required this.colorHex,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.classroom,
    required this.repeatWeekly,
    this.hasConflict = false,
  });

  final int id;
  final int courseId;
  final String courseTitle;
  final String courseCode;
  final String instructor;
  final String colorHex;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final String classroom;
  final bool repeatWeekly;
  final bool hasConflict;

  TimetableSessionDetail copyWith({bool? hasConflict}) => TimetableSessionDetail(
        id: id,
        courseId: courseId,
        courseTitle: courseTitle,
        courseCode: courseCode,
        instructor: instructor,
        colorHex: colorHex,
        dayOfWeek: dayOfWeek,
        startTime: startTime,
        endTime: endTime,
        classroom: classroom,
        repeatWeekly: repeatWeekly,
        hasConflict: hasConflict ?? this.hasConflict,
      );
}

@immutable
class ExamDetailModel {
  const ExamDetailModel({
    required this.id,
    required this.courseId,
    required this.courseTitle,
    required this.courseCode,
    required this.courseColorHex,
    this.title,
    required this.examType,
    required this.examDate,
    required this.classroom,
    this.seatNumber,
    this.topics,
    required this.prepPercent,
  });

  final int id;
  final int courseId;
  final String courseTitle;
  final String courseCode;
  final String courseColorHex;
  final String? title;
  final String examType; // midterm | final | quiz
  final DateTime examDate;
  final String classroom;
  final String? seatNumber;
  final String? topics;
  final int prepPercent;
}

enum CalendarActivityKind { assignment, projectPhase, exam, event }

@immutable
class CalendarActivityItem {
  const CalendarActivityItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.colorHex,
    this.courseId,
    this.status,
  });

  final CalendarActivityKind kind;
  final int id;
  final String title;
  final String subtitle;
  final DateTime date;
  final String colorHex;
  final int? courseId;
  final AcademicTaskStatus? status;
}

enum SearchCategory { all, courses, assignments, projects, exams, events }

@immutable
class SearchHit {
  const SearchHit({
    required this.category,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.colorHex,
    this.courseId,
    this.date,
  });

  final SearchCategory category;
  final int id;
  final String title;
  final String subtitle;
  final String colorHex;
  final int? courseId;
  final DateTime? date;
}

@immutable
class DatabaseMetrics {
  const DatabaseMetrics({
    required this.fileSizeBytes,
    required this.semestersCount,
    required this.coursesCount,
    required this.sessionsCount,
    required this.assignmentsCount,
    required this.projectsCount,
    required this.examsCount,
    required this.eventsCount,
    required this.notificationsCount,
  });

  final int fileSizeBytes;
  final int semestersCount;
  final int coursesCount;
  final int sessionsCount;
  final int assignmentsCount;
  final int projectsCount;
  final int examsCount;
  final int eventsCount;
  final int notificationsCount;

  int get totalRecords =>
      semestersCount +
      coursesCount +
      sessionsCount +
      assignmentsCount +
      projectsCount +
      examsCount +
      eventsCount +
      notificationsCount;
}
