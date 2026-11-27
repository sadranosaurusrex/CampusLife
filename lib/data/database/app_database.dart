import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Semesters,
    Courses,
    TimetableSessions,
    Assignments,
    ChecklistItems,
    DeadlineExtensions,
    Projects,
    ProjectPhases,
    ProjectTasks,
    Exams,
    Events,
    NotificationsLog,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.connect(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'campus_life_db',
      native: const DriftNativeOptions(),
    );
  }
}
