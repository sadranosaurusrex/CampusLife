import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/widgets/campus_app_bar.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/rtl_progress_bar.dart';
import '../../core/widgets/status_badge.dart';
import '../../providers/app_providers.dart';
import '../common/form_sheets.dart';
import '../courses/course_details_screen.dart';
import '../notifications/notifications_screen.dart';
import '../search/global_search_screen.dart';

/// Figcraft SCR_01_Dashboard (Light & Dark, RTL & LTR).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final activeSem = ref.watch(activeSemesterProvider).value;
    final courses = ref.watch(coursesListProvider).value ?? [];
    final sessions = ref.watch(weeklyTimetableProvider).value ?? [];
    final allAssignments = ref.watch(semesterAssignmentsProvider).value ?? [];
    final urgentTasks = ref.watch(urgentTasksProvider).value ?? [];
    final exams = ref.watch(semesterExamsProvider).value ?? [];
    final events = ref.watch(eventsListProvider).value ?? [];
    final unread = ref.watch(unreadNotificationsCountProvider);

    final now = DateTime.now();
    final todayClasses =
        sessions.where((s) => s.dayOfWeek == now.weekday).toList();
    final upcomingExams =
        exams.where((e) => !e.examDate.isBefore(now)).toList();
    final completedAssignments =
        allAssignments.where((a) => a.isCompleted).length;
    final progressRatio = allAssignments.isEmpty
        ? 0.0
        : completedAssignments / allAssignments.length;
    final upcomingEvents = events
        .where(
          (e) => DateTime.fromMillisecondsSinceEpoch(e.eventDate)
              .isAfter(now.subtract(const Duration(hours: 6))),
        )
        .take(3)
        .toList();

    final firstName = settings.profile.fullName.trim().split(' ').first;
    final greeting = firstName.isEmpty
        ? strings.helloStudent
        : '${strings.helloStudent}، $firstName';

    return Scaffold(
      appBar: CampusTopBar(
        title: greeting,
        subtitle: activeSem?.title ?? strings.semestersTitle,
        unreadCount: unread,
        onSearchTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const GlobalSearchScreen()),
        ),
        onBellTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(coursesListProvider);
          ref.invalidate(weeklyTimetableProvider);
          ref.invalidate(semesterAssignmentsProvider);
        },
        child: ListView(
          padding: AppSpacing.pagePadding,
          children: [
            // Date banner + active semester tag
            Text(
              DateFormatter.formatDate(
                now,
                useJalali: settings.useJalaliCalendar,
                isPersian: settings.isPersian,
                includeWeekday: true,
              ),
              style: context.tt.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.sm),

            // Responsive 2x2 KPI metrics grid (zero RenderFlex overflow at 320dp+)
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - AppSpacing.sm) / 2;
                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _KpiTile(
                      width: cardWidth,
                      icon: Icons.assignment_outlined,
                      tint: cs.primary,
                      label: strings.upcomingTasks,
                      value: PersianUtils.digits(
                        urgentTasks.length,
                        isPersian: settings.isPersian,
                      ),
                      onTap: () => ref.read(mainTabProvider.notifier).setTab(2),
                    ),
                    _KpiTile(
                      width: cardWidth,
                      icon: Icons.schedule_rounded,
                      tint: cs.secondary,
                      label: strings.todaysClasses,
                      value: PersianUtils.digits(
                        todayClasses.length,
                        isPersian: settings.isPersian,
                      ),
                      onTap: () => ref.read(mainTabProvider.notifier).setTab(1),
                    ),
                    _KpiTile(
                      width: cardWidth,
                      icon: Icons.fact_check_outlined,
                      tint: cs.tertiary,
                      label: strings.upcomingExams,
                      value: PersianUtils.digits(
                        upcomingExams.length,
                        isPersian: settings.isPersian,
                      ),
                      onTap: () => ref.read(mainTabProvider.notifier).setTab(3),
                    ),
                    _KpiTile(
                      width: cardWidth,
                      icon: Icons.trending_up_rounded,
                      tint: ext.success,
                      label: strings.averageProgress,
                      value:
                          '${PersianUtils.digits((progressRatio * 100).round(), isPersian: settings.isPersian)}%',
                      extra: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: DirectionalProgressBar(
                          value: progressRatio,
                          color: ext.success,
                          height: 5,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: AppSpacing.lg),

            // Quick Actions strip
            Text(strings.quickActions, style: context.tt.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _QuickActionChip(
                    icon: Icons.add_task_rounded,
                    label: strings.newAssignment,
                    tint: cs.primary,
                    onTap: courses.isEmpty || activeSem == null
                        ? () {
                            if (activeSem != null) {
                              showCourseFormSheet(context, ref, semesterId: activeSem.id);
                            }
                          }
                        : () => showAssignmentFormSheet(context, ref),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _QuickActionChip(
                    icon: Icons.menu_book_rounded,
                    label: strings.newCourse,
                    tint: cs.secondary,
                    onTap: activeSem == null
                        ? null
                        : () => showCourseFormSheet(
                              context,
                              ref,
                              semesterId: activeSem.id,
                            ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _QuickActionChip(
                    icon: Icons.more_time_rounded,
                    label: strings.newClassSlot,
                    tint: cs.tertiary,
                    onTap: courses.isEmpty
                        ? null
                        : () => showSessionFormSheet(context, ref),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _QuickActionChip(
                    icon: Icons.event_available_rounded,
                    label: strings.newEvent,
                    tint: ext.warning,
                    onTap: () => showEventFormSheet(context, ref),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Section 1: Today's Schedule
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    strings.nextClassesSection,
                    style: context.tt.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(mainTabProvider.notifier).setTab(1),
                  child: Text(strings.viewAll),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (todayClasses.isEmpty)
              EmptyStateCard(
                icon: Icons.weekend_outlined,
                title: strings.noClassesToday,
                subtitle: strings.t(
                  'می‌توانید از تب برنامه هفتگی جلسه کلاسی اضافه کنید.',
                  'Add sessions anytime in the Timetable tab.',
                ),
              )
            else
              ...todayClasses.map((s) {
                final accent = AppColors.fromHex(s.colorHex);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: CampusCard(
                    accentColor: accent,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CourseDetailsScreen(courseId: s.courseId),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.courseTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.titleMedium,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${s.classroom} • ${s.instructor}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: s.hasConflict
                                ? ext.warningContainer
                                : cs.surfaceContainerHigh,
                            borderRadius: AppRadius.button,
                          ),
                          child: Text(
                            '${DateFormatter.formatHhMm(s.startTime, isPersian: settings.isPersian)} - ${DateFormatter.formatHhMm(s.endTime, isPersian: settings.isPersian)}',
                            style: context.tt.labelMedium?.copyWith(
                              color: s.hasConflict ? ext.warning : cs.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: AppSpacing.lg),

            // Section 2: Urgent Deadlines
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    strings.urgentDeadlinesSection,
                    style: context.tt.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(mainTabProvider.notifier).setTab(2),
                  child: Text(strings.viewAll),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (urgentTasks.isEmpty)
              EmptyStateCard(
                icon: Icons.task_alt_rounded,
                tintColor: ext.success,
                title: strings.noUrgentDeadlines,
                subtitle: strings.t(
                  'همه تکالیف فعال تکمیل شده‌اند یا مهلت نزدیک ندارند.',
                  'Every active assignment has been completed cleanly.',
                ),
              )
            else
              ...urgentTasks.take(4).map((a) {
                final status = a.statusAt(now);
                final accent = AppColors.fromHex(a.courseColorHex);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: CampusCard(
                    accentColor: accent,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CourseDetailsScreen(
                          courseId: a.courseId,
                          initialTab: 1,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.courseTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.tt.bodySmall?.copyWith(
                                      color: accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    a.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.tt.titleMedium,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            StatusBadge(status: status, compact: true),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 15,
                              color: status == AcademicTaskStatus.overdue
                                  ? cs.error
                                  : cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${DateFormatter.formatShortDate(a.effectiveDeadline, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)} • ${DateFormatter.formatCountdown(a.effectiveDeadline, now, isPersian: settings.isPersian)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.bodySmall?.copyWith(
                                  color: status == AcademicTaskStatus.overdue
                                      ? cs.error
                                      : cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: strings.extendDeadline,
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  showExtendDeadlineSheet(context, ref, assignment: a),
                              icon: Icon(
                                Icons.update_rounded,
                                size: 19,
                                color: ext.warning,
                              ),
                            ),
                            IconButton(
                              tooltip: strings.markCompleted,
                              visualDensity: VisualDensity.compact,
                              onPressed: () => ref
                                  .read(repositoryProvider)
                                  .toggleAssignmentCompletion(a.id, true),
                              icon: Icon(
                                Icons.check_circle_outline_rounded,
                                size: 20,
                                color: ext.success,
                              ),
                            ),
                          ],
                        ),
                        if (a.checklist.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: DirectionalProgressBar(
                                  value: a.checklistProgress,
                                  color: accent,
                                  height: 5,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                PersianUtils.digits(
                                  '${a.doneChecklistCount}/${a.checklist.length}',
                                  isPersian: settings.isPersian,
                                ),
                                style: context.tt.labelSmall,
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: AppSpacing.lg),

            // Section 3: Upcoming Events
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    strings.upcomingEventsSection,
                    style: context.tt.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(mainTabProvider.notifier).setTab(3),
                  child: Text(strings.viewAll),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (upcomingEvents.isEmpty)
              EmptyStateCard(
                icon: Icons.event_note_outlined,
                title: strings.noItemsYet,
                subtitle: strings.t(
                  'رویدادهای دانشجویی، کارگاه‌ها و سمینارها را ثبت کنید.',
                  'Track workshops, seminars, and student club events here.',
                ),
                actionLabel: strings.addEvent,
                onAction: () => showEventFormSheet(context, ref),
              )
            else
              ...upcomingEvents.map((ev) {
                final dt = DateTime.fromMillisecondsSinceEpoch(ev.eventDate);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: CampusCard(
                    onTap: () => showEventFormSheet(context, ref, existing: ev),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: AppRadius.button,
                          ),
                          child: Column(
                            children: [
                              Text(
                                DateFormatter.formatShortDate(
                                  dt,
                                  useJalali: settings.useJalaliCalendar,
                                  isPersian: settings.isPersian,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: context.tt.labelSmall?.copyWith(
                                  color: cs.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ev.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${strings.eventCategoryLabel(ev.category)} • ${ev.location}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => ref
                              .read(repositoryProvider)
                              .toggleEventReminder(ev.id, !ev.hasReminder),
                          icon: Icon(
                            ev.hasReminder
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_off_outlined,
                            color: ev.hasReminder ? cs.primary : cs.onSurfaceVariant,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.width,
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    this.onTap,
    this.extra,
  });

  final double width;
  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: CampusCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(icon, size: 18, color: tint),
                ),
                const Spacer(),
                Text(
                  value,
                  style: context.tt.headlineMedium?.copyWith(color: tint),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.tt.bodySmall,
            ),
            ?extra,
          ],
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Material(
      color: cs.surfaceContainer,
      borderRadius: AppRadius.button,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.button,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.button,
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: onTap != null ? tint : cs.outline),
              const SizedBox(width: 6),
              Text(
                label,
                style: context.tt.labelMedium?.copyWith(
                  color: onTap != null ? cs.onSurface : cs.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
