import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_life/data/database/app_database.dart';
import 'package:campus_life/data/database/seed_data.dart';
import 'package:campus_life/data/services/notification_service.dart';
import 'package:campus_life/features/courses/course_details_screen.dart';
import 'package:campus_life/features/notifications/notifications_screen.dart';
import 'package:campus_life/features/profile/data_management_screen.dart';
import 'package:campus_life/features/profile/semester_management_screen.dart';
import 'package:campus_life/features/search/global_search_screen.dart';
import 'package:campus_life/main.dart';
import 'package:campus_life/providers/app_providers.dart';

Future<AppDatabase> _buildSeededInMemoryApp({bool isPersian = true}) async {
  final db = AppDatabase.connect(NativeDatabase.memory());
  await seedCampusDatabase(db, isPersian: isPersian);
  return db;
}

Widget _wrapTestApp({
  required SharedPreferences prefs,
  required AppDatabase db,
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      appDatabaseProvider.overrideWithValue(db),
      notificationServiceProvider.overrideWithValue(LocalNotificationService()),
    ],
    child: const CampusLifeApp(skipSplash: true),
  );
}

Future<void> _popRoute(WidgetTester tester) async {
  final nav = tester.state<NavigatorState>(find.byType(Navigator).last);
  nav.pop();
  await tester.pumpAndSettle();
}

Future<void> _cleanShutdown(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
  await db.close();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('Onboarding flow completes and enters Dashboard cleanly', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.connect(NativeDatabase.memory());

    await tester.pumpWidget(_wrapTestApp(prefs: prefs, db: db));
    await tester.pumpAndSettle();

    expect(find.byType(PageView), findsOneWidget);

    await tester.tap(find.text('ادامه'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('شروع استفاده'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    await _cleanShutdown(tester, db);
  });

  testWidgets('PIN LockScreen rejects invalid PIN and unlocks on correct PIN', (tester) async {
    SharedPreferences.setMockInitialValues({
      'cl_onboarding_done': true,
      'cl_pin_enabled': true,
      'cl_pin_code': '1385',
      'cl_language_code': 'en',
      'cl_use_jalali': false,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = await _buildSeededInMemoryApp(isPersian: false);

    await tester.pumpWidget(_wrapTestApp(prefs: prefs, db: db));
    await tester.pumpAndSettle();

    expect(find.text('CampusLife Locked'), findsOneWidget);

    for (final d in ['0', '0', '0', '0']) {
      await tester.tap(find.text(d));
    }
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Incorrect PIN. Please try again.'), findsOneWidget);

    for (final d in ['1', '3', '8', '5']) {
      await tester.tap(find.text(d));
    }
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    await _cleanShutdown(tester, db);
  });

  testWidgets('Navigation across all 5 tabs, CourseDetails, Search, Notifications, Semesters, Data at 320dp RTL', (tester) async {
    SharedPreferences.setMockInitialValues({
      'cl_onboarding_done': true,
      'cl_language_code': 'fa',
      'cl_use_jalali': true,
      'cl_theme_mode': 1,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = await _buildSeededInMemoryApp(isPersian: true);

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrapTestApp(prefs: prefs, db: db));
    await tester.pumpAndSettle();

    for (final label in ['برنامه', 'دروس', 'تقویم', 'پروفایل', 'خانه']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // Open Courses tab -> tap first course -> verify 4 tabs in CourseDetails
    await tester.tap(find.text('دروس').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('ساختمان داده‌ها و الگوریتم‌ها').first);
    await tester.pumpAndSettle();
    expect(find.byType(CourseDetailsScreen), findsOneWidget);

    for (final tabName in ['تمرین‌ها', 'پروژه‌ها', 'آزمون‌ها', 'نمای کلی']) {
      final tabFinder = find.descendant(
        of: find.byType(TabBar),
        matching: find.textContaining(tabName),
      );
      await tester.ensureVisible(tabFinder);
      await tester.pumpAndSettle();
      await tester.tap(tabFinder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // Open ExtendDeadlineSheet modal from Assignments tab at 320dp
    final hwTab = find.descendant(
      of: find.byType(TabBar),
      matching: find.textContaining('تمرین‌ها'),
    );
    await tester.ensureVisible(hwTab);
    await tester.pumpAndSettle();
    await tester.tap(hwTab);
    await tester.pumpAndSettle();

    final extendFinder = find.text('تمدید مهلت').first;
    await tester.scrollUntilVisible(
      extendFinder,
      120,
      scrollable: find.descendant(
        of: find.byType(TabBarView),
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(extendFinder);
    await tester.pumpAndSettle();
    expect(find.text('مهلت جدید'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _popRoute(tester);

    // Pop CourseDetails
    await _popRoute(tester);

    // Open Notifications & Global Search (hitTestable ensures tapping active tab's AppBar)
    await tester.tap(find.byIcon(Icons.notifications_none_rounded).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _popRoute(tester);

    await tester.tap(find.byTooltip('جستجو').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.byType(GlobalSearchScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField).hitTestable().first, 'AVL');
    await tester.pumpAndSettle();
    expect(find.textContaining('AVL'), findsWidgets);
    expect(tester.takeException(), isNull);
    await _popRoute(tester);

    // Profile -> Semesters (+ EndSemesterConfirmModal) & Data Management
    await tester.tap(find.text('پروفایل').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final profileScrollable = find.byType(Scrollable).hitTestable().last;
    await tester.scrollUntilVisible(
      find.text('مدیریت نیم‌سال‌ها'),
      250,
      scrollable: profileScrollable,
    );
    await tester.drag(profileScrollable, const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مدیریت نیم‌سال‌ها'));
    await tester.pumpAndSettle();
    expect(find.byType(SemesterManagementScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('پایان و بایگانی نیم‌سال جاری'));
    await tester.pumpAndSettle();
    expect(find.text('بایگانی نیم‌سال جاری؟'), findsOneWidget);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    await _popRoute(tester);

    await tester.scrollUntilVisible(
      find.text('مدیریت داده‌ها و پشتیبان'),
      250,
      scrollable: profileScrollable,
    );
    await tester.drag(profileScrollable, const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مدیریت داده‌ها و پشتیبان'));
    await tester.pumpAndSettle();
    expect(find.byType(DataManagementScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _cleanShutdown(tester, db);
  });

  testWidgets('Responsive Dark/LTR layout test across 360dp and 412dp', (tester) async {
    SharedPreferences.setMockInitialValues({
      'cl_onboarding_done': true,
      'cl_language_code': 'en',
      'cl_use_jalali': false,
      'cl_theme_mode': 2,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = await _buildSeededInMemoryApp(isPersian: false);

    for (final size in const [Size(360, 800), Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(_wrapTestApp(prefs: prefs, db: db));
      await tester.pumpAndSettle();

      for (final label in ['Timetable', 'Courses', 'Calendar', 'Profile', 'Home']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await _cleanShutdown(tester, db);
  });
}
