import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/utils/schedule_conflict.dart';
import '../../core/widgets/campus_app_bar.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../data/models/academic_models.dart';
import '../../providers/app_providers.dart';
import '../common/form_sheets.dart';
import '../courses/course_details_screen.dart';
import '../notifications/notifications_screen.dart';
import '../search/global_search_screen.dart';

/// Figcraft SCR_04_Timetable (Light & Dark, RTL & LTR):
/// 7-day selector strip, overlap alert banner, current-time bar, session cards.
class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  late int _selectedWeekday;

  @override
  void initState() {
    super.initState();
    _selectedWeekday = DateTime.now().weekday;
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final activeSem = ref.watch(activeSemesterProvider).value;
    final courses = ref.watch(coursesListProvider).value ?? [];
    final allSessions = ref.watch(weeklyTimetableProvider).value ?? [];
    final unread = ref.watch(unreadNotificationsCountProvider);

    final orderedDays = DateFormatter.orderedWeekdays(settings.weekStartDay);
    final daySessions =
        allSessions.where((s) => s.dayOfWeek == _selectedWeekday).toList();
    final dayHasConflicts = daySessions.any((s) => s.hasConflict);
    final allConflictCount = allSessions.where((s) => s.hasConflict).length;

    final now = DateTime.now();
    final isSelectedToday = _selectedWeekday == now.weekday;
    final nowMinutes = now.hour * 60 + now.minute;

    return Scaffold(
      appBar: CampusTopBar(
        title: strings.timetableTitle,
        subtitle: activeSem?.title,
        unreadCount: unread,
        onSearchTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const GlobalSearchScreen()),
        ),
        onBellTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
        ),
      ),
      floatingActionButton: courses.isEmpty
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab_timetable',
              onPressed: () => showSessionFormSheet(
                context,
                ref,
                initialDayOfWeek: _selectedWeekday,
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(strings.newClassSlot),
            ),
      body: Column(
        children: [
          // 7-day weekly selector strip
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(bottom: BorderSide(color: cs.outlineVariant)),
            ),
            child: Row(
              children: orderedDays.map((wd) {
                final count = allSessions.where((s) => s.dayOfWeek == wd).length;
                final hasDayConflict =
                    allSessions.any((s) => s.dayOfWeek == wd && s.hasConflict);
                final selected = wd == _selectedWeekday;
                final isToday = wd == now.weekday;

                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedWeekday = wd),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? cs.primary
                            : (isToday ? cs.primaryContainer : cs.surfaceContainerLow),
                        borderRadius: AppRadius.button,
                        border: Border.all(
                          color: hasDayConflict && !selected
                              ? ext.warning
                              : (selected ? cs.primary : cs.outlineVariant),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormatter.weekdayName(
                              wd,
                              isPersian: settings.isPersian,
                              short: true,
                            ),
                            maxLines: 1,
                            style: context.tt.labelMedium?.copyWith(
                              color: selected
                                  ? cs.onPrimary
                                  : (isToday ? cs.onPrimaryContainer : cs.onSurface),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected
                                  ? cs.onPrimary.withValues(alpha: 0.2)
                                  : (count > 0
                                      ? cs.surfaceContainerHigh
                                      : Colors.transparent),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              count > 0
                                  ? PersianUtils.digits(
                                      count,
                                      isPersian: settings.isPersian,
                                    )
                                  : '-',
                              style: context.tt.labelSmall?.copyWith(
                                color: selected ? cs.onPrimary : cs.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          Expanded(
            child: ListView(
              padding: AppSpacing.pagePadding,
              children: [
                if (allConflictCount > 0 && dayHasConflicts)
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: ext.warningContainer,
                      borderRadius: AppRadius.button,
                      border: Border.all(color: ext.warning),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: ext.warning),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            strings.overlapWarningTitle,
                            style: context.tt.labelLarge?.copyWith(color: ext.warning),
                          ),
                        ),
                      ],
                    ),
                  ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormatter.weekdayName(
                        _selectedWeekday,
                        isPersian: settings.isPersian,
                      ),
                      style: context.tt.titleLarge,
                    ),
                    if (isSelectedToday)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: cs.errorContainer,
                          borderRadius: AppRadius.chip,
                        ),
                        child: Text(
                          '${strings.nowIndicator}: ${DateFormatter.formatTime(now, isPersian: settings.isPersian)}',
                          style: context.tt.labelSmall?.copyWith(
                            color: cs.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                if (daySessions.isEmpty)
                  EmptyStateCard(
                    icon: Icons.event_available_outlined,
                    title: strings.t(
                      'در این روز کلاسی ثبت نشده است',
                      'No classes scheduled on this day',
                    ),
                    subtitle: strings.t(
                      'برنامه این روز آزاد است یا می‌توانید جلسه کلاسی جدید اضافه کنید.',
                      'Enjoy your free day or tap below to add a class session.',
                    ),
                    actionLabel: courses.isEmpty ? null : strings.addSession,
                    onAction: courses.isEmpty
                        ? null
                        : () => showSessionFormSheet(
                              context,
                              ref,
                              initialDayOfWeek: _selectedWeekday,
                            ),
                  )
                else
                  ..._buildDayTimeline(
                    context,
                    ref,
                    daySessions,
                    isToday: isSelectedToday,
                    nowMinutes: nowMinutes,
                    isPersian: settings.isPersian,
                  ),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDayTimeline(
    BuildContext context,
    WidgetRef ref,
    List<TimetableSessionDetail> sessions, {
    required bool isToday,
    required int nowMinutes,
    required bool isPersian,
  }) {
    final cs = context.cs;
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final widgets = <Widget>[];
    var insertedNowLine = false;

    for (final s in sessions) {
      final startMins = ScheduleConflictUtils.parseMinutes(s.startTime);
      if (isToday && !insertedNowLine && nowMinutes <= startMins) {
        widgets.add(_NowDivider(time: DateTime.now(), isPersian: isPersian));
        insertedNowLine = true;
      }

      final accent = AppColors.fromHex(s.colorHex);
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: CampusCard(
            accentColor: accent,
            borderColor: s.hasConflict ? ext.warning : null,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CourseDetailsScreen(courseId: s.courseId),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: AppRadius.sm > 0
                            ? BorderRadius.circular(AppRadius.sm)
                            : null,
                      ),
                      child: Text(
                        '${DateFormatter.formatHhMm(s.startTime, isPersian: isPersian)} - ${DateFormatter.formatHhMm(s.endTime, isPersian: isPersian)}',
                        style: context.tt.labelMedium?.copyWith(color: accent),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    if (s.hasConflict)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ext.warningContainer,
                          borderRadius: AppRadius.chip,
                        ),
                        child: Text(
                          strings.t('تداخل', 'Conflict'),
                          style: context.tt.labelSmall?.copyWith(
                            color: ext.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        color: cs.onSurfaceVariant,
                      ),
                      onSelected: (action) async {
                        if (action == 'edit') {
                          await showSessionFormSheet(context, ref, existing: s);
                        } else if (action == 'delete') {
                          await ref.read(repositoryProvider).deleteSession(s.id);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'edit', child: Text(strings.edit)),
                        PopupMenuItem(value: 'delete', child: Text(strings.delete)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  s.courseTitle,
                  style: context.tt.titleMedium,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${s.classroom} • ${s.instructor}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.bodySmall,
                      ),
                    ),
                    Text(
                      s.courseCode,
                      style: context.tt.labelSmall?.copyWith(color: accent),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (isToday && !insertedNowLine) {
      widgets.add(_NowDivider(time: DateTime.now(), isPersian: isPersian));
    }

    return widgets;
  }
}

class _NowDivider extends StatelessWidget {
  const _NowDivider({required this.time, required this.isPersian});

  final DateTime time;
  final bool isPersian;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: cs.error, shape: BoxShape.circle),
          ),
          Expanded(
            child: Container(height: 1.5, color: cs.error),
          ),
          const SizedBox(width: 6),
          Text(
            '${strings.nowIndicator} ${DateFormatter.formatTime(time, isPersian: isPersian)}',
            style: context.tt.labelSmall?.copyWith(
              color: cs.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
