import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../providers/app_providers.dart';
import '../courses/course_details_screen.dart';

/// Figcraft SCR_07_Notifications (Light & Dark, RTL & LTR).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final items = ref.watch(notificationsListProvider).value ?? [];
    final visible =
        _unreadOnly ? items.where((n) => !n.isRead).toList() : items;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.notificationsTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (items.any((n) => !n.isRead))
            IconButton(
              tooltip: strings.markAllRead,
              onPressed: () =>
                  ref.read(repositoryProvider).markAllNotificationsRead(),
              icon: const Icon(Icons.done_all_rounded),
            ),
          if (items.any((n) => n.isRead))
            IconButton(
              tooltip: strings.clearRead,
              onPressed: () =>
                  ref.read(repositoryProvider).clearReadNotifications(),
              icon: const Icon(Icons.cleaning_services_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: Text(strings.all),
                  selected: !_unreadOnly,
                  onSelected: (_) => setState(() => _unreadOnly = false),
                ),
                ChoiceChip(
                  label: Text(strings.unreadOnly),
                  selected: _unreadOnly,
                  onSelected: (_) => setState(() => _unreadOnly = true),
                ),
                if (items.any((n) => !n.isRead))
                  ActionChip(
                    avatar: const Icon(Icons.done_all_rounded, size: 16),
                    label: Text(strings.markAllRead),
                    onPressed: () =>
                        ref.read(repositoryProvider).markAllNotificationsRead(),
                  ),
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? ListView(
                    padding: AppSpacing.pagePadding,
                    children: [
                      EmptyStateCard(
                        icon: Icons.notifications_none_rounded,
                        title: strings.noNotifications,
                        subtitle: strings.t(
                          'یادآور تمرین‌ها، آزمون‌ها و رویدادها اینجا نمایش داده می‌شوند.',
                          'Reminders for upcoming tasks, exams, and events appear here.',
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: AppSpacing.pagePadding,
                    itemCount: visible.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (ctx, idx) {
                      final n = visible[idx];
                      final dt = DateTime.fromMillisecondsSinceEpoch(n.scheduledAt);
                      final icon = switch (n.entityType) {
                        'assignment' => Icons.assignment_outlined,
                        'exam' => Icons.fact_check_outlined,
                        'event' => Icons.event_outlined,
                        _ => Icons.notifications_active_outlined,
                      };
                      return CampusCard(
                        backgroundColor:
                            n.isRead ? cs.surfaceContainer : cs.primaryContainer.withValues(alpha: 0.35),
                        borderColor: n.isRead ? cs.outlineVariant : cs.primary.withValues(alpha: 0.4),
                        onTap: () async {
                          await ref
                              .read(repositoryProvider)
                              .markNotificationRead(n.id);
                          if (!context.mounted) return;
                          if (n.courseId != null) {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => CourseDetailsScreen(
                                  courseId: n.courseId!,
                                  initialTab: n.entityType == 'exam' ? 3 : 1,
                                ),
                              ),
                            );
                          } else if (n.entityType == 'event') {
                            ref.read(mainTabProvider.notifier).setTab(3);
                            Navigator.of(context).pop();
                          }
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: Icon(icon, color: cs.primary, size: 20),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          style: context.tt.titleMedium,
                                        ),
                                      ),
                                      if (!n.isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: cs.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(n.body, style: context.tt.bodySmall),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormatter.formatDateTime(
                                      dt,
                                      useJalali: settings.useJalaliCalendar,
                                      isPersian: settings.isPersian,
                                    ),
                                    style: context.tt.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
