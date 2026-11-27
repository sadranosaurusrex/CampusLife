import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/app_database.dart';

/// Implements verbatim DATABASE_SCHEMA.md §3 JSON Backup & Validated Restore.
class BackupService {
  BackupService(this.db);

  final AppDatabase db;

  Future<String> exportToJsonString() async {
    final semesters = await db.select(db.semesters).get();
    final courses = await db.select(db.courses).get();
    final sessions = await db.select(db.timetableSessions).get();
    final assignments = await db.select(db.assignments).get();
    final checklists = await db.select(db.checklistItems).get();
    final extensions = await db.select(db.deadlineExtensions).get();
    final projects = await db.select(db.projects).get();
    final phases = await db.select(db.projectPhases).get();
    final tasks = await db.select(db.projectTasks).get();
    final exams = await db.select(db.exams).get();
    final events = await db.select(db.events).get();

    final payload = <String, dynamic>{
      'app': 'CampusLife',
      'schema_version': db.schemaVersion,
      'exported_at': DateTime.now().millisecondsSinceEpoch,
      'semesters': semesters
          .map((s) => {
                'id': s.id,
                'title': s.title,
                'start_date': s.startDate,
                'end_date': s.endDate,
                'is_archived': s.isArchived,
                'gpa': s.gpa,
                'total_credits': s.totalCredits,
                'created_at': s.createdAt,
              })
          .toList(),
      'courses': courses
          .map((c) => {
                'id': c.id,
                'semester_id': c.semesterId,
                'title': c.title,
                'code': c.code,
                'instructor': c.instructor,
                'credits': c.credits,
                'color_hex': c.colorHex,
                'default_room': c.defaultRoom,
                'grade': c.grade,
                'created_at': c.createdAt,
              })
          .toList(),
      'timetable_sessions': sessions
          .map((s) => {
                'id': s.id,
                'course_id': s.courseId,
                'day_of_week': s.dayOfWeek,
                'start_time': s.startTime,
                'end_time': s.endTime,
                'classroom': s.classroom,
                'repeat_weekly': s.repeatWeekly,
              })
          .toList(),
      'assignments': assignments.map((a) {
        final items = checklists
            .where((ci) => ci.assignmentId == a.id)
            .map((ci) => {
                  'id': ci.id,
                  'assignment_id': ci.assignmentId,
                  'title': ci.title,
                  'is_done': ci.isDone,
                  'sort_order': ci.sortOrder,
                })
            .toList();
        final extHistory = extensions
            .where((ex) => ex.assignmentId == a.id)
            .map((ex) => {
                  'id': ex.id,
                  'assignment_id': ex.assignmentId,
                  'previous_deadline': ex.previousDeadline,
                  'new_deadline': ex.newDeadline,
                  'reason': ex.reason,
                  'extended_at': ex.extendedAt,
                })
            .toList();
        return {
          'id': a.id,
          'course_id': a.courseId,
          'title': a.title,
          'description': a.description,
          'original_deadline': a.originalDeadline,
          'extended_deadline': a.extendedDeadline,
          'extension_reason': a.extensionReason,
          'is_completed': a.isCompleted,
          'created_at': a.createdAt,
          'checklist_items': items,
          'deadline_extensions': extHistory,
        };
      }).toList(),
      'projects': projects.map((pr) {
        final prPhases = phases.where((ph) => ph.projectId == pr.id).map((ph) {
          final phTasks = tasks
              .where((t) => t.phaseId == ph.id)
              .map((t) => {
                    'id': t.id,
                    'phase_id': t.phaseId,
                    'title': t.title,
                    'is_completed': t.isCompleted,
                  })
              .toList();
          return {
            'id': ph.id,
            'project_id': ph.projectId,
            'phase_number': ph.phaseNumber,
            'title': ph.title,
            'deadline': ph.deadline,
            'is_completed': ph.isCompleted,
            'tasks': phTasks,
          };
        }).toList();
        return {
          'id': pr.id,
          'course_id': pr.courseId,
          'title': pr.title,
          'description': pr.description,
          'created_at': pr.createdAt,
          'phases': prPhases,
        };
      }).toList(),
      'exams': exams
          .map((e) => {
                'id': e.id,
                'course_id': e.courseId,
                'title': e.title,
                'exam_type': e.examType,
                'exam_date': e.examDate,
                'classroom': e.classroom,
                'seat_number': e.seatNumber,
                'topics': e.topics,
                'prep_percent': e.prepPercent,
              })
          .toList(),
      'events': events
          .map((ev) => {
                'id': ev.id,
                'title': ev.title,
                'category': ev.category,
                'event_date': ev.eventDate,
                'location': ev.location,
                'organizer': ev.organizer,
                'description': ev.description,
                'has_reminder': ev.hasReminder,
                'reminder_minutes': ev.reminderMinutes,
              })
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Validates structure strictly before clearing/restoring inside an atomic SQLite transaction.
  Future<void> restoreFromJsonString(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid JSON backup root object.');
    }
    if (decoded['app'] != 'CampusLife') {
      throw const FormatException('Backup file does not belong to CampusLife.');
    }
    final schemaVersion = decoded['schema_version'];
    if (schemaVersion is! int || schemaVersion < 1) {
      throw const FormatException('Unsupported backup schema version.');
    }

    final semestersJson = (decoded['semesters'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final coursesJson = (decoded['courses'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final sessionsJson = (decoded['timetable_sessions'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final assignmentsJson = (decoded['assignments'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final projectsJson = (decoded['projects'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final examsJson = (decoded['exams'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final eventsJson = (decoded['events'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    await db.transaction(() async {
      await db.delete(db.deadlineExtensions).go();
      await db.delete(db.checklistItems).go();
      await db.delete(db.assignments).go();
      await db.delete(db.projectTasks).go();
      await db.delete(db.projectPhases).go();
      await db.delete(db.projects).go();
      await db.delete(db.exams).go();
      await db.delete(db.timetableSessions).go();
      await db.delete(db.courses).go();
      await db.delete(db.semesters).go();
      await db.delete(db.events).go();

      final semIdMap = <int, int>{};
      for (final s in semestersJson) {
        final newId = await db.into(db.semesters).insert(
              SemestersCompanion.insert(
                title: s['title'] as String,
                startDate: (s['start_date'] as num).toInt(),
                endDate: (s['end_date'] as num).toInt(),
                isArchived: Value((s['is_archived'] as bool?) ?? false),
                gpa: Value((s['gpa'] as num?)?.toDouble()),
                totalCredits: Value((s['total_credits'] as num?)?.toInt() ?? 0),
                createdAt: (s['created_at'] as num?)?.toInt() ??
                    DateTime.now().millisecondsSinceEpoch,
              ),
            );
        if (s['id'] is int) {
          semIdMap[s['id'] as int] = newId;
        }
      }

      final courseIdMap = <int, int>{};
      for (final c in coursesJson) {
        final mappedSem = semIdMap[(c['semester_id'] as num).toInt()];
        if (mappedSem == null) continue;
        final newId = await db.into(db.courses).insert(
              CoursesCompanion.insert(
                semesterId: mappedSem,
                title: c['title'] as String,
                code: c['code'] as String,
                instructor: c['instructor'] as String,
                credits: Value((c['credits'] as num?)?.toInt() ?? 3),
                colorHex: c['color_hex'] as String,
                defaultRoom: Value(c['default_room'] as String?),
                grade: Value((c['grade'] as num?)?.toDouble()),
                createdAt: (c['created_at'] as num?)?.toInt() ??
                    DateTime.now().millisecondsSinceEpoch,
              ),
            );
        if (c['id'] is int) {
          courseIdMap[c['id'] as int] = newId;
        }
      }

      for (final s in sessionsJson) {
        final mappedCourse = courseIdMap[(s['course_id'] as num).toInt()];
        if (mappedCourse == null) continue;
        await db.into(db.timetableSessions).insert(
              TimetableSessionsCompanion.insert(
                courseId: mappedCourse,
                dayOfWeek: (s['day_of_week'] as num).toInt(),
                startTime: s['start_time'] as String,
                endTime: s['end_time'] as String,
                classroom: s['classroom'] as String,
                repeatWeekly: Value((s['repeat_weekly'] as bool?) ?? true),
              ),
            );
      }

      for (final a in assignmentsJson) {
        final mappedCourse = courseIdMap[(a['course_id'] as num).toInt()];
        if (mappedCourse == null) continue;
        final assignmentId = await db.into(db.assignments).insert(
              AssignmentsCompanion.insert(
                courseId: mappedCourse,
                title: a['title'] as String,
                description: Value(a['description'] as String?),
                originalDeadline: (a['original_deadline'] as num).toInt(),
                extendedDeadline: Value((a['extended_deadline'] as num?)?.toInt()),
                extensionReason: Value(a['extension_reason'] as String?),
                isCompleted: Value((a['is_completed'] as bool?) ?? false),
                createdAt: (a['created_at'] as num?)?.toInt() ??
                    DateTime.now().millisecondsSinceEpoch,
              ),
            );
        final items = (a['checklist_items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        for (final ci in items) {
          await db.into(db.checklistItems).insert(
                ChecklistItemsCompanion.insert(
                  assignmentId: assignmentId,
                  title: ci['title'] as String,
                  isDone: Value((ci['is_done'] as bool?) ?? false),
                  sortOrder: Value((ci['sort_order'] as num?)?.toInt() ?? 0),
                ),
              );
        }
        final exts = (a['deadline_extensions'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        for (final ex in exts) {
          await db.into(db.deadlineExtensions).insert(
                DeadlineExtensionsCompanion.insert(
                  assignmentId: assignmentId,
                  previousDeadline: (ex['previous_deadline'] as num).toInt(),
                  newDeadline: (ex['new_deadline'] as num).toInt(),
                  reason: Value(ex['reason'] as String?),
                  extendedAt: (ex['extended_at'] as num).toInt(),
                ),
              );
        }
      }

      for (final pr in projectsJson) {
        final mappedCourse = courseIdMap[(pr['course_id'] as num).toInt()];
        if (mappedCourse == null) continue;
        final projectId = await db.into(db.projects).insert(
              ProjectsCompanion.insert(
                courseId: mappedCourse,
                title: pr['title'] as String,
                description: Value(pr['description'] as String?),
                createdAt: (pr['created_at'] as num?)?.toInt() ??
                    DateTime.now().millisecondsSinceEpoch,
              ),
            );
        final phases = (pr['phases'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        for (final ph in phases) {
          final phaseId = await db.into(db.projectPhases).insert(
                ProjectPhasesCompanion.insert(
                  projectId: projectId,
                  phaseNumber: (ph['phase_number'] as num).toInt(),
                  title: ph['title'] as String,
                  deadline: (ph['deadline'] as num).toInt(),
                  isCompleted: Value((ph['is_completed'] as bool?) ?? false),
                ),
              );
          final tasks = (ph['tasks'] as List?)?.cast<Map<String, dynamic>>() ?? [];
          for (final t in tasks) {
            await db.into(db.projectTasks).insert(
                  ProjectTasksCompanion.insert(
                    phaseId: phaseId,
                    title: t['title'] as String,
                    isCompleted: Value((t['is_completed'] as bool?) ?? false),
                  ),
                );
          }
        }
      }

      for (final e in examsJson) {
        final mappedCourse = courseIdMap[(e['course_id'] as num).toInt()];
        if (mappedCourse == null) continue;
        await db.into(db.exams).insert(
              ExamsCompanion.insert(
                courseId: mappedCourse,
                title: Value(e['title'] as String?),
                examType: e['exam_type'] as String,
                examDate: (e['exam_date'] as num).toInt(),
                classroom: e['classroom'] as String,
                seatNumber: Value(e['seat_number'] as String?),
                topics: Value(e['topics'] as String?),
                prepPercent: Value((e['prep_percent'] as num?)?.toInt() ?? 0),
              ),
            );
      }

      for (final ev in eventsJson) {
        await db.into(db.events).insert(
              EventsCompanion.insert(
                title: ev['title'] as String,
                category: ev['category'] as String,
                eventDate: (ev['event_date'] as num).toInt(),
                location: ev['location'] as String,
                organizer: Value(ev['organizer'] as String?),
                description: Value(ev['description'] as String?),
                hasReminder: Value((ev['has_reminder'] as bool?) ?? false),
                reminderMinutes: Value((ev['reminder_minutes'] as num?)?.toInt() ?? 30),
              ),
            );
      }
    });
  }

  /// Writes backup JSON locally and launches platform share/save dialog.
  Future<String?> exportAndShareFile() async {
    final jsonText = await exportToJsonString();
    final bytes = Uint8List.fromList(utf8.encode(jsonText));
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final fileName = 'campuslife_backup_$stamp.json';

    if (kIsWeb) {
      return jsonText;
    }

    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(p.join(dir.path, fileName));
    await outFile.writeAsString(jsonText);

    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(outFile.path, mimeType: 'application/json')],
          text: 'CampusLife Backup',
        ),
      );
    } catch (_) {
      // Fallback to native save dialog on desktop
      await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'application/json',
      );
    }
    return outFile.path;
  }

  /// Opens file picker for `.json`, parses & restores inside transaction.
  Future<bool> pickAndRestoreJson() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return false;

    final content = await file.xFile.readAsString();
    await restoreFromJsonString(content);
    return true;
  }
}
