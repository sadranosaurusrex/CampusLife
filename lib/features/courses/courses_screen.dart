import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/widgets/campus_app_bar.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../providers/app_providers.dart';
import '../common/form_sheets.dart';
import '../notifications/notifications_screen.dart';
import '../search/global_search_screen.dart';
import 'course_details_screen.dart';

enum _CourseFilter { all, withTasks, withExams }

/// Figcraft SCR_02_Courses (Light & Dark, RTL & LTR).
class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  _CourseFilter _filter = _CourseFilter.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final activeSem = ref.watch(activeSemesterProvider).value;
    final courses = ref.watch(coursesListProvider).value ?? [];
    final unread = ref.watch(unreadNotificationsCountProvider);

    final query = PersianUtils.normalizeSearch(_searchCtrl.text);
    final filtered = courses.where((c) {
      if (_filter == _CourseFilter.withTasks &&
          c.pendingAssignments == 0 &&
          c.activeProjects == 0) {
        return false;
      }
      if (_filter == _CourseFilter.withExams && c.upcomingExams == 0) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay = PersianUtils.normalizeSearch(
          '${c.title} ${c.code} ${c.instructor}',
        );
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    final totalCredits = courses.fold<int>(0, (sum, c) => sum + c.credits);

    return Scaffold(
      appBar: CampusTopBar(
        title: strings.coursesTitle,
        subtitle: activeSem != null
            ? '${activeSem.title} • ${PersianUtils.digits(totalCredits, isPersian: settings.isPersian)} ${strings.creditsUnit}'
            : null,
        unreadCount: unread,
        onSearchTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const GlobalSearchScreen()),
        ),
        onBellTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
        ),
      ),
      floatingActionButton: activeSem == null
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab_courses',
              onPressed: () => showCourseFormSheet(
                context,
                ref,
                semesterId: activeSem.id,
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(strings.newCourse),
            ),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: strings.t(
                'فیلتر بر اساس نام درس، کد یا استاد...',
                'Filter by course title, code, or instructor...',
              ),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(strings.all),
                  selected: _filter == _CourseFilter.all,
                  onSelected: (_) => setState(() => _filter = _CourseFilter.all),
                ),
                const SizedBox(width: AppSpacing.xs),
                ChoiceChip(
                  label: Text(strings.t('دارای تمرین/پروژه فعال', 'Active Tasks')),
                  selected: _filter == _CourseFilter.withTasks,
                  onSelected: (_) =>
                      setState(() => _filter = _CourseFilter.withTasks),
                ),
                const SizedBox(width: AppSpacing.xs),
                ChoiceChip(
                  label: Text(strings.t('دارای آزمون پیش‌رو', 'Upcoming Exams')),
                  selected: _filter == _CourseFilter.withExams,
                  onSelected: (_) =>
                      setState(() => _filter = _CourseFilter.withExams),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          if (activeSem == null)
            EmptyStateCard(
              icon: Icons.school_outlined,
              title: strings.t('هیچ نیم‌سال فعالی وجود ندارد', 'No Active Semester'),
              subtitle: strings.t(
                'از بخش پروفایل -> مدیریت نیم‌سال‌ها یک نیم‌سال جدید ایجاد کنید.',
                'Open Profile -> Semesters to create a new active semester.',
              ),
            )
          else if (filtered.isEmpty)
            EmptyStateCard(
              icon: Icons.menu_book_outlined,
              title: strings.emptyCoursesTitle,
              subtitle: strings.emptyCoursesBody,
              actionLabel: strings.addCourse,
              onAction: () =>
                  showCourseFormSheet(context, ref, semesterId: activeSem.id),
            )
          else
            ...filtered.map((c) {
              final accent = AppColors.fromHex(c.colorHex);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: CampusCard(
                  accentColor: accent,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CourseDetailsScreen(courseId: c.id),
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
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              c.code,
                              style: context.tt.labelMedium?.copyWith(color: accent),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${PersianUtils.digits(c.credits, isPersian: settings.isPersian)} ${strings.creditsUnit}',
                            style: context.tt.bodySmall,
                          ),
                          const Spacer(),
                          PopupMenuButton<String>(
                            icon: Icon(
                              Icons.more_vert_rounded,
                              size: 20,
                              color: cs.onSurfaceVariant,
                            ),
                            onSelected: (action) async {
                              if (action == 'edit') {
                                await showCourseFormSheet(
                                  context,
                                  ref,
                                  semesterId: c.semesterId,
                                  existing: c,
                                );
                              } else if (action == 'delete') {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(strings.deleteConfirmTitle),
                                    content: Text(strings.deleteConfirmBody),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx, false),
                                        child: Text(strings.cancel),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: Text(strings.delete),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true) {
                                  await ref.read(repositoryProvider).deleteCourse(c.id);
                                }
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(value: 'edit', child: Text(strings.edit)),
                              PopupMenuItem(value: 'delete', child: Text(strings.delete)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(c.title, style: context.tt.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        '${c.instructor}${c.nextSessionLabel != null ? ' • ${c.nextSessionLabel}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          _MiniMetricPill(
                            icon: Icons.assignment_outlined,
                            text:
                                '${PersianUtils.digits(c.pendingAssignments, isPersian: settings.isPersian)} ${strings.tabAssignments}',
                          ),
                          _MiniMetricPill(
                            icon: Icons.layers_outlined,
                            text:
                                '${PersianUtils.digits(c.activeProjects, isPersian: settings.isPersian)} ${strings.tabProjects}',
                          ),
                          _MiniMetricPill(
                            icon: Icons.fact_check_outlined,
                            text:
                                '${PersianUtils.digits(c.upcomingExams, isPersian: settings.isPersian)} ${strings.tabExams}',
                          ),
                        ],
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
}

class _MiniMetricPill extends StatelessWidget {
  const _MiniMetricPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: AppRadius.chip,
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: cs.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(text, style: context.tt.labelSmall),
        ],
      ),
    );
  }
}
