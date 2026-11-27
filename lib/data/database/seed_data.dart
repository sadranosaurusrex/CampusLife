import 'package:drift/drift.dart';
import '../database/app_database.dart';

/// Populates realistic university semesters, courses, timetable sessions,
/// assignments with checklists & deadline extension history, multi-phase projects,
/// exams, campus events, and notifications cleanly inside a single DB transaction.
Future<void> seedCampusDatabase(
  AppDatabase db, {
  required bool isPersian,
}) async {
  final existing = await db.select(db.semesters).get();
  if (existing.isNotEmpty) return;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  await db.transaction(() async {
    // 1. Historical archived semester (read-only archive demo)
    final archivedSemId = await db.into(db.semesters).insert(
          SemestersCompanion.insert(
            title: isPersian ? 'نیم‌سال دوم ۱۴۰۴-۱۴۰۵' : 'Spring 2026',
            startDate: today.subtract(const Duration(days: 220)).millisecondsSinceEpoch,
            endDate: today.subtract(const Duration(days: 95)).millisecondsSinceEpoch,
            isArchived: const Value(true),
            gpa: const Value(18.75),
            totalCredits: const Value(9),
            createdAt: today.subtract(const Duration(days: 225)).millisecondsSinceEpoch,
          ),
        );

    final archC1 = await db.into(db.courses).insert(
          CoursesCompanion.insert(
            semesterId: archivedSemId,
            title: isPersian ? 'برنامه‌سازی پیشرفته' : 'Advanced Programming',
            code: 'CE152',
            instructor: isPersian ? 'دکتر رامتین معصومی' : 'Dr. R. Masoumi',
            credits: const Value(3),
            colorHex: '#2563EB',
            defaultRoom: const Value('کلاس ۱۰۱'),
            grade: const Value(19.2),
            createdAt: today.subtract(const Duration(days: 220)).millisecondsSinceEpoch,
          ),
        );
    await db.into(db.courses).insert(
          CoursesCompanion.insert(
            semesterId: archivedSemId,
            title: isPersian ? 'ریاضیات گسسته' : 'Discrete Mathematics',
            code: 'CE108',
            instructor: isPersian ? 'دکتر سارا هاشمی' : 'Dr. S. Hashemi',
            credits: const Value(3),
            colorHex: '#0D9488',
            defaultRoom: const Value('کلاس ۲۰۲'),
            grade: const Value(18.3),
            createdAt: today.subtract(const Duration(days: 220)).millisecondsSinceEpoch,
          ),
        );
    await db.into(db.courses).insert(
          CoursesCompanion.insert(
            semesterId: archivedSemId,
            title: isPersian ? 'مبانی منطق دیجیتال' : 'Digital Logic Design',
            code: 'CE211',
            instructor: isPersian ? 'دکتر بهرام نادری' : 'Dr. B. Naderi',
            credits: const Value(3),
            colorHex: '#7C3AED',
            defaultRoom: const Value('کارگاه ۲'),
            grade: const Value(18.75),
            createdAt: today.subtract(const Duration(days: 220)).millisecondsSinceEpoch,
          ),
        );
    await db.into(db.assignments).insert(
          AssignmentsCompanion.insert(
            courseId: archC1,
            title: isPersian ? 'پروژه نهایی شیءگرایی' : 'Final OOP Project',
            originalDeadline:
                today.subtract(const Duration(days: 110)).millisecondsSinceEpoch,
            isCompleted: const Value(true),
            createdAt: today.subtract(const Duration(days: 130)).millisecondsSinceEpoch,
          ),
        );

    // 2. Current Active Semester
    final activeSemId = await db.into(db.semesters).insert(
          SemestersCompanion.insert(
            title: isPersian ? 'نیم‌سال اول ۱۴۰۵-۱۴۰۶' : 'Fall 2026 Semester',
            startDate: today.subtract(const Duration(days: 35)).millisecondsSinceEpoch,
            endDate: today.add(const Duration(days: 85)).millisecondsSinceEpoch,
            isArchived: const Value(false),
            totalCredits: const Value(12),
            createdAt: today.subtract(const Duration(days: 40)).millisecondsSinceEpoch,
          ),
        );

    // Courses
    final cDs = await db.into(db.courses).insert(
          CoursesCompanion.insert(
            semesterId: activeSemId,
            title: isPersian ? 'ساختمان داده‌ها و الگوریتم‌ها' : 'Data Structures & Algorithms',
            code: 'CE204',
            instructor: isPersian ? 'دکتر علیرضا احمدی' : 'Dr. A. Ahmadi',
            credits: const Value(3),
            colorHex: '#2563EB',
            defaultRoom: Value(isPersian ? 'کلاس ۲۰۱' : 'Room 201'),
            createdAt: now.millisecondsSinceEpoch,
          ),
        );
    final cOs = await db.into(db.courses).insert(
          CoursesCompanion.insert(
            semesterId: activeSemId,
            title: isPersian ? 'سیستم‌های عامل' : 'Operating Systems',
            code: 'CE305',
            instructor: isPersian ? 'دکتر محمد کاظمی' : 'Dr. M. Kazemi',
            credits: const Value(3),
            colorHex: '#0D9488',
            defaultRoom: Value(isPersian ? 'کلاس ۳۰۳' : 'Room 303'),
            createdAt: now.millisecondsSinceEpoch,
          ),
        );
    final cDb = await db.into(db.courses).insert(
          CoursesCompanion.insert(
            semesterId: activeSemId,
            title: isPersian ? 'پایگاه داده‌ها' : 'Database Systems',
            code: 'CE312',
            instructor: isPersian ? 'دکتر مریم شریفی' : 'Dr. M. Sharifi',
            credits: const Value(3),
            colorHex: '#7C3AED',
            defaultRoom: Value(isPersian ? 'تالار ۱۰۵' : 'Hall 105'),
            createdAt: now.millisecondsSinceEpoch,
          ),
        );
    final cNet = await db.into(db.courses).insert(
          CoursesCompanion.insert(
            semesterId: activeSemId,
            title: isPersian ? 'شبکه‌های کامپیوتری' : 'Computer Networks',
            code: 'CE350',
            instructor: isPersian ? 'دکتر حسین موسوی' : 'Dr. H. Mousavi',
            credits: const Value(3),
            colorHex: '#D97706',
            defaultRoom: Value(isPersian ? 'کلاس ۱۰۲' : 'Room 102'),
            createdAt: now.millisecondsSinceEpoch,
          ),
        );

    // Timetable Sessions (guaranteeing sessions exist today as well for instant Home/Timetable visual!)
    final todayWeekday = now.weekday;
    await db.batch((b) {
      b.insertAll(db.timetableSessions, [
        TimetableSessionsCompanion.insert(
          courseId: cDs,
          dayOfWeek: DateTime.saturday,
          startTime: '10:30',
          endTime: '12:00',
          classroom: isPersian ? 'کلاس ۲۰۱' : 'Room 201',
        ),
        TimetableSessionsCompanion.insert(
          courseId: cDs,
          dayOfWeek: DateTime.monday,
          startTime: '10:30',
          endTime: '12:00',
          classroom: isPersian ? 'کلاس ۲۰۱' : 'Room 201',
        ),
        TimetableSessionsCompanion.insert(
          courseId: cOs,
          dayOfWeek: DateTime.sunday,
          startTime: '08:30',
          endTime: '10:00',
          classroom: isPersian ? 'کلاس ۳۰۳' : 'Room 303',
        ),
        TimetableSessionsCompanion.insert(
          courseId: cOs,
          dayOfWeek: DateTime.tuesday,
          startTime: '08:30',
          endTime: '10:00',
          classroom: isPersian ? 'کلاس ۳۰۳' : 'Room 303',
        ),
        TimetableSessionsCompanion.insert(
          courseId: cDb,
          dayOfWeek: DateTime.sunday,
          startTime: '13:30',
          endTime: '15:00',
          classroom: isPersian ? 'تالار ۱۰۵' : 'Hall 105',
        ),
        TimetableSessionsCompanion.insert(
          courseId: cDb,
          dayOfWeek: DateTime.tuesday,
          startTime: '13:30',
          endTime: '15:00',
          classroom: isPersian ? 'تالار ۱۰۵' : 'Hall 105',
        ),
        TimetableSessionsCompanion.insert(
          courseId: cNet,
          dayOfWeek: DateTime.wednesday,
          startTime: '14:00',
          endTime: '15:30',
          classroom: isPersian ? 'کلاس ۱۰۲' : 'Room 102',
        ),
        if (todayWeekday == DateTime.thursday || todayWeekday == DateTime.friday)
          TimetableSessionsCompanion.insert(
            courseId: cDb,
            dayOfWeek: todayWeekday,
            startTime: '16:00',
            endTime: '17:30',
            classroom: isPersian ? 'کارگاه نرم‌افزار' : 'Lab 1',
          ),
      ]);
    });

    // Assignments + Checklists + Deadline Extensions
    final avlOrig = today.add(const Duration(days: 1, hours: 23, minutes: 59));
    final avlExt = today.add(const Duration(days: 4, hours: 23, minutes: 59));
    final avlId = await db.into(db.assignments).insert(
          AssignmentsCompanion.insert(
            courseId: cDs,
            title: isPersian ? 'تمرین سوم: پیاده‌سازی درخت AVL' : 'HW3: AVL Self-Balancing Tree',
            description: Value(
              isPersian
                  ? 'پیاده‌سازی چرخش‌های چپ و راست، حذف گره و تست‌های واحد به همراه تحلیل پیچیدگی زمانی.'
                  : 'Implement left/right rotations, node deletion, unit tests, and amortized complexity report.',
            ),
            originalDeadline: avlOrig.millisecondsSinceEpoch,
            extendedDeadline: Value(avlExt.millisecondsSinceEpoch),
            extensionReason: Value(
              isPersian
                  ? 'تمدید عمومی با موافقت استاد به دلیل تقارن با ارائه سمینار دانشکده'
                  : 'Instructor granted 3-day extension due to faculty seminar',
            ),
            isCompleted: const Value(false),
            createdAt: now.millisecondsSinceEpoch,
          ),
        );
    await db.into(db.deadlineExtensions).insert(
          DeadlineExtensionsCompanion.insert(
            assignmentId: avlId,
            previousDeadline: avlOrig.millisecondsSinceEpoch,
            newDeadline: avlExt.millisecondsSinceEpoch,
            reason: Value(
              isPersian
                  ? 'تمدید عمومی با موافقت استاد'
                  : 'Instructor granted 3-day extension',
            ),
            extendedAt: now.subtract(const Duration(hours: 10)).millisecondsSinceEpoch,
          ),
        );
    await db.batch((b) {
      b.insertAll(db.checklistItems, [
        ChecklistItemsCompanion.insert(
          assignmentId: avlId,
          title: isPersian ? 'توابع چرخش چپ و راست (LL, RR, LR, RL)' : 'Implement LL/RR/LR/RL rotations',
          isDone: const Value(true),
          sortOrder: const Value(0),
        ),
        ChecklistItemsCompanion.insert(
          assignmentId: avlId,
          title: isPersian ? 'پیاده‌سازی متد حذف و بالانس مجدد' : 'Implement deletion & rebalancing',
          isDone: const Value(true),
          sortOrder: const Value(1),
        ),
        ChecklistItemsCompanion.insert(
          assignmentId: avlId,
          title: isPersian ? 'نوشتن تست‌های واحد و ارسال گزارش PDF' : 'Write unit tests & upload PDF report',
          isDone: const Value(false),
          sortOrder: const Value(2),
        ),
      ]);
    });

    final heapId = await db.into(db.assignments).insert(
          AssignmentsCompanion.insert(
            courseId: cDs,
            title: isPersian ? 'تمرین دوم: صف اولویت و Heap' : 'HW2: Priority Queue & Binary Heap',
            originalDeadline:
                today.subtract(const Duration(days: 3)).millisecondsSinceEpoch,
            isCompleted: const Value(true),
            createdAt: today.subtract(const Duration(days: 12)).millisecondsSinceEpoch,
          ),
        );
    await db.batch((b) {
      b.insertAll(db.checklistItems, [
        ChecklistItemsCompanion.insert(
          assignmentId: heapId,
          title: isPersian ? 'پیاده‌سازی Min-Heap با آرایه' : 'Array-backed Min-Heap',
          isDone: const Value(true),
          sortOrder: const Value(0),
        ),
        ChecklistItemsCompanion.insert(
          assignmentId: heapId,
          title: isPersian ? 'ارسال روی سامانه درسی' : 'Submit to course portal',
          isDone: const Value(true),
          sortOrder: const Value(1),
        ),
      ]);
    });

    final osHwId = await db.into(db.assignments).insert(
          AssignmentsCompanion.insert(
            courseId: cOs,
            title: isPersian
                ? 'تمرین عملی: شبیه‌سازی زمان‌بند پردازنده (RR / SJF)'
                : 'Lab 2: CPU Scheduler Simulation (RR & SJF)',
            description: Value(
              isPersian
                  ? 'مقایسه میانگین زمان انتظار و زمان بازگشت پردازش‌ها در کوانتوم‌های مختلف.'
                  : 'Compare average waiting & turnaround time across time slices.',
            ),
            originalDeadline:
                today.add(const Duration(days: 2, hours: 18)).millisecondsSinceEpoch,
            isCompleted: const Value(false),
            createdAt: now.millisecondsSinceEpoch,
          ),
        );
    await db.batch((b) {
      b.insertAll(db.checklistItems, [
        ChecklistItemsCompanion.insert(
          assignmentId: osHwId,
          title: isPersian ? 'طراحی ساختار PCB و صف آماده' : 'Design PCB struct & ready queue',
          isDone: const Value(true),
          sortOrder: const Value(0),
        ),
        ChecklistItemsCompanion.insert(
          assignmentId: osHwId,
          title: isPersian ? 'محاسبه نمودار گانت و خروجی CSV' : 'Compute Gantt trace & CSV output',
          isDone: const Value(false),
          sortOrder: const Value(1),
        ),
      ]);
    });

    // Overdue assignment example
    await db.into(db.assignments).insert(
          AssignmentsCompanion.insert(
            courseId: cNet,
            title: isPersian
                ? 'آزمایشگاه اول: تحلیل بسته‌های TCP با Wireshark'
                : 'Lab 1: TCP Packet Capture Analysis',
            description: Value(
              isPersian
                  ? 'تحلیل Three-Way Handshake و پنجره ازدحام'
                  : 'Analyze TCP 3-way handshake and congestion window traces.',
            ),
            originalDeadline:
                today.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
            isCompleted: const Value(false),
            createdAt: today.subtract(const Duration(days: 7)).millisecondsSinceEpoch,
          ),
        );

    // Projects with Phases & Tasks
    final dsProjId = await db.into(db.projects).insert(
          ProjectsCompanion.insert(
            courseId: cDs,
            title: isPersian
                ? 'پروژه میان‌ترم: موتور جستجوی گراف دانشگاهی'
                : 'Midterm Project: Academic Graph Search Engine',
            description: Value(
              isPersian
                  ? 'نمایه‌سازی سریع مقالات با Trie و رتبه‌بندی کوتاه‌ترین مسیر ارجاعات'
                  : 'Fast paper indexing with Trie and citation shortest-path ranking.',
            ),
            createdAt: now.millisecondsSinceEpoch,
          ),
        );
    final phase1Id = await db.into(db.projectPhases).insert(
          ProjectPhasesCompanion.insert(
            projectId: dsProjId,
            phaseNumber: 1,
            title: isPersian ? 'فاز ۱: نمایه‌سازی و پارسر داده' : 'Phase 1: Data Parser & Indexer',
            deadline: today.subtract(const Duration(days: 2)).millisecondsSinceEpoch,
            isCompleted: const Value(true),
          ),
        );
    final phase2Id = await db.into(db.projectPhases).insert(
          ProjectPhasesCompanion.insert(
            projectId: dsProjId,
            phaseNumber: 2,
            title: isPersian ? 'فاز ۲: جستجوی کوتاه‌ترین مسیر و رابط کاربری' : 'Phase 2: Graph Query & UI',
            deadline: today.add(const Duration(days: 12)).millisecondsSinceEpoch,
            isCompleted: const Value(false),
          ),
        );
    await db.batch((b) {
      b.insertAll(db.projectTasks, [
        ProjectTasksCompanion.insert(
          phaseId: phase1Id,
          title: isPersian ? 'پارس فایل JSON مجموعه داده' : 'Parse dataset JSON',
          isCompleted: const Value(true),
        ),
        ProjectTasksCompanion.insert(
          phaseId: phase1Id,
          title: isPersian ? 'ساخت درخت پیشوندی کلمات' : 'Build prefix Trie index',
          isCompleted: const Value(true),
        ),
        ProjectTasksCompanion.insert(
          phaseId: phase2Id,
          title: isPersian ? 'پیاده‌سازی BFS وزن‌دار و کش پاسخ' : 'Implement weighted BFS & cache',
          isCompleted: const Value(true),
        ),
        ProjectTasksCompanion.insert(
          phaseId: phase2Id,
          title: isPersian ? 'تست کارایی روی ۵۰ هزار گره' : 'Benchmark on 50k nodes',
          isCompleted: const Value(false),
        ),
      ]);
    });

    final dbProjId = await db.into(db.projects).insert(
          ProjectsCompanion.insert(
            courseId: cDb,
            title: isPersian
                ? 'طراحی سامانه رزرو آزمایشگاه دانشگاه'
                : 'Campus Lab Reservation Database',
            description: Value(
              isPersian
                  ? 'طراحی نمودار ER، نرمال‌سازی BCNF و نوشتن کوئری‌های تحلیلی'
                  : 'ER diagramming, BCNF normalization, and SQL query suite.',
            ),
            createdAt: now.millisecondsSinceEpoch,
          ),
        );
    final dbP1 = await db.into(db.projectPhases).insert(
          ProjectPhasesCompanion.insert(
            projectId: dbProjId,
            phaseNumber: 1,
            title: isPersian ? 'طراحی مدل مفهومی و اسکیما SQL' : 'Conceptual ERD & SQL DDL',
            deadline: today.add(const Duration(days: 6)).millisecondsSinceEpoch,
            isCompleted: const Value(false),
          ),
        );
    await db.into(db.projectTasks).insert(
          ProjectTasksCompanion.insert(
            phaseId: dbP1,
            title: isPersian ? 'رسم نمودار موجودیت-رابطه و کلیدهای خارجی' : 'Draw ERD and foreign keys',
            isCompleted: const Value(true),
          ),
        );

    // Exams
    await db.batch((b) {
      b.insertAll(db.exams, [
        ExamsCompanion.insert(
          courseId: cDs,
          title: Value(isPersian ? 'آزمون میان‌ترم ساختمان داده‌ها' : 'Data Structures Midterm'),
          examType: 'midterm',
          examDate: today.add(const Duration(days: 8, hours: 10)).millisecondsSinceEpoch,
          classroom: isPersian ? 'تالار ۵ دانشکده' : 'Hall 5',
          seatNumber: const Value('A-14'),
          topics: Value(isPersian
              ? 'فصل‌های ۱ تا ۴: لیست پیوندی، پشته، درخت دودویی جستجو و AVL'
              : 'Chapters 1-4: Linked Lists, Stacks, BST, and AVL Trees'),
          prepPercent: const Value(65),
        ),
        ExamsCompanion.insert(
          courseId: cOs,
          title: Value(isPersian ? 'آزمون میان‌ترم سیستم‌های عامل' : 'Operating Systems Midterm'),
          examType: 'midterm',
          examDate: today.add(const Duration(days: 15, hours: 14)).millisecondsSinceEpoch,
          classroom: isPersian ? 'سالن جابربن‌حیان' : 'Main Auditorium',
          seatNumber: const Value('B-28'),
          topics: Value(isPersian
              ? 'مدیریت پردازه‌ها، نخ‌ها، همگام‌سازی و بن‌بست'
              : 'Processes, Threads, Synchronization, Deadlocks'),
          prepPercent: const Value(40),
        ),
        ExamsCompanion.insert(
          courseId: cDb,
          title: Value(isPersian ? 'کوییز کوئری‌های SQL و جبر رابطه‌ای' : 'SQL & Relational Algebra Quiz'),
          examType: 'quiz',
          examDate: today.add(const Duration(days: 5, hours: 13, minutes: 30)).millisecondsSinceEpoch,
          classroom: isPersian ? 'تالار ۱۰۵' : 'Hall 105',
          topics: Value(isPersian ? 'فصل‌های ۲ و ۳' : 'Chapters 2 & 3'),
          prepPercent: const Value(80),
        ),
      ]);
    });

    // Campus Events
    await db.batch((b) {
      b.insertAll(db.events, [
        EventsCompanion.insert(
          title: isPersian
              ? 'سمینار هوش مصنوعی و سیستم‌های چندعاملی'
              : 'AI & Multi-Agent Systems Seminar',
          category: 'seminar',
          eventDate: today.add(const Duration(days: 3, hours: 15)).millisecondsSinceEpoch,
          location: isPersian ? 'سالن آمفی‌تئاتر مرکزی' : 'Central Amphitheater',
          organizer: Value(isPersian ? 'انجمن علمی دانشکده کامپیوتر' : 'CE Student Society'),
          description: Value(
            isPersian
                ? 'بررسی معماری ایجنت‌های مدرن و کاربرد در مهندسی نرم‌افزار'
                : 'Exploring modern autonomous agents and practical software engineering.',
          ),
          hasReminder: const Value(true),
          reminderMinutes: const Value(60),
        ),
        EventsCompanion.insert(
          title: isPersian
              ? 'کارگاه عملی Flutter پیشرفته و معماری تمیز'
              : 'Hands-on Advanced Flutter Workshop',
          category: 'workshop',
          eventDate: today.add(const Duration(days: 7, hours: 16)).millisecondsSinceEpoch,
          location: isPersian ? 'آزمایشگاه شماره ۲' : 'CS Lab 2',
          organizer: Value(isPersian ? 'گروه برنامه‌نویسی موبایل' : 'Mobile Dev Club'),
          hasReminder: const Value(true),
          reminderMinutes: const Value(30),
        ),
        EventsCompanion.insert(
          title: isPersian ? 'همایش ورزشی و کوه‌گشت دانشجویی' : 'Student Hiking Meetup',
          category: 'sports',
          eventDate: today.add(const Duration(days: 9, hours: 7)).millisecondsSinceEpoch,
          location: isPersian ? 'سردر اصلی دانشگاه' : 'Main Campus Gate',
          organizer: Value(isPersian ? 'کانون تربیت بدنی' : 'Athletics Council'),
          hasReminder: const Value(false),
        ),
      ]);
    });

    // Initial Notification Center items
    await db.batch((b) {
      b.insertAll(db.notificationsLog, [
        NotificationsLogCompanion.insert(
          entityType: 'assignment',
          entityId: Value(avlId),
          courseId: Value(cDs),
          title: isPersian ? 'تمدید مهلت تمرین سوم (AVL)' : 'Deadline Extended: HW3 AVL Tree',
          body: isPersian
              ? 'مهلت تمرین تا ۴ روز آینده تمدید شد و یادآور بازنشانی گردید.'
              : 'Assignment extended by 3 days; reminder updated automatically.',
          scheduledAt: now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
          isRead: const Value(false),
        ),
        NotificationsLogCompanion.insert(
          entityType: 'assignment',
          entityId: Value(osHwId),
          courseId: Value(cOs),
          title: isPersian ? 'یادآور مهلت: شبیه‌سازی زمان‌بند' : 'Upcoming Due: CPU Scheduler Lab',
          body: isPersian
              ? 'کمتر از ۳ روز تا مهلت تحویل تمرین سیستم‌های عامل باقی مانده است.'
              : 'Less than 3 days left before CPU Scheduler lab deadline.',
          scheduledAt: now.subtract(const Duration(hours: 6)).millisecondsSinceEpoch,
          isRead: const Value(false),
        ),
        NotificationsLogCompanion.insert(
          entityType: 'event',
          entityId: const Value(1),
          title: isPersian ? 'یادآور رویداد: سمینار هوش مصنوعی' : 'Event Reminder: AI Seminar',
          body: isPersian
              ? 'سالن آمفی‌تئاتر مرکزی - ۶۰ دقیقه پیش از شروع یادآوری می‌شود.'
              : 'Central Amphitheater - reminder active 60m prior.',
          scheduledAt: now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
          isRead: const Value(true),
        ),
      ]);
    });
  });
}
