import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_life/core/l10n/app_strings.dart';
import 'package:campus_life/core/utils/date_formatter.dart';
import 'package:campus_life/core/utils/persian_utils.dart';
import 'package:campus_life/core/utils/schedule_conflict.dart';
import 'package:campus_life/core/utils/status_evaluator.dart';
import 'package:campus_life/data/database/app_database.dart';
import 'package:campus_life/data/database/seed_data.dart';
import 'package:campus_life/data/repositories/academic_repository.dart';
import 'package:campus_life/data/services/backup_service.dart';
import 'package:campus_life/data/services/notification_service.dart';

void main() {
  group('Domain Utilities', () {
    test('StatusEvaluator evaluates completion before deadline', () {
      final past = DateTime(2025, 1, 1);
      final now = DateTime(2026, 6, 1);

      expect(
        StatusEvaluator.computeAssignmentStatus(
          isCompleted: true,
          originalDeadline: past,
          now: now,
        ),
        AcademicTaskStatus.completed,
      );

      expect(
        StatusEvaluator.computeAssignmentStatus(
          isCompleted: false,
          originalDeadline: past,
          now: now,
        ),
        AcademicTaskStatus.overdue,
      );

      expect(
        StatusEvaluator.computeAssignmentStatus(
          isCompleted: false,
          originalDeadline: past,
          extendedDeadline: DateTime(2026, 7, 1),
          now: now,
        ),
        AcademicTaskStatus.extended,
      );

      expect(
        StatusEvaluator.computeAssignmentStatus(
          isCompleted: false,
          originalDeadline: DateTime(2026, 7, 1),
          checklistDoneCount: 1,
          checklistTotalCount: 3,
          now: now,
        ),
        AcademicTaskStatus.inProgress,
      );

      expect(
        StatusEvaluator.computeAssignmentStatus(
          isCompleted: false,
          originalDeadline: DateTime(2026, 7, 1),
          checklistDoneCount: 0,
          checklistTotalCount: 3,
          now: now,
        ),
        AcademicTaskStatus.notStarted,
      );
    });

    test('ScheduleConflictUtils detects overlapping intervals accurately', () {
      expect(
        ScheduleConflictUtils.intervalsOverlap(
          startA: '08:30',
          endA: '10:00',
          startB: '10:00',
          endB: '11:30',
        ),
        isFalse,
      );
      expect(
        ScheduleConflictUtils.intervalsOverlap(
          startA: '08:30',
          endA: '10:30',
          startB: '10:00',
          endB: '11:30',
        ),
        isTrue,
      );

      final conflicts = ScheduleConflictUtils.findConflictingIds([
        (id: 1, dayOfWeek: DateTime.saturday, startTime: '08:30', endTime: '10:00'),
        (id: 2, dayOfWeek: DateTime.saturday, startTime: '09:30', endTime: '11:00'),
        (id: 3, dayOfWeek: DateTime.sunday, startTime: '09:30', endTime: '11:00'),
      ]);
      expect(conflicts, {1, 2});
    });

    test('PersianUtils and DateFormatter handle numerals and Jalali conversion', () {
      expect(PersianUtils.toPersianDigits('204'), '۲۰۴');
      expect(PersianUtils.toEnglishDigits('۴۰۳۱۰'), '40310');
      expect(PersianUtils.normalizeSearch('كلاس يكم'), 'کلاس یکم');

      final date = DateTime(2026, 3, 21); // 1 Farvardin 1405
      final formatted = DateFormatter.formatDate(
        date,
        useJalali: true,
        isPersian: true,
      );
      expect(formatted, contains('فروردین'));
      expect(formatted, contains('۱۴۰۵'));
    });
  });

  group('Drift SQLite Repository & BackupService', () {
    late AppDatabase db;
    late AcademicRepository repo;
    late BackupService backup;

    setUp(() async {
      db = AppDatabase.connect(NativeDatabase.memory());
      repo = AcademicRepository(db, LocalNotificationService());
      backup = BackupService(db);
      await seedCampusDatabase(db, isPersian: true);
    });

    tearDown(() async {
      await db.close();
    });

    test('Seed populates active and archived semesters with realistic courses', () async {
      final semesters = await repo.watchAllSemesters().first;
      expect(semesters.length, 2);
      final active = semesters.firstWhere((s) => !s.isArchived);
      final courses = await repo.getCoursesOnce(active.id);
      expect(courses.length, 4);
    });

    test('Deadline extension records history and updates assignment status', () async {
      final active = (await repo.watchActiveSemester().first)!;
      final assignments = await repo.watchAssignments(semesterId: active.id).first;
      final target = assignments.firstWhere((a) => !a.isCompleted);

      final newDue = target.effectiveDeadline.add(const Duration(days: 5));
      await repo.extendAssignmentDeadline(
        assignmentId: target.id,
        newDeadline: newDue,
        reason: 'Lab server downtime',
      );

      final updated = (await repo.watchAssignments(semesterId: active.id).first)
          .firstWhere((a) => a.id == target.id);
      expect(updated.extendedDeadline, isNotNull);
      expect(updated.extensions.length, greaterThanOrEqualTo(1));
      expect(updated.statusAt(DateTime.now()), AcademicTaskStatus.extended);
    });

    test('Archiving semester prevents unfinished carryover to new semester', () async {
      final oldActive = (await repo.watchActiveSemester().first)!;
      await repo.archiveSemester(oldActive.id, gpa: 18.4);

      final newSemId = await repo.createSemester(
        title: 'نیم‌سال جدید',
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 120)),
      );
      final newCourses = await repo.getCoursesOnce(newSemId);
      final newAssignments = await repo.watchAssignments(semesterId: newSemId).first;
      expect(newCourses, isEmpty);
      expect(newAssignments, isEmpty);
    });

    test('JSON export and restore round-trips intact and validates schema', () async {
      final exported = await backup.exportToJsonString();
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect(decoded['app'], 'CampusLife');
      expect(decoded['schema_version'], 1);
      expect((decoded['courses'] as List).length, 7);

      await repo.clearAllData();
      expect((await repo.watchAllSemesters().first), isEmpty);

      await backup.restoreFromJsonString(exported);
      expect((await repo.watchAllSemesters().first).length, 2);

      await expectLater(
        backup.restoreFromJsonString('{"app":"OtherApp","schema_version":1}'),
        throwsFormatException,
      );
    });
  });
}
