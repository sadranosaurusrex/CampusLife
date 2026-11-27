import 'package:flutter/widgets.dart';

/// Academic status enum computed from completion, deadline, and extension flags.
enum AcademicTaskStatus {
  notStarted,
  inProgress,
  completed,
  overdue,
  extended,
}

/// Centralized bilingual strings (Persian RTL & English LTR) matching Figcraft copy.
class AppStrings {
  const AppStrings({required this.isPersian});

  final bool isPersian;

  static AppStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return AppStrings(isPersian: code == 'fa');
  }

  String t(String fa, String en) => isPersian ? fa : en;

  // App & Brand
  String get appName => t('زندگی دانشجویی', 'CampusLife');
  String get appSubtitle => t(
        'همراه هوشمند مدیریت دانشگاه و درس‌ها',
        'Smart Academic Planner & Student Companion',
      );
  String get loadingLabel => t('در حال بارگذاری فضای کاری...', 'Preparing your workspace...');

  // Onboarding
  String get skip => t('رد شدن', 'Skip');
  String get next => t('ادامه', 'Next');
  String get getStarted => t('شروع استفاده', 'Get Started');
  String get onboarding1Title => t(
        'برنامه‌ریزی هوشمند دروس و تکالیف',
        'Smart Course & Assignment Tracking',
      );
  String get onboarding1Body => t(
        'برنامه هفتگی کلاس‌ها، تمرین‌ها، پروژه‌ها و آزمون‌های هر نیم‌سال را یک‌جا و بدون فراموشی مدیریت کنید.',
        'Keep your weekly timetable, assignments, multi-phase projects, and exams organized in one place.',
      );
  String get onboarding2Title => t(
        'تقویم یکپارچه، هشدارها و پشتیبان آفلاین',
        'Unified Calendar, Alerts & Offline Backup',
      );
  String get onboarding2Body => t(
        'تبدیل خودکار تقویم شمسی و میلادی، تمدید مهلت تمرین‌ها، یادآوری خودکار و خروجی JSON بدون نیاز به اینترنت.',
        'Seamless Jalali & Gregorian views, deadline extension history, local alerts, and JSON backup completely offline.',
      );
  String get chooseLanguage => t('زبان و تقویم پیش‌فرض', 'Default Language & Calendar');
  String get persianJalali => t('فارسی (تقویم شمسی)', 'Persian (Jalali Calendar)');
  String get englishGregorian => t('English (Gregorian)', 'English (Gregorian)');
  String get loadSampleData => t('بارگذاری داده‌های نمونه دانشگاهی', 'Start with sample university data');
  String get startEmptyWorkspace => t('شروع با فضای کاری خالی', 'Start with empty workspace');

  // Lock Screen
  String get lockTitle => t('قفل امنیتی برنامه', 'CampusLife Locked');
  String get lockSubtitle => t(
        'پین ۴ رقمی خود را وارد کنید یا از اثر انگشت استفاده نمایید.',
        'Enter your 4-digit PIN or unlock with biometrics.',
      );
  String get wrongPin => t('پین وارد شده نادرست است. دوباره تلاش کنید.', 'Incorrect PIN. Please try again.');
  String get useBiometrics => t('ورود با اثر انگشت / چهره', 'Unlock with Biometrics');
  String get setPinTitle => t('تنظیم پین امنیتی ۴ رقمی', 'Set 4-Digit Security PIN');
  String get enterNewPin => t('پین ۴ رقمی جدید', 'New 4-digit PIN');
  String get confirmPin => t('تکرار پین', 'Confirm PIN');
  String get pinMismatch => t('پین و تکرار آن یکسان نیستند.', 'PIN entries do not match.');
  String get pinLengthError => t('پین باید دقیقاً ۴ رقم باشد.', 'PIN must be exactly 4 digits.');
  String get pinSaved => t('قفل پین با موفقیت فعال شد.', 'Security PIN enabled.');
  String get pinDisabled => t('قفل پین غیرفعال شد.', 'Security PIN disabled.');

  // Bottom Navigation
  String get navHome => t('خانه', 'Home');
  String get navTimetable => t('برنامه', 'Timetable');
  String get navCourses => t('دروس', 'Courses');
  String get navCalendar => t('تقویم', 'Calendar');
  String get navProfile => t('پروفایل', 'Profile');

  // Common Actions
  String get search => t('جستجو', 'Search');
  String get searchHint => t(
        'جستجوی درس، تمرین، پروژه، آزمون یا رویداد...',
        'Search courses, assignments, projects, exams, events...',
      );
  String get add => t('افزودن', 'Add');
  String get edit => t('ویرایش', 'Edit');
  String get delete => t('حذف', 'Delete');
  String get save => t('ذخیره', 'Save');
  String get cancel => t('انصراف', 'Cancel');
  String get close => t('بستن', 'Close');
  String get confirm => t('تأیید', 'Confirm');
  String get all => t('همه', 'All');
  String get active => t('فعال', 'Active');
  String get archived => t('بایگانی‌شده', 'Archived');
  String get viewAll => t('مشاهده همه', 'View All');
  String get optional => t('اختیاری', 'Optional');
  String get requiredField => t('این فیلد الزامی است.', 'This field is required.');
  String get noItemsYet => t('موردی ثبت نشده است.', 'No items recorded yet.');
  String get deleteConfirmTitle => t('تأیید حذف', 'Confirm Delete');
  String get deleteConfirmBody => t(
        'آیا از حذف این مورد اطمینان دارید؟ این عملیات قابل بازگشت نیست.',
        'Are you sure you want to delete this item? This cannot be undone.',
      );

  // Status labels
  String statusLabel(AcademicTaskStatus status) {
    switch (status) {
      case AcademicTaskStatus.notStarted:
        return t('شروع نشده', 'Not Started');
      case AcademicTaskStatus.inProgress:
        return t('در حال انجام', 'In Progress');
      case AcademicTaskStatus.completed:
        return t('تکمیل‌شده', 'Completed');
      case AcademicTaskStatus.overdue:
        return t('عقب‌افتاده', 'Overdue');
      case AcademicTaskStatus.extended:
        return t('تمدیدشده', 'Extended');
    }
  }

  // Dashboard
  String get helloStudent => t('سلام', 'Hello');
  String get upcomingTasks => t('تکالیف پیش‌رو', 'Upcoming Tasks');
  String get todaysClasses => t('کلاس‌های امروز', "Today's Classes");
  String get upcomingExams => t('آزمون‌های پیش‌رو', 'Upcoming Exams');
  String get averageProgress => t('پیشرفت تکالیف', 'Completion');
  String get nextClassesSection => t('برنامه امروز', "Today's Schedule");
  String get urgentDeadlinesSection => t('مهلت‌های فوری و تمرین‌ها', 'Urgent Deadlines');
  String get upcomingEventsSection => t('رویدادهای نزدیک', 'Upcoming Events');
  String get quickActions => t('دسترسی سریع', 'Quick Actions');
  String get newAssignment => t('تمرین جدید', 'New Assignment');
  String get newCourse => t('درس جدید', 'New Course');
  String get newClassSlot => t('کلاس جدید', 'New Class');
  String get newEvent => t('رویداد جدید', 'New Event');
  String get noClassesToday => t('امروز کلاسی در برنامه ثبت نشده است.', 'No classes scheduled for today.');
  String get noUrgentDeadlines => t('مهلت فوری در چند روز آینده ندارید!', 'All caught up on urgent deadlines!');

  // Courses & Course Detail
  String get coursesTitle => t('دروس نیم‌سال', 'Semester Courses');
  String get addCourse => t('افزودن درس جدید', 'Add New Course');
  String get editCourse => t('ویرایش درس', 'Edit Course');
  String get courseTitleLabel => t('نام درس', 'Course Title');
  String get courseCodeLabel => t('کد درس', 'Course Code');
  String get instructorLabel => t('نام استاد', 'Instructor');
  String get creditsLabel => t('تعداد واحد', 'Credits');
  String get classroomLabel => t('کلاس پیش‌فرض', 'Default Classroom');
  String get colorLabel => t('رنگ نشانگر درس', 'Course Color');
  String get creditsUnit => t('واحد', 'Units');
  String get emptyCoursesTitle => t('هنوز درسی اضافه نشده است', 'No courses yet');
  String get emptyCoursesBody => t(
        'با دکمه + اولین درس نیم‌سال جاری خود را ثبت کنید.',
        'Tap + to add your first course for the active semester.',
      );

  // Course Details Tabs
  String get tabOverview => t('نمای کلی', 'Overview');
  String get tabAssignments => t('تمرین‌ها', 'Assignments');
  String get tabProjects => t('پروژه‌ها', 'Projects');
  String get tabExams => t('آزمون‌ها', 'Exams');
  String get weeklySessions => t('جلسات هفتگی', 'Weekly Sessions');
  String get courseStats => t('آمار وضعیت درس', 'Course Statistics');

  // Assignments & Extension
  String get addAssignment => t('افزودن تمرین', 'Add Assignment');
  String get editAssignment => t('ویرایش تمرین', 'Edit Assignment');
  String get assignmentTitle => t('عنوان تمرین', 'Assignment Title');
  String get descriptionLabel => t('توضیحات', 'Description');
  String get deadlineLabel => t('مهلت تحویل', 'Deadline');
  String get originalDeadline => t('مهلت اولیه', 'Original Deadline');
  String get newDeadline => t('مهلت جدید', 'New Deadline');
  String get extendDeadline => t('تمدید مهلت', 'Extend Deadline');
  String get extensionReason => t('دلیل تمدید', 'Extension Reason');
  String get extensionHistory => t('تاریخچه تمدیدها', 'Extension History');
  String get checklist => t('چک‌لیست مراحل', 'Checklist Items');
  String get addChecklistItem => t('افزودن مورد چک‌لیست...', 'Add checklist item...');
  String get markCompleted => t('علامت‌گذاری به‌عنوان تکمیل‌شده', 'Mark as Completed');
  String get invalidExtensionDate => t(
        'تاریخ تمدید باید بعد از مهلت فعلی باشد.',
        'Extended deadline must be after the current deadline.',
      );

  // Projects
  String get addProject => t('افزودن پروژه', 'Add Project');
  String get editProject => t('ویرایش پروژه', 'Edit Project');
  String get projectTitle => t('عنوان پروژه', 'Project Title');
  String get phases => t('فازهای پروژه', 'Project Phases');
  String get addPhase => t('افزودن فاز', 'Add Phase');
  String get phaseTitle => t('عنوان فاز', 'Phase Title');
  String get addSubtask => t('افزودن زیرکار...', 'Add subtask...');
  String get phaseCompleted => t('فاز تکمیل شد', 'Phase Done');

  // Exams
  String get addExam => t('افزودن آزمون', 'Add Exam');
  String get editExam => t('ویرایش آزمون', 'Edit Exam');
  String get examTypeMidterm => t('میان‌ترم', 'Midterm');
  String get examTypeFinal => t('پایان‌ترم', 'Final');
  String get examTypeQuiz => t('کوییز', 'Quiz');
  String get examDate => t('تاریخ و ساعت آزمون', 'Exam Date & Time');
  String get seatNumber => t('شماره صندلی', 'Seat Number');
  String get examTopics => t('مباحث امتحانی', 'Topics Covered');
  String get prepLevel => t('میزان آمادگی', 'Preparation Progress');

  // Timetable
  String get timetableTitle => t('برنامه هفتگی کلاس‌ها', 'Weekly Timetable');
  String get addSession => t('افزودن جلسه کلاسی', 'Add Class Session');
  String get editSession => t('ویرایش جلسه کلاسی', 'Edit Class Session');
  String get dayOfWeek => t('روز هفته', 'Day of Week');
  String get startTime => t('ساعت شروع', 'Start Time');
  String get endTime => t('ساعت پایان', 'End Time');
  String get repeatWeekly => t('تکرار هفتگی', 'Repeat Weekly');
  String get overlapWarningTitle => t('تداخل زمانی تشخیص داده شد', 'Schedule Conflict Detected');
  String get invalidTimeRange => t('ساعت پایان باید بعد از ساعت شروع باشد.', 'End time must be after start time.');
  String get nowIndicator => t('الان', 'Now');

  // Calendar & Events
  String get calendarTitle => t('تقویم یکپارچه', 'Unified Calendar');
  String get monthlyView => t('ماهانه', 'Monthly');
  String get weeklyView => t('هفتگی', 'Weekly');
  String get jalaliMode => t('شمسی', 'Jalali');
  String get gregorianMode => t('میلادی', 'Gregorian');
  String get eventsFilter => t('رویدادها', 'Events');
  String get goToToday => t('امروز', 'Today');
  String get eventTitle => t('عنوان رویداد', 'Event Title');
  String get organizerLabel => t('برگزارکننده', 'Organizer');
  String get locationLabel => t('مکان برگزاری', 'Location');
  String get categoryLabel => t('دسته‌بندی', 'Category');
  String get reminderToggle => t('فعال‌سازی یادآور', 'Enable Reminder');
  String get addEvent => t('افزودن رویداد', 'Add Event');
  String get editEvent => t('ویرایش رویداد', 'Edit Event');

  String eventCategoryLabel(String category) {
    switch (category) {
      case 'academic':
        return t('دانشگاهی', 'Academic');
      case 'workshop':
        return t('کارگاه', 'Workshop');
      case 'seminar':
        return t('سمینار', 'Seminar');
      case 'cultural':
        return t('فرهنگی', 'Cultural');
      case 'sports':
        return t('ورزشی', 'Sports');
      case 'personal':
        return t('شخصی', 'Personal');
      default:
        return t('سایر', 'Other');
    }
  }

  // Notifications
  String get notificationsTitle => t('مرکز اعلان‌ها و یادآورها', 'Notifications & Reminders');
  String get markAllRead => t('خوانده شدن همه', 'Mark All Read');
  String get clearRead => t('پاک کردن خوانده‌شده‌ها', 'Clear Read');
  String get unreadOnly => t('فقط خوانده‌نشده', 'Unread');
  String get noNotifications => t('اعلان جدیدی وجود ندارد.', 'No notifications right now.');

  // Profile & Settings
  String get profileTitle => t('پروفایل و تنظیمات', 'Profile & Settings');
  String get editProfile => t('ویرایش پروفایل دانشجویی', 'Edit Student Profile');
  String get fullName => t('نام و نام خانوادگی', 'Full Name');
  String get studentIdLabel => t('شماره دانشجویی', 'Student ID');
  String get facultyLabel => t('دانشکده', 'Faculty');
  String get majorLabel => t('رشته تحصیلی', 'Major');
  String get gpaLabel => t('معدل کل', 'GPA');
  String get changePhoto => t('تغییر تصویر پروفایل', 'Change Profile Photo');
  String get appearanceSettings => t('ظاهر برنامه', 'Appearance');
  String get themeLight => t('روشن', 'Light');
  String get themeDark => t('تیره', 'Dark');
  String get themeSystem => t('سیستم', 'System');
  String get languageSettings => t('زبان و تقویم', 'Language & Calendar');
  String get reminderLeadTime => t('زمان پیش‌هشدار پیش‌فرض', 'Default Reminder Lead Time');
  String get weekStartLabel => t('روز شروع هفته', 'Week Starts On');
  String get securitySection => t('امنیت و حریم خصوصی', 'Security & Privacy');
  String get pinLockLabel => t('قفل پین ۴ رقمی', '4-Digit PIN Lock');
  String get biometricLockLabel => t('ورود بیومتریک (اثر انگشت)', 'Biometric Unlock');
  String get workspaceSection => t('مدیریت داده‌ها و نیم‌سال', 'Semesters & Data');

  // Semesters & Data Backup
  String get semestersTitle => t('مدیریت نیم‌سال‌ها', 'Semester Management');
  String get activeSemesterBadge => t('نیم‌سال فعال', 'Active Semester');
  String get archivedSemesters => t('نیم‌سال‌های بایگانی‌شده', 'Archived Semesters');
  String get createNewSemester => t('ایجاد نیم‌سال جدید', 'Create New Semester');
  String get endCurrentSemester => t('پایان و بایگانی نیم‌سال جاری', 'End & Archive Current Semester');
  String get endSemesterWarningTitle => t('بایگانی نیم‌سال جاری؟', 'Archive Current Semester?');
  String get endSemesterWarningBody => t(
        'با پایان دادن به این نیم‌سال، همه دروس و سوابق در بخش بایگانی به‌صورت فقط‌خواندنی ذخیره می‌شوند. هیچ تمرین یا پروژه ناتمامی به‌طور خودکار به نیم‌سال بعدی منتقل نخواهد شد.',
        'Ending this semester archives its courses and records as read-only. No unfinished assignments or projects will automatically carry over to the next semester.',
      );
  String get semesterTitleLabel => t('عنوان نیم‌سال (مثلاً ۱۴۰۵-۱۴۰۶ اول)', 'Semester Title (e.g. Fall 2026)');
  String get startDateLabel => t('تاریخ شروع', 'Start Date');
  String get endDateLabel => t('تاریخ پایان', 'End Date');
  String get dataManagementTitle => t('مدیریت داده‌ها و پشتیبان', 'Data Management & Backup');
  String get databaseSize => t('حجم پایگاه داده محلی', 'Local SQLite Database Size');
  String get exportJson => t('خروجی فایل پشتیبان (JSON)', 'Export JSON Backup');
  String get importJson => t('بازیابی از فایل پشتیبان (JSON)', 'Restore from JSON Backup');
  String get restoreConfirmTitle => t('بازیابی فایل پشتیبان', 'Restore Backup');
  String get restoreConfirmBody => t(
        'بازیابی داده‌ها جایگزین داده‌های فعلی خواهد شد. آیا ادامه می‌دهید؟',
        'Restoring this backup will replace current local data. Continue?',
      );
  String get resetDemoData => t('بازنشانی داده‌های نمونه', 'Reset Sample Academic Data');
  String get clearAllData => t('پاک‌سازی کامل داده‌ها', 'Clear All Local Data');
}
