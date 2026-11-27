import 'package:drift/drift.dart';

class Semesters extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  IntColumn get startDate => integer()();
  IntColumn get endDate => integer()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  RealColumn get gpa => real().nullable()();
  IntColumn get totalCredits => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
}

class Courses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get semesterId =>
      integer().references(Semesters, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get code => text()();
  TextColumn get instructor => text()();
  IntColumn get credits => integer().withDefault(const Constant(3))();
  TextColumn get colorHex => text()();
  TextColumn get defaultRoom => text().nullable()();
  RealColumn get grade => real().nullable()();
  IntColumn get createdAt => integer()();
}

class TimetableSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  IntColumn get dayOfWeek => integer()();
  TextColumn get startTime => text()();
  TextColumn get endTime => text()();
  TextColumn get classroom => text()();
  BoolColumn get repeatWeekly => boolean().withDefault(const Constant(true))();
}

class Assignments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  IntColumn get originalDeadline => integer()();
  IntColumn get extendedDeadline => integer().nullable()();
  TextColumn get extensionReason => text().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
}

class ChecklistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get assignmentId =>
      integer().references(Assignments, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class DeadlineExtensions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get assignmentId =>
      integer().references(Assignments, #id, onDelete: KeyAction.cascade)();
  IntColumn get previousDeadline => integer()();
  IntColumn get newDeadline => integer()();
  TextColumn get reason => text().nullable()();
  IntColumn get extendedAt => integer()();
}

class Projects extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  IntColumn get createdAt => integer()();
}

class ProjectPhases extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId =>
      integer().references(Projects, #id, onDelete: KeyAction.cascade)();
  IntColumn get phaseNumber => integer()();
  TextColumn get title => text()();
  IntColumn get deadline => integer()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
}

class ProjectTasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get phaseId =>
      integer().references(ProjectPhases, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
}

class Exams extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().nullable()();
  TextColumn get examType => text()(); // midterm | final | quiz
  IntColumn get examDate => integer()();
  TextColumn get classroom => text()();
  TextColumn get seatNumber => text().nullable()();
  TextColumn get topics => text().nullable()();
  IntColumn get prepPercent => integer().withDefault(const Constant(0))();
}

class Events extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  IntColumn get eventDate => integer()();
  TextColumn get location => text()();
  TextColumn get organizer => text().nullable()();
  TextColumn get description => text().nullable()();
  BoolColumn get hasReminder => boolean().withDefault(const Constant(false))();
  IntColumn get reminderMinutes => integer().withDefault(const Constant(30))();
}

class NotificationsLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text()(); // assignment | project_phase | exam | event | system
  IntColumn get entityId => integer().nullable()();
  IntColumn get courseId => integer().nullable()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  IntColumn get scheduledAt => integer()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  BoolColumn get isCancelled => boolean().withDefault(const Constant(false))();
}
