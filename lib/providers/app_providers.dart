import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/l10n/app_strings.dart';
import '../data/database/app_database.dart';
import '../data/database/seed_data.dart';
import '../data/models/academic_models.dart';
import '../data/models/app_preferences.dart';
import '../data/repositories/academic_repository.dart';
import '../data/services/backup_service.dart';
import '../data/services/notification_service.dart';
import '../data/services/security_service.dart';

/// Core dependency providers (overrideable cleanly in unit & widget tests).
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final notificationServiceProvider = Provider<LocalNotificationService>((ref) {
  return LocalNotificationService();
});

final securityServiceProvider = Provider<SecurityService>((ref) {
  return SecurityService();
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(appDatabaseProvider));
});

final repositoryProvider = Provider<AcademicRepository>((ref) {
  return AcademicRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(notificationServiceProvider),
  );
});

/// Mutable user preferences & security state controller.
class SettingsNotifier extends Notifier<AppSettingsState> {
  late AppPreferencesRepository _repo;

  @override
  AppSettingsState build() {
    _repo = AppPreferencesRepository(ref.watch(sharedPreferencesProvider));
    return _repo.load();
  }

  Future<void> _persist(AppSettingsState next) async {
    state = next;
    await _repo.saveSettings(next);
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _persist(state.copyWith(themeMode: mode));

  Future<void> setLanguage(String code, {bool? useJalali}) {
    final isFa = code == 'fa';
    return _persist(
      state.copyWith(
        languageCode: code,
        useJalaliCalendar: useJalali ?? isFa,
        weekStartDay: isFa ? DateTime.saturday : DateTime.monday,
      ),
    );
  }

  Future<void> setUseJalali(bool value) =>
      _persist(state.copyWith(useJalaliCalendar: value));

  Future<void> setWeekStartDay(int day) =>
      _persist(state.copyWith(weekStartDay: day));

  Future<void> setReminderLeadMinutes(int minutes) =>
      _persist(state.copyWith(defaultReminderMinutes: minutes));

  Future<void> updateProfile(StudentProfileData profile) =>
      _persist(state.copyWith(profile: profile));

  Future<void> enablePin(String pin) => _persist(
        state.copyWith(
          pinEnabled: true,
          pinCode: pin,
          isLocked: false,
        ),
      );

  Future<void> disablePin() => _persist(
        state.copyWith(
          pinEnabled: false,
          pinCode: '',
          biometricEnabled: false,
          isLocked: false,
        ),
      );

  Future<void> setBiometricEnabled(bool enabled) =>
      _persist(state.copyWith(biometricEnabled: enabled));

  bool verifyAndUnlockPin(String attempt) {
    if (attempt == state.pinCode) {
      state = state.copyWith(isLocked: false);
      return true;
    }
    return false;
  }

  void unlockFromBiometric() {
    state = state.copyWith(isLocked: false);
  }

  void lockAppIfEnabled() {
    if (state.pinEnabled) {
      state = state.copyWith(isLocked: true);
    }
  }

  Future<void> completeOnboarding({required bool withSampleData}) async {
    final db = ref.read(appDatabaseProvider);
    if (withSampleData) {
      await seedCampusDatabase(db, isPersian: state.isPersian);
    } else {
      final semesters = await db.select(db.semesters).get();
      if (semesters.isEmpty) {
        final now = DateTime.now();
        await ref.read(repositoryProvider).createSemester(
              title: state.isPersian ? 'نیم‌سال اول ۱۴۰۵-۱۴۰۶' : 'Fall 2026 Semester',
              startDate: now.subtract(const Duration(days: 15)),
              endDate: now.add(const Duration(days: 105)),
              archivePreviousActive: false,
            );
      }
    }
    await _persist(state.copyWith(onboardingCompleted: true));
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettingsState>(SettingsNotifier.new);

/// Convenience derived providers mirroring Figcraft Page 9 names.
final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(settingsProvider.select((s) => s.themeMode));
});

final localeProvider = Provider<Locale>((ref) {
  final code = ref.watch(settingsProvider.select((s) => s.languageCode));
  return Locale(code);
});

/// Active Bottom Navigation tab index (0=Home, 1=Timetable, 2=Courses, 3=Calendar, 4=Profile).
class MainTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void setTab(int idx) => state = idx;
}

final mainTabProvider = NotifierProvider<MainTabNotifier, int>(MainTabNotifier.new);

/// All semesters (active + archived).
final allSemestersProvider = StreamProvider<List<Semester>>((ref) {
  return ref.watch(repositoryProvider).watchAllSemesters();
});

/// Currently active (unarchived) semester.
final activeSemesterProvider = StreamProvider<Semester?>((ref) {
  return ref.watch(repositoryProvider).watchActiveSemester();
});

/// Courses list for the active semester.
final coursesListProvider = StreamProvider<List<CourseSummary>>((ref) {
  final semAsync = ref.watch(activeSemesterProvider);
  final sem = semAsync.value;
  if (sem == null) return Stream.value([]);
  final isFa = ref.watch(settingsProvider.select((s) => s.isPersian));
  return ref
      .watch(repositoryProvider)
      .watchCoursesBySemester(sem.id, isPersian: isFa);
});

/// Weekly timetable sessions (with conflict detection) for active semester.
final weeklyTimetableProvider = StreamProvider<List<TimetableSessionDetail>>((ref) {
  final sem = ref.watch(activeSemesterProvider).value;
  if (sem == null) return Stream.value([]);
  return ref.watch(repositoryProvider).watchTimetableForSemester(sem.id);
});

/// Assignments across active semester.
final semesterAssignmentsProvider = StreamProvider<List<AssignmentDetailModel>>((ref) {
  final sem = ref.watch(activeSemesterProvider).value;
  if (sem == null) return Stream.value([]);
  return ref.watch(repositoryProvider).watchAssignments(semesterId: sem.id);
});

/// Urgent / uncompleted assignments sorted nearest or overdue first.
final urgentTasksProvider = Provider<AsyncValue<List<AssignmentDetailModel>>>((ref) {
  return ref.watch(semesterAssignmentsProvider).whenData(
        (list) => list.where((a) => !a.isCompleted).toList(),
      );
});

/// Projects across active semester.
final semesterProjectsProvider = StreamProvider<List<ProjectDetailModel>>((ref) {
  final sem = ref.watch(activeSemesterProvider).value;
  if (sem == null) return Stream.value([]);
  return ref.watch(repositoryProvider).watchProjects(semesterId: sem.id);
});

/// Exams across active semester.
final semesterExamsProvider = StreamProvider<List<ExamDetailModel>>((ref) {
  final sem = ref.watch(activeSemesterProvider).value;
  if (sem == null) return Stream.value([]);
  return ref.watch(repositoryProvider).watchExams(semesterId: sem.id);
});

/// Campus events (semester-independent).
final eventsListProvider = StreamProvider<List<Event>>((ref) {
  return ref.watch(repositoryProvider).watchEvents();
});

/// Notification center feed.
final notificationsListProvider = StreamProvider<List<NotificationsLogData>>((ref) {
  return ref.watch(repositoryProvider).watchNotifications();
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsListProvider).value ?? [];
  return items.where((n) => !n.isRead).length;
});

/// Course-scoped family streams (supports both active & archived courses!).
final courseAssignmentsProvider =
    StreamProvider.family<List<AssignmentDetailModel>, int>((ref, courseId) {
  return ref.watch(repositoryProvider).watchAssignments(courseId: courseId);
});

final courseProjectsProvider =
    StreamProvider.family<List<ProjectDetailModel>, int>((ref, courseId) {
  return ref.watch(repositoryProvider).watchProjects(courseId: courseId);
});

final courseExamsProvider =
    StreamProvider.family<List<ExamDetailModel>, int>((ref, courseId) {
  return ref.watch(repositoryProvider).watchExams(courseId: courseId);
});

final courseByIdProvider =
    StreamProvider.family<Course?, int>((ref, courseId) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.courses)..where((c) => c.id.equals(courseId)))
      .watchSingleOrNull();
});

final courseSessionsProvider =
    StreamProvider.family<List<TimetableSession>, int>((ref, courseId) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.timetableSessions)
        ..where((s) => s.courseId.equals(courseId)))
      .watch();
});

/// Unified calendar feed aggregating assignments, project phases, exams & events.
final calendarActivitiesProvider = Provider<List<CalendarActivityItem>>((ref) {
  final assignments = ref.watch(semesterAssignmentsProvider).value ?? [];
  final projects = ref.watch(semesterProjectsProvider).value ?? [];
  final exams = ref.watch(semesterExamsProvider).value ?? [];
  final events = ref.watch(eventsListProvider).value ?? [];
  final now = DateTime.now();

  final items = <CalendarActivityItem>[
    for (final a in assignments)
      CalendarActivityItem(
        kind: CalendarActivityKind.assignment,
        id: a.id,
        title: a.title,
        subtitle: a.courseTitle,
        date: a.effectiveDeadline,
        colorHex: a.courseColorHex,
        courseId: a.courseId,
        status: a.statusAt(now),
      ),
    for (final pr in projects)
      for (final ph in pr.phases)
        CalendarActivityItem(
          kind: CalendarActivityKind.projectPhase,
          id: ph.id,
          title: '${pr.title}: ${ph.title}',
          subtitle: pr.courseTitle,
          date: ph.deadline,
          colorHex: pr.courseColorHex,
          courseId: pr.courseId,
          status: ph.isCompleted
              ? AcademicTaskStatus.completed
              : (ph.deadline.isBefore(now)
                  ? AcademicTaskStatus.overdue
                  : AcademicTaskStatus.inProgress),
        ),
    for (final ex in exams)
      CalendarActivityItem(
        kind: CalendarActivityKind.exam,
        id: ex.id,
        title: ex.title ?? ex.courseTitle,
        subtitle: '${ex.courseTitle} • ${ex.classroom}',
        date: ex.examDate,
        colorHex: ex.courseColorHex,
        courseId: ex.courseId,
      ),
    for (final ev in events)
      CalendarActivityItem(
        kind: CalendarActivityKind.event,
        id: ev.id,
        title: ev.title,
        subtitle: ev.location,
        date: DateTime.fromMillisecondsSinceEpoch(ev.eventDate),
        colorHex: '#0D9488',
      ),
  ]..sort((a, b) => a.date.compareTo(b.date));

  return items;
});

final dbPathProvider = Provider<String?>((ref) => null);

/// Computes database storage metrics for Data Management screen (`SCR_09`).
final databaseMetricsProvider = FutureProvider<DatabaseMetrics>((ref) async {
  ref.watch(coursesListProvider);
  ref.watch(eventsListProvider);
  ref.watch(allSemestersProvider);

  final dbPath = ref.watch(dbPathProvider);
  return ref.read(repositoryProvider).getMetrics(dbPath: dbPath);
});
