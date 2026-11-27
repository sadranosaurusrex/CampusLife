import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart' hide DateFormatter;
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/widgets/campus_app_bar.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/campus_segmented_bar.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/database/app_database.dart';
import '../../data/models/academic_models.dart';
import '../../providers/app_providers.dart';
import '../common/form_sheets.dart';
import '../courses/course_details_screen.dart';
import '../notifications/notifications_screen.dart';
import '../search/global_search_screen.dart';

/// Figcraft SCR_05_Calendar_Events (Light & Dark, RTL & LTR):
/// Monthly/Weekly view toggle, Jalali/Gregorian inline switcher, activity filter chips,
/// day activity agenda with deep links + Event CRUD.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _selectedDate = DateTime.now();
  DateTime _monthCursor = DateTime.now();
  bool _isMonthly = true;
  CalendarActivityKind? _filterKind;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final allItems = ref.watch(calendarActivitiesProvider);
    final events = ref.watch(eventsListProvider).value ?? [];
    final unread = ref.watch(unreadNotificationsCountProvider);

    final filteredItems = _filterKind == null
        ? allItems
        : allItems.where((it) => it.kind == _filterKind).toList();

    final dayItems = filteredItems
        .where((it) => DateFormatter.isSameDay(it.date, _selectedDate))
        .toList();

    return Scaffold(
      appBar: CampusTopBar(
        title: strings.calendarTitle,
        subtitle: DateFormatter.formatMonthYear(
          _monthCursor,
          useJalali: settings.useJalaliCalendar,
          isPersian: settings.isPersian,
        ),
        unreadCount: unread,
        onSearchTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const GlobalSearchScreen()),
        ),
        onBellTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_calendar',
        onPressed: () => showEventFormSheet(
          context,
          ref,
          initialDate: _selectedDate,
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.newEvent),
      ),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          // Mode & Calendar System Switchers (overflow-proof down to 320dp)
          Row(
            children: [
              Expanded(
                child: CampusSegmentedBar<bool>(
                  selected: _isMonthly,
                  items: [
                    SegmentItem(value: true, label: strings.monthlyView),
                    SegmentItem(value: false, label: strings.weeklyView),
                  ],
                  onChanged: (v) => setState(() => _isMonthly = v),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: CampusSegmentedBar<bool>(
                  selected: settings.useJalaliCalendar,
                  items: [
                    SegmentItem(value: true, label: strings.jalaliMode),
                    SegmentItem(value: false, label: strings.gregorianMode),
                  ],
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setUseJalali(v),
                ),
              ),
              const SizedBox(width: 4),
              TextButton(
                onPressed: () => setState(() {
                  final today = DateTime.now();
                  _selectedDate = today;
                  _monthCursor = today;
                }),
                child: Text(strings.goToToday),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Activity Grid Card
          CampusCard(
            child: _isMonthly
                ? _buildMonthlyGrid(
                    context,
                    items: filteredItems,
                    useJalali: settings.useJalaliCalendar,
                    isPersian: settings.isPersian,
                    weekStartDay: settings.weekStartDay,
                  )
                : _buildWeeklyStrip(
                    context,
                    items: filteredItems,
                    useJalali: settings.useJalaliCalendar,
                    isPersian: settings.isPersian,
                    weekStartDay: settings.weekStartDay,
                  ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Type Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(strings.all, null),
                _filterChip(strings.tabAssignments, CalendarActivityKind.assignment),
                _filterChip(strings.tabProjects, CalendarActivityKind.projectPhase),
                _filterChip(strings.tabExams, CalendarActivityKind.exam),
                _filterChip(strings.eventsFilter, CalendarActivityKind.event),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          Text(
            DateFormatter.formatDate(
              _selectedDate,
              useJalali: settings.useJalaliCalendar,
              isPersian: settings.isPersian,
              includeWeekday: true,
            ),
            style: context.tt.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),

          if (dayItems.isEmpty)
            EmptyStateCard(
              icon: Icons.event_busy_outlined,
              title: strings.t('رویدادی در این روز ثبت نشده', 'No deadlines or events on this day'),
              subtitle: strings.t(
                'روز دیگری را انتخاب کنید یا رویداد جدید بسازید.',
                'Select another day on the grid or add a campus event.',
              ),
              actionLabel: strings.addEvent,
              onAction: () =>
                  showEventFormSheet(context, ref, initialDate: _selectedDate),
            )
          else
            ...dayItems.map((it) => _buildAgendaTile(context, it, events, settings.isPersian)),

          const SizedBox(height: AppSpacing.lg),
          // Separate Quick Campus Events Section below agenda for direct event management
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(strings.eventsFilter, style: context.tt.titleLarge),
              TextButton.icon(
                onPressed: () =>
                    showEventFormSheet(context, ref, initialDate: _selectedDate),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(strings.addEvent),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (events.isEmpty)
            Text(strings.noItemsYet, style: context.tt.bodySmall)
          else
            ...events.map((ev) {
              final dt = DateTime.fromMillisecondsSinceEpoch(ev.eventDate);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: CampusCard(
                  onTap: () => showEventFormSheet(context, ref, existing: ev),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ev.title, style: context.tt.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${DateFormatter.formatDateTime(dt, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)} • ${ev.location}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          ev.hasReminder
                              ? Icons.notifications_active_rounded
                              : Icons.notifications_none_rounded,
                          color: ev.hasReminder ? cs.primary : cs.onSurfaceVariant,
                          size: 20,
                        ),
                        onPressed: () => ref
                            .read(repositoryProvider)
                            .toggleEventReminder(ev.id, !ev.hasReminder),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded, color: cs.error, size: 20),
                        onPressed: () =>
                            ref.read(repositoryProvider).deleteEvent(ev.id),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _filterChip(String label, CalendarActivityKind? kind) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
      child: ChoiceChip(
        label: Text(label),
        selected: _filterKind == kind,
        onSelected: (_) => setState(() => _filterKind = kind),
      ),
    );
  }

  Widget _buildMonthlyGrid(
    BuildContext context, {
    required List<CalendarActivityItem> items,
    required bool useJalali,
    required bool isPersian,
    required int weekStartDay,
  }) {
    final cs = context.cs;
    final days = DateFormatter.monthDays(_monthCursor, useJalali: useJalali);
    final orderedWeekdays = DateFormatter.orderedWeekdays(weekStartDay);
    final firstWd = days.first.weekday;
    final leadingBlanks = orderedWeekdays.indexOf(firstWd).clamp(0, 6);

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() {
                _monthCursor = DateFormatter.addMonths(
                  _monthCursor,
                  -1,
                  useJalali: useJalali,
                );
              }),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                DateFormatter.formatMonthYear(
                  _monthCursor,
                  useJalali: useJalali,
                  isPersian: isPersian,
                ),
                textAlign: TextAlign.center,
                style: context.tt.titleMedium,
              ),
            ),
            IconButton(
              onPressed: () => setState(() {
                _monthCursor = DateFormatter.addMonths(
                  _monthCursor,
                  1,
                  useJalali: useJalali,
                );
              }),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: orderedWeekdays.map((wd) {
            return Expanded(
              child: Center(
                child: Text(
                  DateFormatter.weekdayName(wd, isPersian: isPersian, short: true),
                  style: context.tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.xs),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: leadingBlanks + days.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemBuilder: (ctx, idx) {
            if (idx < leadingBlanks) return const SizedBox.shrink();
            final dt = days[idx - leadingBlanks];
            final dayNum = useJalali ? Jalali.fromDateTime(dt).day : dt.day;
            final isSelected = DateFormatter.isSameDay(dt, _selectedDate);
            final isToday = DateFormatter.isSameDay(dt, DateTime.now());
            final dayDots = items
                .where((it) => DateFormatter.isSameDay(it.date, dt))
                .take(3)
                .toList();

            return InkWell(
              onTap: () => setState(() => _selectedDate = dt),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected
                      ? cs.primary
                      : (isToday ? cs.primaryContainer : Colors.transparent),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      PersianUtils.digits(dayNum, isPersian: isPersian),
                      style: context.tt.bodyMedium?.copyWith(
                        color: isSelected
                            ? cs.onPrimary
                            : (isToday ? cs.onPrimaryContainer : cs.onSurface),
                        fontWeight: isSelected || isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: dayDots
                          .map(
                            (d) => Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? cs.onPrimary
                                    : AppColors.fromHex(d.colorHex),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeeklyStrip(
    BuildContext context, {
    required List<CalendarActivityItem> items,
    required bool useJalali,
    required bool isPersian,
    required int weekStartDay,
  }) {
    final cs = context.cs;
    final ordered = DateFormatter.orderedWeekdays(weekStartDay);
    final offsetFromStart = ordered.indexOf(_selectedDate.weekday);
    final startOfWeek = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    ).subtract(Duration(days: offsetFromStart < 0 ? 0 : offsetFromStart));
    final weekDays = List.generate(7, (i) => startOfWeek.add(Duration(days: i)));

    return Row(
      children: weekDays.map((dt) {
        final dayNum = useJalali ? Jalali.fromDateTime(dt).day : dt.day;
        final isSelected = DateFormatter.isSameDay(dt, _selectedDate);
        final hasItems = items.any((it) => DateFormatter.isSameDay(it.date, dt));

        return Expanded(
          child: InkWell(
            onTap: () => setState(() => _selectedDate = dt),
            borderRadius: AppRadius.button,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? cs.primary : cs.surfaceContainerLow,
                borderRadius: AppRadius.button,
              ),
              child: Column(
                children: [
                  Text(
                    DateFormatter.weekdayName(
                      dt.weekday,
                      isPersian: isPersian,
                      short: true,
                    ),
                    style: context.tt.labelSmall?.copyWith(
                      color: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    PersianUtils.digits(dayNum, isPersian: isPersian),
                    style: context.tt.titleMedium?.copyWith(
                      color: isSelected ? cs.onPrimary : cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasItems
                          ? (isSelected ? cs.onPrimary : cs.primary)
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAgendaTile(
    BuildContext context,
    CalendarActivityItem item,
    List<Event> events,
    bool isPersian,
  ) {
    final accent = AppColors.fromHex(item.colorHex);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: CampusCard(
        accentColor: accent,
        onTap: () {
          if (item.kind == CalendarActivityKind.event) {
            final match = events.where((e) => e.id == item.id).firstOrNull;
            if (match != null) {
              showEventFormSheet(context, ref, existing: match);
            }
          } else if (item.courseId != null) {
            final tab = switch (item.kind) {
              CalendarActivityKind.assignment => 1,
              CalendarActivityKind.projectPhase => 2,
              CalendarActivityKind.exam => 3,
              _ => 0,
            };
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CourseDetailsScreen(
                  courseId: item.courseId!,
                  initialTab: tab,
                ),
              ),
            );
          }
        },
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: context.tt.titleMedium),
                  const SizedBox(height: 3),
                  Text(
                    '${item.subtitle} • ${DateFormatter.formatTime(item.date, isPersian: isPersian)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.bodySmall,
                  ),
                ],
              ),
            ),
            if (item.status != null) StatusBadge(status: item.status!, compact: true),
          ],
        ),
      ),
    );
  }
}
