import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/date_time_picker_row.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../data/database/app_database.dart';
import '../../providers/app_providers.dart';
import '../courses/course_details_screen.dart';

/// Figcraft SCR_08_Semesters & SCR_Sup_05_EndSemesterConfirmModal:
/// Manages active semester lifecycle, read-only archives, and GPA summary.
class SemesterManagementScreen extends ConsumerWidget {
  const SemesterManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final semesters = ref.watch(allSemestersProvider).value ?? [];
    final activeSem = semesters.where((s) => !s.isArchived).firstOrNull;
    final archived = semesters.where((s) => s.isArchived).toList();

    return Scaffold(
      appBar: AppBar(title: Text(strings.semestersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_semesters',
        onPressed: () => _showCreateSemesterDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.createNewSemester),
      ),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          if (activeSem == null)
            EmptyStateCard(
              icon: Icons.school_outlined,
              title: strings.t('هیچ نیم‌سال فعالی وجود ندارد', 'No Active Semester'),
              subtitle: strings.t(
                'برای ثبت دروس و برنامه هفتگی، یک نیم‌سال جدید ایجاد کنید.',
                'Create a new active semester to add courses and track tasks.',
              ),
              actionLabel: strings.createNewSemester,
              onAction: () => _showCreateSemesterDialog(context, ref),
            )
          else
            CampusCard(
              accentColor: cs.primary,
              backgroundColor: cs.primaryContainer.withValues(alpha: 0.35),
              borderColor: cs.primary.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primary,
                            borderRadius: AppRadius.chip,
                          ),
                          child: Text(
                            strings.activeSemesterBadge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.tt.labelMedium?.copyWith(
                              color: cs.onPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '${PersianUtils.digits(activeSem.totalCredits, isPersian: settings.isPersian)} ${strings.creditsUnit}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.labelLarge?.copyWith(color: cs.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(activeSem.title, style: context.tt.headlineMedium),
                  const SizedBox(height: 4),
                  Text(
                    '${DateFormatter.formatDate(DateTime.fromMillisecondsSinceEpoch(activeSem.startDate), useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)}  ->  ${DateFormatter.formatDate(DateTime.fromMillisecondsSinceEpoch(activeSem.endDate), useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)}',
                    style: context.tt.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _confirmEndSemester(context, ref, activeSem, strings),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ext.warning,
                        side: BorderSide(color: ext.warning),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                      ),
                      icon: const Icon(Icons.archive_outlined, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(strings.endCurrentSemester),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.lg),
          Text(strings.archivedSemesters, style: context.tt.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          if (archived.isEmpty)
            Text(strings.noItemsYet, style: context.tt.bodySmall)
          else
            ...archived.map((sem) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: CampusCard(
                  onTap: () => _showArchivedCoursesSheet(context, ref, sem),
                  child: Row(
                    children: [
                      Icon(Icons.inventory_2_outlined, color: cs.onSurfaceVariant),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sem.title, style: context.tt.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${PersianUtils.digits(sem.totalCredits, isPersian: settings.isPersian)} ${strings.creditsUnit}${sem.gpa != null ? ' • ${strings.gpaLabel}: ${PersianUtils.digits(sem.gpa!, isPersian: settings.isPersian)}' : ''}',
                              style: context.tt.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Chip(label: Text(strings.archived)),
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

  /// Figcraft SCR_Sup_05_EndSemesterConfirmModal (Warning + non-carryover rule).
  Future<void> _confirmEndSemester(
    BuildContext context,
    WidgetRef ref,
    Semester sem,
    AppStrings strings,
  ) async {
    final gpaCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: context.appColors.warning, size: 36),
        title: Text(strings.endSemesterWarningTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.endSemesterWarningBody),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: gpaCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: '${strings.gpaLabel} (${strings.optional})',
                  hintText: strings.isPersian ? 'مثلاً ۱۸.۵۰' : 'e.g. 18.50',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(strings.confirm),
          ),
        ],
      ),
    );
    final gpaVal = double.tryParse(PersianUtils.toEnglishDigits(gpaCtrl.text.trim()));
    gpaCtrl.dispose();
    if (confirmed == true) {
      await ref.read(repositoryProvider).archiveSemester(sem.id, gpa: gpaVal);
    }
  }

  Future<void> _showCreateSemesterDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final strings = AppStrings.of(context);
    final settings = ref.read(settingsProvider);
    final titleCtrl = TextEditingController();
    var startDate = DateTime.now();
    var endDate = DateTime.now().add(const Duration(days: 120));

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: AppSpacing.md,
              bottom: MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(strings.createNewSemester, style: context.tt.titleLarge),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(labelText: strings.semesterTitleLabel),
                ),
                const SizedBox(height: AppSpacing.sm),
                DateTimePickerTile(
                  label: strings.startDateLabel,
                  value: startDate,
                  includeTime: false,
                  useJalali: settings.useJalaliCalendar,
                  isPersian: settings.isPersian,
                  onTap: () async {
                    final d = await showCampusDateTimePicker(
                      context: ctx,
                      initialDateTime: startDate,
                      useJalali: settings.useJalaliCalendar,
                      isPersian: settings.isPersian,
                      includeTime: false,
                    );
                    if (d != null) setModalState(() => startDate = d);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                DateTimePickerTile(
                  label: strings.endDateLabel,
                  value: endDate,
                  includeTime: false,
                  useJalali: settings.useJalaliCalendar,
                  isPersian: settings.isPersian,
                  onTap: () async {
                    final d = await showCampusDateTimePicker(
                      context: ctx,
                      initialDateTime: endDate,
                      useJalali: settings.useJalaliCalendar,
                      isPersian: settings.isPersian,
                      includeTime: false,
                    );
                    if (d != null) setModalState(() => endDate = d);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(strings.cancel),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final txt = titleCtrl.text.trim();
                          if (txt.isEmpty) return;
                          await ref.read(repositoryProvider).createSemester(
                                title: txt,
                                startDate: startDate,
                                endDate: endDate,
                                archivePreviousActive: true,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(strings.save),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    titleCtrl.dispose();
  }

  Future<void> _showArchivedCoursesSheet(
    BuildContext context,
    WidgetRef ref,
    Semester sem,
  ) async {
    final courses = await ref.read(repositoryProvider).getCoursesOnce(sem.id);
    if (!context.mounted) return;
    final strings = AppStrings.of(context);
    final isPersian = ref.read(settingsProvider).isPersian;

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: AppSpacing.pagePadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${sem.title} (${strings.archived})', style: context.tt.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            if (courses.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(strings.noItemsYet),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: courses.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, idx) {
                    final c = courses[idx];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.fromHex(c.colorHex),
                        radius: 10,
                      ),
                      title: Text(c.title),
                      subtitle: Text('${c.code} • ${c.instructor}'),
                      trailing: c.grade != null
                          ? Text(
                              PersianUtils.digits(c.grade!, isPersian: isPersian),
                              style: context.tt.titleMedium,
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CourseDetailsScreen(
                              courseId: c.id,
                              isReadOnly: true,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
