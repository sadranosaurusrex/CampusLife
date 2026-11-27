import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../core/widgets/rtl_progress_bar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/database/app_database.dart';
import '../../data/models/academic_models.dart';
import '../../providers/app_providers.dart';
import '../common/form_sheets.dart';
import '../common/project_form_sheets.dart';
import '../common/status_ui_helpers.dart';

/// Figcraft SCR_03_CourseDetails (Light & Dark, RTL 4-tab layout):
/// Tabs: نمای کلی | تمرین‌ها | پروژه‌ها | آزمون‌ها
class CourseDetailsScreen extends ConsumerStatefulWidget {
  const CourseDetailsScreen({
    super.key,
    required this.courseId,
    this.initialTab = 0,
    this.isReadOnly = false,
  });

  final int courseId;
  final int initialTab;
  final bool isReadOnly;

  @override
  ConsumerState<CourseDetailsScreen> createState() =>
      _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends ConsumerState<CourseDetailsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
    _tabCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final course = ref.watch(courseByIdProvider(widget.courseId)).value;
    final semesters = ref.watch(allSemestersProvider).value ?? [];
    final sessions = ref.watch(courseSessionsProvider(widget.courseId)).value ?? [];
    final assignments =
        ref.watch(courseAssignmentsProvider(widget.courseId)).value ?? [];
    final projects =
        ref.watch(courseProjectsProvider(widget.courseId)).value ?? [];
    final exams = ref.watch(courseExamsProvider(widget.courseId)).value ?? [];

    if (course == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final parentArchived = semesters
        .where((s) => s.id == course.semesterId)
        .any((s) => s.isArchived);
    final readOnly = widget.isReadOnly || parentArchived;
    final accent = AppColors.fromHex(course.colorHex);

    return Scaffold(
      appBar: AppBar(
        title: Text(course.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (!readOnly)
            IconButton(
              tooltip: strings.editCourse,
              onPressed: () => showCourseFormSheet(
                context,
                ref,
                semesterId: course.semesterId,
                existingRaw: course,
              ),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabCtrl,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: accent,
            labelColor: accent,
            unselectedLabelColor: cs.onSurfaceVariant,
            tabs: [
              Tab(text: strings.tabOverview),
              Tab(
                text:
                    '${strings.tabAssignments} (${PersianUtils.digits(assignments.length, isPersian: settings.isPersian)})',
              ),
              Tab(
                text:
                    '${strings.tabProjects} (${PersianUtils.digits(projects.length, isPersian: settings.isPersian)})',
              ),
              Tab(
                text:
                    '${strings.tabExams} (${PersianUtils.digits(exams.length, isPersian: settings.isPersian)})',
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: readOnly
          ? null
          : _buildTabFab(context, course, _tabCtrl.index, strings),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _OverviewTab(
            course: course,
            accent: accent,
            sessions: sessions,
            assignments: assignments,
            projects: projects,
            exams: exams,
            readOnly: readOnly,
            isPersian: settings.isPersian,
          ),
          _AssignmentsTab(
            course: course,
            accent: accent,
            assignments: assignments,
            readOnly: readOnly,
          ),
          _ProjectsTab(
            course: course,
            accent: accent,
            projects: projects,
            readOnly: readOnly,
          ),
          _ExamsTab(
            course: course,
            accent: accent,
            exams: exams,
            readOnly: readOnly,
          ),
        ],
      ),
    );
  }

  Widget? _buildTabFab(
    BuildContext context,
    Course course,
    int tabIndex,
    AppStrings strings,
  ) {
    switch (tabIndex) {
      case 0:
        return FloatingActionButton.extended(
          heroTag: 'fab_course_details_0',
          onPressed: () => showSessionFormSheet(
            context,
            ref,
            fixedCourseId: course.id,
          ),
          icon: const Icon(Icons.add_rounded),
          label: Text(strings.newClassSlot),
        );
      case 1:
        return FloatingActionButton.extended(
          heroTag: 'fab_course_details_1',
          onPressed: () => showAssignmentFormSheet(
            context,
            ref,
            fixedCourseId: course.id,
          ),
          icon: const Icon(Icons.add_rounded),
          label: Text(strings.addAssignment),
        );
      case 2:
        return FloatingActionButton.extended(
          heroTag: 'fab_course_details_2',
          onPressed: () => showProjectFormSheet(
            context,
            ref,
            courseId: course.id,
          ),
          icon: const Icon(Icons.add_rounded),
          label: Text(strings.addProject),
        );
      case 3:
        return FloatingActionButton.extended(
          heroTag: 'fab_course_details_3',
          onPressed: () => showExamFormSheet(
            context,
            ref,
            courseId: course.id,
          ),
          icon: const Icon(Icons.add_rounded),
          label: Text(strings.addExam),
        );
      default:
        return null;
    }
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({
    required this.course,
    required this.accent,
    required this.sessions,
    required this.assignments,
    required this.projects,
    required this.exams,
    required this.readOnly,
    required this.isPersian,
  });

  final Course course;
  final Color accent;
  final List<TimetableSession> sessions;
  final List<AssignmentDetailModel> assignments;
  final List<ProjectDetailModel> projects;
  final List<ExamDetailModel> exams;
  final bool readOnly;
  final bool isPersian;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final completedHw = assignments.where((a) => a.isCompleted).length;

    return ListView(
      padding: AppSpacing.pagePadding,
      children: [
        // Colored Course Header Banner
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.1),
            borderRadius: AppRadius.card,
            border: Border.all(color: accent.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: AppRadius.chip,
                    ),
                    child: Text(
                      course.code,
                      style: context.tt.labelMedium?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '${PersianUtils.digits(course.credits, isPersian: isPersian)} ${strings.creditsUnit}',
                    style: context.tt.labelMedium?.copyWith(color: accent),
                  ),
                  const Spacer(),
                  if (course.grade != null)
                    Chip(
                      label: Text(
                        '${strings.t('نمره', 'Grade')}: ${PersianUtils.digits(course.grade!, isPersian: isPersian)}',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(course.title, style: context.tt.headlineMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: 4,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_outline_rounded, size: 16, color: accent),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          course.instructor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                  if (course.defaultRoom != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.room_outlined, size: 16, color: accent),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            course.defaultRoom!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.tt.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Quick Course Stats
        CampusCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.courseStats, style: context.tt.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _StatBadge(
                      label: strings.tabAssignments,
                      value: PersianUtils.digits(
                        '$completedHw/${assignments.length}',
                        isPersian: isPersian,
                      ),
                      color: cs.primary,
                    ),
                  ),
                  Expanded(
                    child: _StatBadge(
                      label: strings.tabProjects,
                      value: PersianUtils.digits(
                        projects.length,
                        isPersian: isPersian,
                      ),
                      color: cs.tertiary,
                    ),
                  ),
                  Expanded(
                    child: _StatBadge(
                      label: strings.tabExams,
                      value: PersianUtils.digits(
                        exams.length,
                        isPersian: isPersian,
                      ),
                      color: cs.secondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),
        Text(strings.weeklySessions, style: context.tt.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        if (sessions.isEmpty)
          EmptyStateCard(
            icon: Icons.schedule_outlined,
            title: strings.noItemsYet,
            subtitle: strings.t(
              'جلسات هفتگی این درس را اضافه کنید.',
              'Add weekly class sessions for this course.',
            ),
          )
        else
          ...sessions.map((s) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: CampusCard(
                accentColor: accent,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormatter.weekdayName(
                              s.dayOfWeek,
                              isPersian: isPersian,
                            ),
                            style: context.tt.titleMedium,
                          ),
                          Text(
                            s.classroom,
                            style: context.tt.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${DateFormatter.formatHhMm(s.startTime, isPersian: isPersian)} - ${DateFormatter.formatHhMm(s.endTime, isPersian: isPersian)}',
                      style: context.tt.labelLarge?.copyWith(color: accent),
                    ),
                    if (!readOnly)
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                          color: cs.error,
                        ),
                        onPressed: () =>
                            ref.read(repositoryProvider).deleteSession(s.id),
                      ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 80),
      ],
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: context.tt.headlineMedium?.copyWith(color: color)),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.tt.bodySmall,
        ),
      ],
    );
  }
}

class _AssignmentsTab extends ConsumerWidget {
  const _AssignmentsTab({
    required this.course,
    required this.accent,
    required this.assignments,
    required this.readOnly,
  });

  final Course course;
  final Color accent;
  final List<AssignmentDetailModel> assignments;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final now = DateTime.now();

    if (assignments.isEmpty) {
      return ListView(
        padding: AppSpacing.pagePadding,
        children: [
          EmptyStateCard(
            icon: Icons.assignment_outlined,
            title: strings.noItemsYet,
            subtitle: strings.t(
              'اولین تمرین این درس را با چک‌لیست مراحل ثبت کنید.',
              'Add an assignment with checklist items for this course.',
            ),
            actionLabel: readOnly ? null : strings.addAssignment,
            onAction: readOnly
                ? null
                : () => showAssignmentFormSheet(
                      context,
                      ref,
                      fixedCourseId: course.id,
                    ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: AppSpacing.pagePadding,
      itemCount: assignments.length + 1,
      itemBuilder: (ctx, index) {
        if (index == assignments.length) return const SizedBox(height: 80);
        final a = assignments[index];
        final status = a.statusAt(now);

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: CampusCard(
            accentColor: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!readOnly)
                      Checkbox(
                        value: a.isCompleted,
                        onChanged: (v) => ref
                            .read(repositoryProvider)
                            .toggleAssignmentCompletion(
                              a.id,
                              v ?? false,
                              reminderLeadMinutes: settings.defaultReminderMinutes,
                            ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.title,
                              style: context.tt.titleMedium?.copyWith(
                                decoration: a.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            if (a.description != null) ...[
                              const SizedBox(height: 4),
                              Text(a.description!, style: context.tt.bodySmall),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StatusBadge(status: status, compact: true),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${strings.deadlineLabel}: ${DateFormatter.formatDateTime(a.effectiveDeadline, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)}',
                  style: context.tt.bodySmall?.copyWith(
                    color: status == AcademicTaskStatus.overdue
                        ? cs.error
                        : (status == AcademicTaskStatus.extended
                            ? ext.warning
                            : cs.onSurfaceVariant),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (a.extendedDeadline != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${strings.originalDeadline}: ${DateFormatter.formatShortDate(a.originalDeadline, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)}${a.extensionReason != null ? ' • ${a.extensionReason}' : ''}',
                    style: context.tt.labelSmall?.copyWith(color: ext.warning),
                  ),
                ],
                if (a.checklist.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: DirectionalProgressBar(
                          value: a.checklistProgress,
                          color: accent,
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
                  const SizedBox(height: AppSpacing.xs),
                  ...a.checklist.map(
                    (ci) => InkWell(
                      onTap: readOnly
                          ? null
                          : () => ref
                              .read(repositoryProvider)
                              .toggleChecklistItem(ci.id, !ci.isDone),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Icon(
                              ci.isDone
                                  ? Icons.check_box_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              size: 18,
                              color: ci.isDone ? ext.success : cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                ci.title,
                                style: context.tt.bodySmall?.copyWith(
                                  decoration: ci.isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                if (!readOnly) ...[
                  const Divider(height: 16),
                  Wrap(
                    spacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            showExtendDeadlineSheet(context, ref, assignment: a),
                        icon: Icon(Icons.update_rounded, size: 16, color: ext.warning),
                        label: Text(
                          strings.extendDeadline,
                          style: TextStyle(color: ext.warning),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _promptAddChecklist(context, ref, a.id, strings),
                        icon: const Icon(Icons.playlist_add_rounded, size: 16),
                        label: Text(strings.t('+ چک‌لیست', '+ Item')),
                      ),
                      TextButton.icon(
                        onPressed: () => showAssignmentFormSheet(
                          context,
                          ref,
                          fixedCourseId: course.id,
                          existing: a,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: Text(strings.edit),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            ref.read(repositoryProvider).deleteAssignment(a.id),
                        icon: Icon(Icons.delete_outline_rounded, size: 16, color: cs.error),
                        label: Text(
                          strings.delete,
                          style: TextStyle(color: cs.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _promptAddChecklist(
    BuildContext context,
    WidgetRef ref,
    int assignmentId,
    AppStrings strings,
  ) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.addChecklistItem),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text(strings.add),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (res != null && res.trim().isNotEmpty) {
      await ref.read(repositoryProvider).addChecklistItem(assignmentId, res);
    }
  }
}

class _ProjectsTab extends ConsumerWidget {
  const _ProjectsTab({
    required this.course,
    required this.accent,
    required this.projects,
    required this.readOnly,
  });

  final Course course;
  final Color accent;
  final List<ProjectDetailModel> projects;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final now = DateTime.now();

    if (projects.isEmpty) {
      return ListView(
        padding: AppSpacing.pagePadding,
        children: [
          EmptyStateCard(
            icon: Icons.layers_outlined,
            title: strings.noItemsYet,
            subtitle: strings.t(
              'پروژه‌های درسی و فازهای اجرایی آن‌ها را تعریف کنید.',
              'Track multi-phase projects and subtasks here.',
            ),
            actionLabel: readOnly ? null : strings.addProject,
            onAction: readOnly
                ? null
                : () => showProjectFormSheet(context, ref, courseId: course.id),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: AppSpacing.pagePadding,
      itemCount: projects.length + 1,
      itemBuilder: (ctx, index) {
        if (index == projects.length) return const SizedBox(height: 80);
        final pr = projects[index];
        final status = pr.statusAt(now);

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: CampusCard(
            accentColor: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(pr.title, style: context.tt.titleMedium)),
                    const SizedBox(width: AppSpacing.xs),
                    StatusBadge(status: status, compact: true),
                    if (!readOnly)
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded, size: 19, color: cs.error),
                        onPressed: () =>
                            ref.read(repositoryProvider).deleteProject(pr.id),
                      ),
                  ],
                ),
                if (pr.description != null) ...[
                  const SizedBox(height: 4),
                  Text(pr.description!, style: context.tt.bodySmall),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: DirectionalProgressBar(
                        value: pr.overallProgress,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '${PersianUtils.digits((pr.overallProgress * 100).round(), isPersian: settings.isPersian)}%',
                      style: context.tt.labelMedium?.copyWith(color: accent),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...pr.phases.map((ph) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLow,
                      borderRadius: AppRadius.button,
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (!readOnly)
                              Checkbox(
                                value: ph.isCompleted,
                                onChanged: (v) => ref
                                    .read(repositoryProvider)
                                    .togglePhaseCompletion(ph.id, v ?? false),
                              ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ph.title,
                                    style: context.tt.bodyLarge?.copyWith(
                                      decoration: ph.isCompleted
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  Text(
                                    DateFormatter.formatShortDate(
                                      ph.deadline,
                                      useJalali: settings.useJalaliCalendar,
                                      isPersian: settings.isPersian,
                                    ),
                                    style: context.tt.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            if (!readOnly)
                              IconButton(
                                tooltip: strings.addSubtask,
                                icon: const Icon(Icons.add_task_rounded, size: 18),
                                onPressed: () =>
                                    _promptAddSubtask(context, ref, ph.id, strings),
                              ),
                          ],
                        ),
                        ...ph.tasks.map((t) {
                          return InkWell(
                            onTap: readOnly
                                ? null
                                : () => ref
                                    .read(repositoryProvider)
                                    .toggleProjectTask(t.id, !t.isCompleted),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 12,
                                top: 3,
                                bottom: 3,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    t.isCompleted
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 16,
                                    color: t.isCompleted
                                        ? ext.success
                                        : cs.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      t.title,
                                      style: context.tt.bodySmall?.copyWith(
                                        decoration: t.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                }),
                if (!readOnly)
                  TextButton.icon(
                    onPressed: () => showProjectPhaseFormSheet(
                      context,
                      ref,
                      projectId: pr.id,
                      nextPhaseNumber: pr.phases.length + 1,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(strings.addPhase),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _promptAddSubtask(
    BuildContext context,
    WidgetRef ref,
    int phaseId,
    AppStrings strings,
  ) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.addSubtask),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text(strings.add),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (res != null && res.trim().isNotEmpty) {
      await ref.read(repositoryProvider).addProjectTask(phaseId, res);
    }
  }
}

class _ExamsTab extends ConsumerWidget {
  const _ExamsTab({
    required this.course,
    required this.accent,
    required this.exams,
    required this.readOnly,
  });

  final Course course;
  final Color accent;
  final List<ExamDetailModel> exams;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final now = DateTime.now();

    if (exams.isEmpty) {
      return ListView(
        padding: AppSpacing.pagePadding,
        children: [
          EmptyStateCard(
            icon: Icons.fact_check_outlined,
            title: strings.noItemsYet,
            subtitle: strings.t(
              'تاریخ آزمون‌های میان‌ترم، پایان‌ترم و کوییز را ثبت کنید.',
              'Record midterm, final, and quiz schedules with prep tracking.',
            ),
            actionLabel: readOnly ? null : strings.addExam,
            onAction: readOnly
                ? null
                : () => showExamFormSheet(context, ref, courseId: course.id),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: AppSpacing.pagePadding,
      itemCount: exams.length + 1,
      itemBuilder: (ctx, index) {
        if (index == exams.length) return const SizedBox(height: 80);
        final ex = exams[index];

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: CampusCard(
            accentColor: accent,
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
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        formatExamTypeLabel(strings, ex.examType),
                        style: context.tt.labelMedium?.copyWith(color: accent),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        DateFormatter.formatCountdown(
                          ex.examDate,
                          now,
                          isPersian: settings.isPersian,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.labelMedium?.copyWith(color: cs.primary),
                      ),
                    ),
                    if (!readOnly) ...[
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        onPressed: () => showExamFormSheet(
                          context,
                          ref,
                          courseId: course.id,
                          existing: ex,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded, size: 19, color: cs.error),
                        onPressed: () =>
                            ref.read(repositoryProvider).deleteExam(ex.id),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  ex.title ?? '${course.title} - ${formatExamTypeLabel(strings, ex.examType)}',
                  style: context.tt.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateFormatter.formatDateTime(ex.examDate, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)} • ${ex.classroom}${ex.seatNumber != null ? ' (${strings.seatNumber}: ${ex.seatNumber})' : ''}',
                  style: context.tt.bodySmall,
                ),
                if (ex.topics != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${strings.examTopics}: ${ex.topics}',
                    style: context.tt.bodySmall,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(strings.prepLevel, style: context.tt.labelMedium),
                    Text(
                      '${PersianUtils.digits(ex.prepPercent, isPersian: settings.isPersian)}%',
                      style: context.tt.labelLarge?.copyWith(color: accent),
                    ),
                  ],
                ),
                if (!readOnly)
                  Slider(
                    value: ex.prepPercent.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 20,
                    activeColor: accent,
                    onChanged: (val) => ref
                        .read(repositoryProvider)
                        .updateExamPrepPercent(ex.id, val.round()),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: DirectionalProgressBar(
                      value: ex.prepPercent / 100,
                      color: accent,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
