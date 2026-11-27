import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/app_providers.dart';
import '../calendar/calendar_screen.dart';
import '../courses/courses_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../timetable/timetable_screen.dart';

/// Main 5-destination Bottom Navigation shell matching Figcraft Page 5 BottomNav (72dp, pill indicator).
/// Directionality mirrors destination order naturally between Persian RTL and English LTR.
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final selectedTab = ref.watch(mainTabProvider);

    const pages = [
      HomeScreen(),
      TimetableScreen(),
      CoursesScreen(),
      CalendarScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: selectedTab, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: cs.outlineVariant)),
        ),
        child: NavigationBar(
          height: 72,
          selectedIndex: selectedTab,
          backgroundColor: cs.surface,
          indicatorColor: cs.primaryContainer,
          onDestinationSelected: (idx) =>
              ref.read(mainTabProvider.notifier).setTab(idx),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: cs.primary),
              label: strings.navHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule_rounded, color: cs.primary),
              label: strings.navTimetable,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded, color: cs.primary),
              label: strings.navCourses,
            ),
            NavigationDestination(
              icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded, color: cs.primary),
              label: strings.navCalendar,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: cs.primary),
              label: strings.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}
