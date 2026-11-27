import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/utils/schedule_conflict.dart';
import '../database/app_database.dart';
import '../models/academic_models.dart';
import '../services/notification_service.dart';

/// Unified offline repository over Drift SQLite + LocalNotificationService sync.
class AcademicRepository {
  AcademicRepository(this.db, this.notifications);

  final AppDatabase db;
  final LocalNotificationService notifications;

  Stream<T> _watchTables<T>(
    List<TableInfo> tables,
    Future<T> Function() loader,
  ) async* {
    yield await loader();
    await for (final _ in db.tableUpdates(TableUpdateQuery.onAllTables(tables))) {
      yield await loader();
    }
  }

  // -------------------- SEMESTERS --------------------

  Stream<List<Semester>> watchAllSemesters() {
    return (db.select(db.semesters)
          ..orderBy([
            (t) => OrderingTerm(expression: t.isArchived, mode: OrderingMode.asc),
            (t) => OrderingTerm(expression: t.startDate, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Stream<Semester?> watchActiveSemester() {
    return (db.select(db.semesters)
          ..where((t) => t.isArchived.equals(false))
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<int> createSemester({
    required String title,
    required DateTime startDate,
    required DateTime endDate,
    bool archivePreviousActive = true,
  }) async {
    return db.transaction(() async {
      if (archivePreviousActive) {
        await (db.update(db.semesters)..where((t) => t.isArchived.equals(false)))
            .write(const SemestersCompanion(isArchived: Value(true)));
      }
      return db.into(db.semesters).insert(
            SemestersCompanion.insert(
              title: title.trim(),
              startDate: startDate.millisecondsSinceEpoch,
              endDate: endDate.millisecondsSinceEpoch,
              isArchived: const Value(false),
              createdAt: DateTime.now().millisecondsSinceEpoch,
            ),
          );
    });
  }

  Future<void> archiveSemester(int semesterId, {double? gpa}) async {
    await db.transaction(() async {
      final semCourses = await (db.select(db.courses)
            ..where((c) => c.semesterId.equals(semesterId)))
          .get();
      final totalCredits = semCourses.fold<int>(0, (acc, c) => acc + c.credits);

      // Compute weighted GPA automatically from graded courses if gpa wasn't passed
      double? computedGpa = gpa;
      if (computedGpa == null) {
        var gradedCredits = 0;
        var weightedSum = 0.0;
        for (final c in semCourses) {
          if (c.grade != null) {
            gradedCredits += c.credits;
            weightedSum += c.grade! * c.credits;
          }
        }
        if (gradedCredits > 0) {
          computedGpa = double.parse((weightedSum / gradedCredits).toStringAsFixed(2));
        }
      }

      // Cancel scheduled local alerts for this semester's pending items cleanly
      for (final c in semCourses) {
        final courseAssignments = await (db.select(db.assignments)
              ..where((a) => a.courseId.equals(c.id)))
            .get();
        for (final a in courseAssignments) {
          await notifications.cancelReminder(100000 + a.id);
        }
        final courseExams = await (db.select(db.exams)
              ..where((e) => e.courseId.equals(c.id)))
            .get();
        for (final e in courseExams) {
          await notifications.cancelReminder(200000 + e.id);
        }
      }

      await (db.update(db.semesters)..where((s) => s.id.equals(semesterId))).write(
        SemestersCompanion(
          isArchived: const Value(true),
          totalCredits: Value(totalCredits),
          gpa: Value(computedGpa),
        ),
      );
    });
  }

  // -------------------- COURSES --------------------

  Stream<List<CourseSummary>> watchCoursesBySemester(
    int semesterId, {
    required bool isPersian,
  }) {
    return _watchTables(
      [
        db.courses,
        db.assignments,
        db.projects,
        db.projectPhases,
        db.exams,
        db.timetableSessions,
      ],
      () => _loadCourseSummaries(semesterId, isPersian: isPersian),
    );
  }

  Future<List<CourseSummary>> _loadCourseSummaries(
    int semesterId, {
    required bool isPersian,
  }) async {
    final courses = await (db.select(db.courses)
          ..where((c) => c.semesterId.equals(semesterId))
          ..orderBy([(c) => OrderingTerm(expression: c.createdAt, mode: OrderingMode.asc)]))
        .get();
    final assignments = await db.select(db.assignments).get();
    final projects = await db.select(db.projects).get();
    final phases = await db.select(db.projectPhases).get();
    final exams = await db.select(db.exams).get();
    final sessions = await db.select(db.timetableSessions).get();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    return courses.map((c) {
      final pendingA = assignments
          .where((a) => a.courseId == c.id && !a.isCompleted)
          .length;
      final cProjects = projects.where((p) => p.courseId == c.id).toList();
      final activeP = cProjects.where((p) {
        final pPhases = phases.where((ph) => ph.projectId == p.id).toList();
        if (pPhases.isEmpty) return true;
        return pPhases.any((ph) => !ph.isCompleted);
      }).length;
      final upExams = exams
          .where((e) => e.courseId == c.id && e.examDate >= nowMs)
          .length;
      final cSessions = sessions.where((s) => s.courseId == c.id).toList();
      String? nextLabel;
      if (cSessions.isNotEmpty) {
        final s = cSessions.first;
        final day = DateFormatter.weekdayName(s.dayOfWeek, isPersian: isPersian);
        final time = DateFormatter.formatHhMm(s.startTime, isPersian: isPersian);
        nextLabel = '$day $time';
      }
      return CourseSummary(
        id: c.id,
        semesterId: c.semesterId,
        title: c.title,
        code: c.code,
        instructor: c.instructor,
        credits: c.credits,
        colorHex: c.colorHex,
        defaultRoom: c.defaultRoom,
        grade: c.grade,
        createdAt: c.createdAt,
        pendingAssignments: pendingA,
        activeProjects: activeP,
        upcomingExams: upExams,
        nextSessionLabel: nextLabel,
      );
    }).toList();
  }

  Future<List<Course>> getCoursesOnce(int semesterId) {
    return (db.select(db.courses)
          ..where((c) => c.semesterId.equals(semesterId))
          ..orderBy([(c) => OrderingTerm(expression: c.createdAt, mode: OrderingMode.asc)]))
        .get();
  }

  Future<int> saveCourse({
    int? id,
    required int semesterId,
    required String title,
    required String code,
    required String instructor,
    required int credits,
    required String colorHex,
    String? defaultRoom,
    double? grade,
  }) async {
    return db.transaction(() async {
      final courseId = id == null
          ? await db.into(db.courses).insert(
                CoursesCompanion.insert(
                  semesterId: semesterId,
                  title: title.trim(),
                  code: code.trim(),
                  instructor: instructor.trim(),
                  credits: Value(credits),
                  colorHex: colorHex,
                  defaultRoom: Value(defaultRoom?.trim().isEmpty == true ? null : defaultRoom?.trim()),
                  grade: Value(grade),
                  createdAt: DateTime.now().millisecondsSinceEpoch,
                ),
              )
          : await (() async {
              await (db.update(db.courses)..where((c) => c.id.equals(id))).write(
                CoursesCompanion(
                  title: Value(title.trim()),
                  code: Value(code.trim()),
                  instructor: Value(instructor.trim()),
                  credits: Value(credits),
                  colorHex: Value(colorHex),
                  defaultRoom: Value(defaultRoom?.trim().isEmpty == true ? null : defaultRoom?.trim()),
                  grade: Value(grade),
                ),
              );
              return id;
            })();

      // Keep semester totalCredits in sync cleanly
      final semCourses = await (db.select(db.courses)
            ..where((c) => c.semesterId.equals(semesterId)))
          .get();
      final totalCredits = semCourses.fold<int>(0, (sum, c) => sum + c.credits);
      await (db.update(db.semesters)..where((s) => s.id.equals(semesterId)))
          .write(SemestersCompanion(totalCredits: Value(totalCredits)));

      return courseId;
    });
  }

  Future<void> deleteCourse(int courseId) async {
    final row = await (db.select(db.courses)..where((c) => c.id.equals(courseId)))
        .getSingleOrNull();
    if (row == null) return;
    await db.transaction(() async {
      await (db.delete(db.courses)..where((c) => c.id.equals(courseId))).go();
      final remaining = await (db.select(db.courses)
            ..where((c) => c.semesterId.equals(row.semesterId)))
          .get();
      final totalCredits = remaining.fold<int>(0, (sum, c) => sum + c.credits);
      await (db.update(db.semesters)..where((s) => s.id.equals(row.semesterId)))
          .write(SemestersCompanion(totalCredits: Value(totalCredits)));
    });
  }

  // -------------------- TIMETABLE SESSIONS --------------------

  Stream<List<TimetableSessionDetail>> watchTimetableForSemester(int semesterId) {
    return _watchTables([db.timetableSessions, db.courses], () async {
      final courses = await (db.select(db.courses)
            ..where((c) => c.semesterId.equals(semesterId)))
          .get();
      if (courses.isEmpty) return [];
      final courseMap = {for (final c in courses) c.id: c};
      final sessions = await (db.select(db.timetableSessions)
            ..where((s) => s.courseId.isIn(courseMap.keys.toList())))
          .get();

      final conflicts = ScheduleConflictUtils.findConflictingIds(
        sessions
            .map(
              (s) => (
                id: s.id,
                dayOfWeek: s.dayOfWeek,
                startTime: s.startTime,
                endTime: s.endTime,
              ),
            )
            .toList(),
      );

      final list = sessions.map((s) {
        final c = courseMap[s.courseId]!;
        return TimetableSessionDetail(
          id: s.id,
          courseId: c.id,
          courseTitle: c.title,
          courseCode: c.code,
          instructor: c.instructor,
          colorHex: c.colorHex,
          dayOfWeek: s.dayOfWeek,
          startTime: s.startTime,
          endTime: s.endTime,
          classroom: s.classroom,
          repeatWeekly: s.repeatWeekly,
          hasConflict: conflicts.contains(s.id),
        );
      }).toList()
        ..sort((a, b) {
          final cmpDay = a.dayOfWeek.compareTo(b.dayOfWeek);
          if (cmpDay != 0) return cmpDay;
          return ScheduleConflictUtils.parseMinutes(a.startTime)
              .compareTo(ScheduleConflictUtils.parseMinutes(b.startTime));
        });
      return list;
    });
  }

  Future<int> saveSession({
    int? id,
    required int courseId,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    required String classroom,
    bool repeatWeekly = true,
  }) async {
    if (id == null) {
      return db.into(db.timetableSessions).insert(
            TimetableSessionsCompanion.insert(
              courseId: courseId,
              dayOfWeek: dayOfWeek,
              startTime: startTime,
              endTime: endTime,
              classroom: classroom.trim(),
              repeatWeekly: Value(repeatWeekly),
            ),
          );
    }
    await (db.update(db.timetableSessions)..where((s) => s.id.equals(id))).write(
      TimetableSessionsCompanion(
        courseId: Value(courseId),
        dayOfWeek: Value(dayOfWeek),
        startTime: Value(startTime),
        endTime: Value(endTime),
        classroom: Value(classroom.trim()),
        repeatWeekly: Value(repeatWeekly),
      ),
    );
    return id;
  }

  Future<void> deleteSession(int sessionId) async {
    await (db.delete(db.timetableSessions)..where((s) => s.id.equals(sessionId)))
        .go();
  }

  // -------------------- ASSIGNMENTS & CHECKLISTS --------------------

  Stream<List<AssignmentDetailModel>> watchAssignments({
    int? semesterId,
    int? courseId,
  }) {
    return _watchTables(
      [db.assignments, db.checklistItems, db.deadlineExtensions, db.courses],
      () => _loadAssignments(semesterId: semesterId, courseId: courseId),
    );
  }

  Future<List<AssignmentDetailModel>> _loadAssignments({
    int? semesterId,
    int? courseId,
  }) async {
    final coursesQuery = db.select(db.courses);
    if (semesterId != null) {
      coursesQuery.where((c) => c.semesterId.equals(semesterId));
    }
    if (courseId != null) {
      coursesQuery.where((c) => c.id.equals(courseId));
    }
    final courses = await coursesQuery.get();
    if (courses.isEmpty) return [];
    final courseMap = {for (final c in courses) c.id: c};

    final rows = await (db.select(db.assignments)
          ..where((a) => a.courseId.isIn(courseMap.keys.toList())))
        .get();
    final checks = await (db.select(db.checklistItems)
          ..orderBy([(c) => OrderingTerm(expression: c.sortOrder)]))
        .get();
    final exts = await (db.select(db.deadlineExtensions)
          ..orderBy([(e) => OrderingTerm(expression: e.extendedAt, mode: OrderingMode.desc)]))
        .get();

    final list = rows.map((a) {
      final c = courseMap[a.courseId]!;
      return AssignmentDetailModel(
        id: a.id,
        courseId: c.id,
        courseTitle: c.title,
        courseCode: c.code,
        courseColorHex: c.colorHex,
        title: a.title,
        description: a.description,
        originalDeadline: DateTime.fromMillisecondsSinceEpoch(a.originalDeadline),
        extendedDeadline: a.extendedDeadline != null
            ? DateTime.fromMillisecondsSinceEpoch(a.extendedDeadline!)
            : null,
        extensionReason: a.extensionReason,
        isCompleted: a.isCompleted,
        createdAt: DateTime.fromMillisecondsSinceEpoch(a.createdAt),
        checklist: checks
            .where((ci) => ci.assignmentId == a.id)
            .map(
              (ci) => ChecklistItemModel(
                id: ci.id,
                assignmentId: ci.assignmentId,
                title: ci.title,
                isDone: ci.isDone,
                sortOrder: ci.sortOrder,
              ),
            )
            .toList(),
        extensions: exts
            .where((ex) => ex.assignmentId == a.id)
            .map(
              (ex) => DeadlineExtensionModel(
                id: ex.id,
                assignmentId: ex.assignmentId,
                previousDeadline:
                    DateTime.fromMillisecondsSinceEpoch(ex.previousDeadline),
                newDeadline: DateTime.fromMillisecondsSinceEpoch(ex.newDeadline),
                reason: ex.reason,
                extendedAt: DateTime.fromMillisecondsSinceEpoch(ex.extendedAt),
              ),
            )
            .toList(),
      );
    }).toList()
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) {
          return a.isCompleted ? 1 : -1;
        }
        return a.effectiveDeadline.compareTo(b.effectiveDeadline);
      });
    return list;
  }

  Future<int> saveAssignment({
    int? id,
    required int courseId,
    required String title,
    String? description,
    required DateTime originalDeadline,
    List<String>? initialChecklist,
    int reminderLeadMinutes = 30,
  }) async {
    final assignmentId = await db.transaction(() async {
      final targetId = id == null
          ? await db.into(db.assignments).insert(
                AssignmentsCompanion.insert(
                  courseId: courseId,
                  title: title.trim(),
                  description: Value(
                    description?.trim().isEmpty == true ? null : description?.trim(),
                  ),
                  originalDeadline: originalDeadline.millisecondsSinceEpoch,
                  createdAt: DateTime.now().millisecondsSinceEpoch,
                ),
              )
          : await (() async {
              await (db.update(db.assignments)..where((a) => a.id.equals(id))).write(
                AssignmentsCompanion(
                  courseId: Value(courseId),
                  title: Value(title.trim()),
                  description: Value(
                    description?.trim().isEmpty == true ? null : description?.trim(),
                  ),
                  originalDeadline: Value(originalDeadline.millisecondsSinceEpoch),
                ),
              );
              return id;
            })();

      if (id == null && initialChecklist != null) {
        for (var i = 0; i < initialChecklist.length; i++) {
          final item = initialChecklist[i].trim();
          if (item.isEmpty) continue;
          await db.into(db.checklistItems).insert(
                ChecklistItemsCompanion.insert(
                  assignmentId: targetId,
                  title: item,
                  sortOrder: Value(i),
                ),
              );
        }
      }
      return targetId;
    });

    await _syncAssignmentReminder(assignmentId, leadMinutes: reminderLeadMinutes);
    return assignmentId;
  }

  Future<void> toggleAssignmentCompletion(
    int assignmentId,
    bool completed, {
    int reminderLeadMinutes = 30,
  }) async {
    await (db.update(db.assignments)..where((a) => a.id.equals(assignmentId)))
        .write(AssignmentsCompanion(isCompleted: Value(completed)));

    if (completed) {
      await notifications.cancelReminder(100000 + assignmentId);
      await (db.update(db.notificationsLog)
            ..where(
              (n) =>
                  n.entityType.equals('assignment') &
                  n.entityId.equals(assignmentId),
            ))
          .write(const NotificationsLogCompanion(isCancelled: Value(true), isRead: Value(true)));
    } else {
      await _syncAssignmentReminder(assignmentId, leadMinutes: reminderLeadMinutes);
    }
  }

  Future<void> extendAssignmentDeadline({
    required int assignmentId,
    required DateTime newDeadline,
    String? reason,
    int reminderLeadMinutes = 30,
  }) async {
    await db.transaction(() async {
      final row = await (db.select(db.assignments)
            ..where((a) => a.id.equals(assignmentId)))
          .getSingle();
      final prev = row.extendedDeadline ?? row.originalDeadline;
      await db.into(db.deadlineExtensions).insert(
            DeadlineExtensionsCompanion.insert(
              assignmentId: assignmentId,
              previousDeadline: prev,
              newDeadline: newDeadline.millisecondsSinceEpoch,
              reason: Value(reason?.trim().isEmpty == true ? null : reason?.trim()),
              extendedAt: DateTime.now().millisecondsSinceEpoch,
            ),
          );
      await (db.update(db.assignments)..where((a) => a.id.equals(assignmentId))).write(
        AssignmentsCompanion(
          extendedDeadline: Value(newDeadline.millisecondsSinceEpoch),
          extensionReason:
              Value(reason?.trim().isEmpty == true ? null : reason?.trim()),
        ),
      );
    });
    await _syncAssignmentReminder(assignmentId, leadMinutes: reminderLeadMinutes, isExtended: true);
  }

  Future<void> deleteAssignment(int assignmentId) async {
    await notifications.cancelReminder(100000 + assignmentId);
    await (db.delete(db.assignments)..where((a) => a.id.equals(assignmentId))).go();
  }

  Future<void> toggleChecklistItem(int itemId, bool done) async {
    await (db.update(db.checklistItems)..where((c) => c.id.equals(itemId)))
        .write(ChecklistItemsCompanion(isDone: Value(done)));
  }

  Future<void> addChecklistItem(int assignmentId, String title) async {
    if (title.trim().isEmpty) return;
    final existing = await (db.select(db.checklistItems)
          ..where((c) => c.assignmentId.equals(assignmentId)))
        .get();
    await db.into(db.checklistItems).insert(
          ChecklistItemsCompanion.insert(
            assignmentId: assignmentId,
            title: title.trim(),
            sortOrder: Value(existing.length),
          ),
        );
  }

  Future<void> deleteChecklistItem(int itemId) async {
    await (db.delete(db.checklistItems)..where((c) => c.id.equals(itemId))).go();
  }

  Future<void> _syncAssignmentReminder(
    int assignmentId, {
    required int leadMinutes,
    bool isExtended = false,
  }) async {
    final row = await (db.select(db.assignments)
          ..where((a) => a.id.equals(assignmentId)))
        .getSingleOrNull();
    if (row == null || row.isCompleted) return;
    final course = await (db.select(db.courses)
          ..where((c) => c.id.equals(row.courseId)))
        .getSingleOrNull();

    final due = DateTime.fromMillisecondsSinceEpoch(
      row.extendedDeadline ?? row.originalDeadline,
    );
    final triggerAt = due.subtract(Duration(minutes: leadMinutes));
    final title = isExtended ? 'تمدید مهلت: ${row.title}' : 'یادآور تمرین: ${row.title}';
    final body = course != null ? '${course.title} (${course.code})' : row.title;

    await notifications.cancelReminder(100000 + assignmentId);
    await notifications.scheduleReminder(
      id: 100000 + assignmentId,
      title: title,
      body: body,
      scheduledAt: triggerAt,
      payload: 'course:${row.courseId}',
    );
  }

  // -------------------- PROJECTS, PHASES & TASKS --------------------

  Stream<List<ProjectDetailModel>> watchProjects({
    int? semesterId,
    int? courseId,
  }) {
    return _watchTables(
      [db.projects, db.projectPhases, db.projectTasks, db.courses],
      () => _loadProjects(semesterId: semesterId, courseId: courseId),
    );
  }

  Future<List<ProjectDetailModel>> _loadProjects({
    int? semesterId,
    int? courseId,
  }) async {
    final coursesQuery = db.select(db.courses);
    if (semesterId != null) {
      coursesQuery.where((c) => c.semesterId.equals(semesterId));
    }
    if (courseId != null) {
      coursesQuery.where((c) => c.id.equals(courseId));
    }
    final courses = await coursesQuery.get();
    if (courses.isEmpty) return [];
    final courseMap = {for (final c in courses) c.id: c};

    final projects = await (db.select(db.projects)
          ..where((p) => p.courseId.isIn(courseMap.keys.toList())))
        .get();
    final phases = await (db.select(db.projectPhases)
          ..orderBy([(ph) => OrderingTerm(expression: ph.phaseNumber)]))
        .get();
    final tasks = await db.select(db.projectTasks).get();

    return projects.map((p) {
      final c = courseMap[p.courseId]!;
      final pPhases = phases.where((ph) => ph.projectId == p.id).map((ph) {
        final phTasks = tasks
            .where((t) => t.phaseId == ph.id)
            .map(
              (t) => ProjectTaskModel(
                id: t.id,
                phaseId: t.phaseId,
                title: t.title,
                isCompleted: t.isCompleted,
              ),
            )
            .toList();
        return ProjectPhaseModel(
          id: ph.id,
          projectId: ph.projectId,
          phaseNumber: ph.phaseNumber,
          title: ph.title,
          deadline: DateTime.fromMillisecondsSinceEpoch(ph.deadline),
          isCompleted: ph.isCompleted,
          tasks: phTasks,
        );
      }).toList();
      return ProjectDetailModel(
        id: p.id,
        courseId: c.id,
        courseTitle: c.title,
        courseColorHex: c.colorHex,
        title: p.title,
        description: p.description,
        createdAt: DateTime.fromMillisecondsSinceEpoch(p.createdAt),
        phases: pPhases,
      );
    }).toList();
  }

  Future<int> saveProject({
    int? id,
    required int courseId,
    required String title,
    String? description,
  }) async {
    if (id == null) {
      return db.into(db.projects).insert(
            ProjectsCompanion.insert(
              courseId: courseId,
              title: title.trim(),
              description: Value(
                description?.trim().isEmpty == true ? null : description?.trim(),
              ),
              createdAt: DateTime.now().millisecondsSinceEpoch,
            ),
          );
    }
    await (db.update(db.projects)..where((p) => p.id.equals(id))).write(
      ProjectsCompanion(
        courseId: Value(courseId),
        title: Value(title.trim()),
        description: Value(
          description?.trim().isEmpty == true ? null : description?.trim(),
        ),
      ),
    );
    return id;
  }

  Future<void> deleteProject(int projectId) async {
    await (db.delete(db.projects)..where((p) => p.id.equals(projectId))).go();
  }

  Future<int> saveProjectPhase({
    int? id,
    required int projectId,
    required int phaseNumber,
    required String title,
    required DateTime deadline,
  }) async {
    if (id == null) {
      return db.into(db.projectPhases).insert(
            ProjectPhasesCompanion.insert(
              projectId: projectId,
              phaseNumber: phaseNumber,
              title: title.trim(),
              deadline: deadline.millisecondsSinceEpoch,
            ),
          );
    }
    await (db.update(db.projectPhases)..where((ph) => ph.id.equals(id))).write(
      ProjectPhasesCompanion(
        phaseNumber: Value(phaseNumber),
        title: Value(title.trim()),
        deadline: Value(deadline.millisecondsSinceEpoch),
      ),
    );
    return id;
  }

  Future<void> togglePhaseCompletion(int phaseId, bool completed) async {
    await (db.update(db.projectPhases)..where((ph) => ph.id.equals(phaseId)))
        .write(ProjectPhasesCompanion(isCompleted: Value(completed)));
  }

  Future<void> deleteProjectPhase(int phaseId) async {
    await (db.delete(db.projectPhases)..where((ph) => ph.id.equals(phaseId))).go();
  }

  Future<void> addProjectTask(int phaseId, String title) async {
    if (title.trim().isEmpty) return;
    await db.into(db.projectTasks).insert(
          ProjectTasksCompanion.insert(
            phaseId: phaseId,
            title: title.trim(),
          ),
        );
  }

  Future<void> toggleProjectTask(int taskId, bool completed) async {
    await (db.update(db.projectTasks)..where((t) => t.id.equals(taskId)))
        .write(ProjectTasksCompanion(isCompleted: Value(completed)));
  }

  Future<void> deleteProjectTask(int taskId) async {
    await (db.delete(db.projectTasks)..where((t) => t.id.equals(taskId))).go();
  }

  // -------------------- EXAMS --------------------

  Stream<List<ExamDetailModel>> watchExams({
    int? semesterId,
    int? courseId,
  }) {
    return _watchTables(
      [db.exams, db.courses],
      () => _loadExams(semesterId: semesterId, courseId: courseId),
    );
  }

  Future<List<ExamDetailModel>> _loadExams({
    int? semesterId,
    int? courseId,
  }) async {
    final coursesQuery = db.select(db.courses);
    if (semesterId != null) {
      coursesQuery.where((c) => c.semesterId.equals(semesterId));
    }
    if (courseId != null) {
      coursesQuery.where((c) => c.id.equals(courseId));
    }
    final courses = await coursesQuery.get();
    if (courses.isEmpty) return [];
    final courseMap = {for (final c in courses) c.id: c};

    final exams = await (db.select(db.exams)
          ..where((e) => e.courseId.isIn(courseMap.keys.toList()))
          ..orderBy([(e) => OrderingTerm(expression: e.examDate)]))
        .get();

    return exams.map((e) {
      final c = courseMap[e.courseId]!;
      return ExamDetailModel(
        id: e.id,
        courseId: c.id,
        courseTitle: c.title,
        courseCode: c.code,
        courseColorHex: c.colorHex,
        title: e.title,
        examType: e.examType,
        examDate: DateTime.fromMillisecondsSinceEpoch(e.examDate),
        classroom: e.classroom,
        seatNumber: e.seatNumber,
        topics: e.topics,
        prepPercent: e.prepPercent,
      );
    }).toList();
  }

  Future<int> saveExam({
    int? id,
    required int courseId,
    String? title,
    required String examType,
    required DateTime examDate,
    required String classroom,
    String? seatNumber,
    String? topics,
    int prepPercent = 0,
    int reminderLeadMinutes = 60,
  }) async {
    final examId = id == null
        ? await db.into(db.exams).insert(
              ExamsCompanion.insert(
                courseId: courseId,
                title: Value(title?.trim().isEmpty == true ? null : title?.trim()),
                examType: examType,
                examDate: examDate.millisecondsSinceEpoch,
                classroom: classroom.trim(),
                seatNumber: Value(
                  seatNumber?.trim().isEmpty == true ? null : seatNumber?.trim(),
                ),
                topics: Value(
                  topics?.trim().isEmpty == true ? null : topics?.trim(),
                ),
                prepPercent: Value(prepPercent.clamp(0, 100)),
              ),
            )
        : await (() async {
            await (db.update(db.exams)..where((e) => e.id.equals(id))).write(
              ExamsCompanion(
                courseId: Value(courseId),
                title: Value(title?.trim().isEmpty == true ? null : title?.trim()),
                examType: Value(examType),
                examDate: Value(examDate.millisecondsSinceEpoch),
                classroom: Value(classroom.trim()),
                seatNumber: Value(
                  seatNumber?.trim().isEmpty == true ? null : seatNumber?.trim(),
                ),
                topics: Value(
                  topics?.trim().isEmpty == true ? null : topics?.trim(),
                ),
                prepPercent: Value(prepPercent.clamp(0, 100)),
              ),
            );
            return id;
          })();

    await notifications.cancelReminder(200000 + examId);
    await notifications.scheduleReminder(
      id: 200000 + examId,
      title: title ?? 'یادآور آزمون',
      body: classroom,
      scheduledAt: examDate.subtract(Duration(minutes: reminderLeadMinutes)),
      payload: 'course:$courseId',
    );
    return examId;
  }

  Future<void> updateExamPrepPercent(int examId, int prepPercent) async {
    await (db.update(db.exams)..where((e) => e.id.equals(examId))).write(
      ExamsCompanion(prepPercent: Value(prepPercent.clamp(0, 100))),
    );
  }

  Future<void> deleteExam(int examId) async {
    await notifications.cancelReminder(200000 + examId);
    await (db.delete(db.exams)..where((e) => e.id.equals(examId))).go();
  }

  // -------------------- EVENTS --------------------

  Stream<List<Event>> watchEvents() {
    return (db.select(db.events)
          ..orderBy([(e) => OrderingTerm(expression: e.eventDate)]))
        .watch();
  }

  Future<int> saveEvent({
    int? id,
    required String title,
    required String category,
    required DateTime eventDate,
    required String location,
    String? organizer,
    String? description,
    bool hasReminder = false,
    int reminderMinutes = 30,
  }) async {
    final eventId = id == null
        ? await db.into(db.events).insert(
              EventsCompanion.insert(
                title: title.trim(),
                category: category,
                eventDate: eventDate.millisecondsSinceEpoch,
                location: location.trim(),
                organizer: Value(
                  organizer?.trim().isEmpty == true ? null : organizer?.trim(),
                ),
                description: Value(
                  description?.trim().isEmpty == true ? null : description?.trim(),
                ),
                hasReminder: Value(hasReminder),
                reminderMinutes: Value(reminderMinutes),
              ),
            )
        : await (() async {
            await (db.update(db.events)..where((e) => e.id.equals(id))).write(
              EventsCompanion(
                title: Value(title.trim()),
                category: Value(category),
                eventDate: Value(eventDate.millisecondsSinceEpoch),
                location: Value(location.trim()),
                organizer: Value(
                  organizer?.trim().isEmpty == true ? null : organizer?.trim(),
                ),
                description: Value(
                  description?.trim().isEmpty == true ? null : description?.trim(),
                ),
                hasReminder: Value(hasReminder),
                reminderMinutes: Value(reminderMinutes),
              ),
            );
            return id;
          })();

    await notifications.cancelReminder(300000 + eventId);
    if (hasReminder) {
      await notifications.scheduleReminder(
        id: 300000 + eventId,
        title: title,
        body: location,
        scheduledAt: eventDate.subtract(Duration(minutes: reminderMinutes)),
        payload: 'event:$eventId',
      );
    }
    return eventId;
  }

  Future<void> toggleEventReminder(int eventId, bool enabled) async {
    final ev = await (db.select(db.events)..where((e) => e.id.equals(eventId)))
        .getSingleOrNull();
    if (ev == null) return;
    await (db.update(db.events)..where((e) => e.id.equals(eventId)))
        .write(EventsCompanion(hasReminder: Value(enabled)));
    await notifications.cancelReminder(300000 + eventId);
    if (enabled) {
      await notifications.scheduleReminder(
        id: 300000 + eventId,
        title: ev.title,
        body: ev.location,
        scheduledAt: DateTime.fromMillisecondsSinceEpoch(ev.eventDate)
            .subtract(Duration(minutes: ev.reminderMinutes)),
        payload: 'event:$eventId',
      );
    }
  }

  Future<void> deleteEvent(int eventId) async {
    await notifications.cancelReminder(300000 + eventId);
    await (db.delete(db.events)..where((e) => e.id.equals(eventId))).go();
  }

  // -------------------- NOTIFICATIONS CENTER --------------------

  Stream<List<NotificationsLogData>> watchNotifications() {
    return (db.select(db.notificationsLog)
          ..where((n) => n.isCancelled.equals(false))
          ..orderBy([(n) => OrderingTerm(expression: n.scheduledAt, mode: OrderingMode.desc)]))
        .watch();
  }

  Future<void> addNotificationEntry({
    required String entityType,
    int? entityId,
    int? courseId,
    required String title,
    required String body,
  }) async {
    await db.into(db.notificationsLog).insert(
          NotificationsLogCompanion.insert(
            entityType: entityType,
            entityId: Value(entityId),
            courseId: Value(courseId),
            title: title,
            body: body,
            scheduledAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> markNotificationRead(int id, {bool read = true}) async {
    await (db.update(db.notificationsLog)..where((n) => n.id.equals(id)))
        .write(NotificationsLogCompanion(isRead: Value(read)));
  }

  Future<void> markAllNotificationsRead() async {
    await db.update(db.notificationsLog).write(
          const NotificationsLogCompanion(isRead: Value(true)),
        );
  }

  Future<void> clearReadNotifications() async {
    await (db.delete(db.notificationsLog)..where((n) => n.isRead.equals(true))).go();
  }

  // -------------------- GLOBAL SEARCH --------------------

  Future<List<SearchHit>> searchAll(
    String query, {
    int? activeSemesterId,
  }) async {
    final norm = PersianUtils.normalizeSearch(query);
    if (norm.isEmpty) return [];

    final allCourses = await db.select(db.courses).get();
    final filteredCourses = activeSemesterId == null
        ? allCourses
        : allCourses.where((c) => c.semesterId == activeSemesterId).toList();
    final courseMap = {for (final c in filteredCourses) c.id: c};

    final hits = <SearchHit>[];

    for (final c in filteredCourses) {
      if (PersianUtils.normalizeSearch('${c.title} ${c.code} ${c.instructor}')
          .contains(norm)) {
        hits.add(
          SearchHit(
            category: SearchCategory.courses,
            id: c.id,
            title: c.title,
            subtitle: '${c.code} • ${c.instructor}',
            colorHex: c.colorHex,
            courseId: c.id,
          ),
        );
      }
    }

    final assignments = await db.select(db.assignments).get();
    for (final a in assignments) {
      final c = courseMap[a.courseId];
      if (c == null) continue;
      if (PersianUtils.normalizeSearch('${a.title} ${a.description ?? ''} ${c.title}')
          .contains(norm)) {
        hits.add(
          SearchHit(
            category: SearchCategory.assignments,
            id: a.id,
            title: a.title,
            subtitle: c.title,
            colorHex: c.colorHex,
            courseId: c.id,
            date: DateTime.fromMillisecondsSinceEpoch(
              a.extendedDeadline ?? a.originalDeadline,
            ),
          ),
        );
      }
    }

    final projects = await db.select(db.projects).get();
    for (final p in projects) {
      final c = courseMap[p.courseId];
      if (c == null) continue;
      if (PersianUtils.normalizeSearch('${p.title} ${p.description ?? ''} ${c.title}')
          .contains(norm)) {
        hits.add(
          SearchHit(
            category: SearchCategory.projects,
            id: p.id,
            title: p.title,
            subtitle: c.title,
            colorHex: c.colorHex,
            courseId: c.id,
          ),
        );
      }
    }

    final exams = await db.select(db.exams).get();
    for (final e in exams) {
      final c = courseMap[e.courseId];
      if (c == null) continue;
      if (PersianUtils.normalizeSearch('${e.title ?? ''} ${e.topics ?? ''} ${e.classroom} ${c.title}')
          .contains(norm)) {
        hits.add(
          SearchHit(
            category: SearchCategory.exams,
            id: e.id,
            title: e.title ?? '${c.title} (${e.examType})',
            subtitle: '${c.title} • ${e.classroom}',
            colorHex: c.colorHex,
            courseId: c.id,
            date: DateTime.fromMillisecondsSinceEpoch(e.examDate),
          ),
        );
      }
    }

    final events = await db.select(db.events).get();
    for (final ev in events) {
      if (PersianUtils.normalizeSearch('${ev.title} ${ev.location} ${ev.organizer ?? ''} ${ev.category}')
          .contains(norm)) {
        hits.add(
          SearchHit(
            category: SearchCategory.events,
            id: ev.id,
            title: ev.title,
            subtitle: ev.location,
            colorHex: '#0D9488',
            date: DateTime.fromMillisecondsSinceEpoch(ev.eventDate),
          ),
        );
      }
    }

    return hits;
  }

  // -------------------- STORAGE METRICS & CLEANUP --------------------

  Future<DatabaseMetrics> getMetrics({String? dbPath}) async {
    var fileSize = 0;
    if (!kIsWeb && dbPath != null) {
      final f = File(dbPath);
      if (await f.exists()) {
        fileSize = await f.length();
      }
    }

    final semesters = await db.select(db.semesters).get();
    final courses = await db.select(db.courses).get();
    final sessions = await db.select(db.timetableSessions).get();
    final assignments = await db.select(db.assignments).get();
    final projects = await db.select(db.projects).get();
    final exams = await db.select(db.exams).get();
    final events = await db.select(db.events).get();
    final notifs = await db.select(db.notificationsLog).get();

    return DatabaseMetrics(
      fileSizeBytes: fileSize,
      semestersCount: semesters.length,
      coursesCount: courses.length,
      sessionsCount: sessions.length,
      assignmentsCount: assignments.length,
      projectsCount: projects.length,
      examsCount: exams.length,
      eventsCount: events.length,
      notificationsCount: notifs.length,
    );
  }

  Future<void> clearAllData() async {
    await db.transaction(() async {
      await db.delete(db.notificationsLog).go();
      await db.delete(db.events).go();
      await db.delete(db.exams).go();
      await db.delete(db.projectTasks).go();
      await db.delete(db.projectPhases).go();
      await db.delete(db.projects).go();
      await db.delete(db.deadlineExtensions).go();
      await db.delete(db.checklistItems).go();
      await db.delete(db.assignments).go();
      await db.delete(db.timetableSessions).go();
      await db.delete(db.courses).go();
      await db.delete(db.semesters).go();
    });
  }
}
