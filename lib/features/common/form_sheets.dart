import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/utils/schedule_conflict.dart';
import '../../core/widgets/campus_segmented_bar.dart';
import '../../core/widgets/color_picker_row.dart';
import '../../core/widgets/date_time_picker_row.dart';
import '../../data/database/app_database.dart';
import '../../data/models/academic_models.dart';
import '../../providers/app_providers.dart';

/// Shared Add/Edit Course bottom sheet (SCR_02).
Future<void> showCourseFormSheet(
  BuildContext context,
  WidgetRef ref, {
  required int semesterId,
  CourseSummary? existing,
  Course? existingRaw,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _CourseFormSheet(
      semesterId: semesterId,
      existing: existing,
      existingRaw: existingRaw,
    ),
  );
}

class _CourseFormSheet extends ConsumerStatefulWidget {
  const _CourseFormSheet({
    required this.semesterId,
    this.existing,
    this.existingRaw,
  });

  final int semesterId;
  final CourseSummary? existing;
  final Course? existingRaw;

  @override
  ConsumerState<_CourseFormSheet> createState() => _CourseFormSheetState();
}

class _CourseFormSheetState extends ConsumerState<_CourseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _instructorCtrl;
  late final TextEditingController _roomCtrl;
  late final TextEditingController _gradeCtrl;
  late int _credits;
  late String _colorHex;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(
      text: widget.existing?.title ?? widget.existingRaw?.title ?? '',
    );
    _codeCtrl = TextEditingController(
      text: widget.existing?.code ?? widget.existingRaw?.code ?? '',
    );
    _instructorCtrl = TextEditingController(
      text: widget.existing?.instructor ?? widget.existingRaw?.instructor ?? '',
    );
    _roomCtrl = TextEditingController(
      text: widget.existing?.defaultRoom ?? widget.existingRaw?.defaultRoom ?? '',
    );
    final g = widget.existing?.grade ?? widget.existingRaw?.grade;
    _gradeCtrl = TextEditingController(text: g != null ? g.toString() : '');
    _credits = widget.existing?.credits ?? widget.existingRaw?.credits ?? 3;
    _colorHex = widget.existing?.colorHex ??
        widget.existingRaw?.colorHex ??
        AppColors.courseColorHexPresets.first;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _codeCtrl.dispose();
    _instructorCtrl.dispose();
    _roomCtrl.dispose();
    _gradeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final parsedGrade = double.tryParse(
      PersianUtils.toEnglishDigits(_gradeCtrl.text.trim()),
    );
    await ref.read(repositoryProvider).saveCourse(
          id: widget.existing?.id ?? widget.existingRaw?.id,
          semesterId: widget.semesterId,
          title: _titleCtrl.text,
          code: _codeCtrl.text,
          instructor: _instructorCtrl.text,
          credits: _credits,
          colorHex: _colorHex,
          defaultRoom: _roomCtrl.text,
          grade: parsedGrade,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isEdit = widget.existing != null || widget.existingRaw != null;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isEdit ? strings.editCourse : strings.addCourse,
                style: context.tt.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(labelText: strings.courseTitleLabel),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? strings.requiredField : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _codeCtrl,
                      decoration: InputDecoration(labelText: strings.courseCodeLabel),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? strings.requiredField : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _credits,
                      decoration: InputDecoration(labelText: strings.creditsLabel),
                      items: [1, 2, 3, 4, 5, 6]
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(
                                '${PersianUtils.digits(c, isPersian: strings.isPersian)} ${strings.creditsUnit}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _credits = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _instructorCtrl,
                decoration: InputDecoration(labelText: strings.instructorLabel),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? strings.requiredField : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _roomCtrl,
                      decoration: InputDecoration(
                        labelText: '${strings.classroomLabel} (${strings.optional})',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextFormField(
                      controller: _gradeCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: '${strings.t('نمره', 'Grade')} (${strings.optional})',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(strings.colorLabel, style: context.tt.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              ColorPickerRow(
                selectedHex: _colorHex,
                onChanged: (hex) => setState(() => _colorHex = hex),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(strings.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(strings.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared Add/Edit Timetable Session sheet with live overlap warning banner.
Future<void> showSessionFormSheet(
  BuildContext context,
  WidgetRef ref, {
  int? fixedCourseId,
  int? initialDayOfWeek,
  TimetableSessionDetail? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _SessionFormSheet(
      fixedCourseId: fixedCourseId,
      initialDayOfWeek: initialDayOfWeek,
      existing: existing,
    ),
  );
}

class _SessionFormSheet extends ConsumerStatefulWidget {
  const _SessionFormSheet({
    this.fixedCourseId,
    this.initialDayOfWeek,
    this.existing,
  });

  final int? fixedCourseId;
  final int? initialDayOfWeek;
  final TimetableSessionDetail? existing;

  @override
  ConsumerState<_SessionFormSheet> createState() => _SessionFormSheetState();
}

class _SessionFormSheetState extends ConsumerState<_SessionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  int? _courseId;
  late int _dayOfWeek;
  late String _startTime;
  late String _endTime;
  late final TextEditingController _roomCtrl;
  bool _repeatWeekly = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _courseId = widget.existing?.courseId ?? widget.fixedCourseId;
    _dayOfWeek = widget.existing?.dayOfWeek ??
        widget.initialDayOfWeek ??
        DateTime.saturday;
    _startTime = widget.existing?.startTime ?? '09:00';
    _endTime = widget.existing?.endTime ?? '10:30';
    _repeatWeekly = widget.existing?.repeatWeekly ?? true;
    _roomCtrl = TextEditingController(text: widget.existing?.classroom ?? '');
  }

  @override
  void dispose() {
    _roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startTime : _endTime;
    final mins = ScheduleConflictUtils.parseMinutes(current);
    final initial = mins >= 0
        ? TimeOfDay(hour: mins ~/ 60, minute: mins % 60)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _startTime = formatted;
      } else {
        _endTime = formatted;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _courseId == null || _saving) return;
    final strings = AppStrings.of(context);
    final sMin = ScheduleConflictUtils.parseMinutes(_startTime);
    final eMin = ScheduleConflictUtils.parseMinutes(_endTime);
    if (sMin < 0 || eMin <= sMin) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.invalidTimeRange)),
      );
      return;
    }
    setState(() => _saving = true);
    await ref.read(repositoryProvider).saveSession(
          id: widget.existing?.id,
          courseId: _courseId!,
          dayOfWeek: _dayOfWeek,
          startTime: _startTime,
          endTime: _endTime,
          classroom: _roomCtrl.text,
          repeatWeekly: _repeatWeekly,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final courses = ref.watch(coursesListProvider).value ?? [];
    final allSessions = ref.watch(weeklyTimetableProvider).value ?? [];

    _courseId ??= courses.isNotEmpty ? courses.first.id : null;
    if (_roomCtrl.text.isEmpty && _courseId != null && widget.existing == null) {
      final matched = courses.where((c) => c.id == _courseId).firstOrNull;
      if (matched?.defaultRoom != null) {
        _roomCtrl.text = matched!.defaultRoom!;
      }
    }

    final conflictsWith = allSessions.where((s) {
      if (s.id == widget.existing?.id || s.dayOfWeek != _dayOfWeek) return false;
      return ScheduleConflictUtils.intervalsOverlap(
        startA: _startTime,
        endA: _endTime,
        startB: s.startTime,
        endB: s.endTime,
      );
    }).toList();

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.existing != null ? strings.editSession : strings.addSession,
                style: context.tt.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              if (courses.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(
                    strings.emptyCoursesBody,
                    style: context.tt.bodyMedium?.copyWith(color: cs.error),
                  ),
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: _courseId,
                  decoration: InputDecoration(labelText: strings.navCourses),
                  items: courses
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text('${c.title} (${c.code})'),
                        ),
                      )
                      .toList(),
                  onChanged: widget.fixedCourseId != null
                      ? null
                      : (v) => setState(() => _courseId = v),
                ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<int>(
                initialValue: _dayOfWeek,
                decoration: InputDecoration(labelText: strings.dayOfWeek),
                items: DateFormatter.orderedWeekdays(settings.weekStartDay)
                    .map(
                      (wd) => DropdownMenuItem(
                        value: wd,
                        child: Text(
                          DateFormatter.weekdayName(wd, isPersian: settings.isPersian),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _dayOfWeek = v);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(isStart: true),
                      child: InputDecorator(
                        decoration: InputDecoration(labelText: strings.startTime),
                        child: Text(
                          DateFormatter.formatHhMm(
                            _startTime,
                            isPersian: settings.isPersian,
                          ),
                          style: context.tt.bodyLarge,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(isStart: false),
                      child: InputDecorator(
                        decoration: InputDecoration(labelText: strings.endTime),
                        child: Text(
                          DateFormatter.formatHhMm(
                            _endTime,
                            isPersian: settings.isPersian,
                          ),
                          style: context.tt.bodyLarge,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _roomCtrl,
                decoration: InputDecoration(labelText: strings.locationLabel),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? strings.requiredField : null,
              ),
              const SizedBox(height: AppSpacing.xs),
              SwitchListTile.adaptive(
                value: _repeatWeekly,
                onChanged: (v) => setState(() => _repeatWeekly = v),
                title: Text(strings.repeatWeekly, style: context.tt.bodyLarge),
                contentPadding: EdgeInsets.zero,
              ),
              if (conflictsWith.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: ext.warningContainer,
                    borderRadius: AppRadius.button,
                    border: Border.all(color: ext.warning),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: ext.warning, size: 20),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          '${strings.overlapWarningTitle}: ${conflictsWith.map((e) => e.courseTitle).join(', ')}',
                          style: context.tt.bodySmall?.copyWith(color: ext.warning),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(strings.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving || courses.isEmpty ? null : _submit,
                      child: Text(strings.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared Add/Edit Assignment sheet.
Future<void> showAssignmentFormSheet(
  BuildContext context,
  WidgetRef ref, {
  int? fixedCourseId,
  AssignmentDetailModel? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _AssignmentFormSheet(
      fixedCourseId: fixedCourseId,
      existing: existing,
    ),
  );
}

class _AssignmentFormSheet extends ConsumerStatefulWidget {
  const _AssignmentFormSheet({this.fixedCourseId, this.existing});

  final int? fixedCourseId;
  final AssignmentDetailModel? existing;

  @override
  ConsumerState<_AssignmentFormSheet> createState() => _AssignmentFormSheetState();
}

class _AssignmentFormSheetState extends ConsumerState<_AssignmentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  int? _courseId;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _checklistInputCtrl;
  late DateTime _deadline;
  final List<String> _draftChecklist = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _courseId = widget.existing?.courseId ?? widget.fixedCourseId;
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _checklistInputCtrl = TextEditingController();
    _deadline = widget.existing?.originalDeadline ??
        DateTime.now().add(const Duration(days: 3));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _checklistInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _courseId == null || _saving) return;
    setState(() => _saving = true);
    final lead = ref.read(settingsProvider).defaultReminderMinutes;
    await ref.read(repositoryProvider).saveAssignment(
          id: widget.existing?.id,
          courseId: _courseId!,
          title: _titleCtrl.text,
          description: _descCtrl.text,
          originalDeadline: _deadline,
          initialChecklist: widget.existing == null ? _draftChecklist : null,
          reminderLeadMinutes: lead,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final courses = ref.watch(coursesListProvider).value ?? [];
    _courseId ??= courses.isNotEmpty ? courses.first.id : null;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.existing != null ? strings.editAssignment : strings.addAssignment,
                style: context.tt.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              if (courses.isNotEmpty)
                DropdownButtonFormField<int>(
                  initialValue: _courseId,
                  decoration: InputDecoration(labelText: strings.navCourses),
                  items: courses
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.title)))
                      .toList(),
                  onChanged: widget.fixedCourseId != null
                      ? null
                      : (v) => setState(() => _courseId = v),
                ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(labelText: strings.assignmentTitle),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? strings.requiredField : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: '${strings.descriptionLabel} (${strings.optional})',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DateTimePickerTile(
                label: strings.deadlineLabel,
                value: _deadline,
                useJalali: settings.useJalaliCalendar,
                isPersian: settings.isPersian,
                onTap: () async {
                  final picked = await showCampusDateTimePicker(
                    context: context,
                    initialDateTime: _deadline,
                    useJalali: settings.useJalaliCalendar,
                    isPersian: settings.isPersian,
                  );
                  if (picked != null) setState(() => _deadline = picked);
                },
              ),
              if (widget.existing == null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(strings.checklist, style: context.tt.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _checklistInputCtrl,
                        decoration: InputDecoration(
                          hintText: strings.addChecklistItem,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    IconButton.filledTonal(
                      onPressed: () {
                        final txt = _checklistInputCtrl.text.trim();
                        if (txt.isEmpty) return;
                        setState(() {
                          _draftChecklist.add(txt);
                          _checklistInputCtrl.clear();
                        });
                      },
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                if (_draftChecklist.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _draftChecklist.asMap().entries.map((entry) {
                        return Chip(
                          label: Text(entry.value),
                          deleteIcon: Icon(Icons.close_rounded, size: 16, color: cs.onSurfaceVariant),
                          onDeleted: () => setState(() => _draftChecklist.removeAt(entry.key)),
                        );
                      }).toList(),
                    ),
                  ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(strings.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving || courses.isEmpty ? null : _submit,
                      child: Text(strings.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figcraft SCR_Sup_04_ExtendDeadlineSheet (Light & Dark) + Extension History Accordion.
Future<void> showExtendDeadlineSheet(
  BuildContext context,
  WidgetRef ref, {
  required AssignmentDetailModel assignment,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ExtendDeadlineSheet(assignment: assignment),
  );
}

class _ExtendDeadlineSheet extends ConsumerStatefulWidget {
  const _ExtendDeadlineSheet({required this.assignment});

  final AssignmentDetailModel assignment;

  @override
  ConsumerState<_ExtendDeadlineSheet> createState() => _ExtendDeadlineSheetState();
}

class _ExtendDeadlineSheetState extends ConsumerState<_ExtendDeadlineSheet> {
  late DateTime _newDeadline;
  late final TextEditingController _reasonCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _newDeadline = widget.assignment.effectiveDeadline.add(const Duration(days: 2));
    _reasonCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AppStrings.of(context);
    if (!_newDeadline.isAfter(widget.assignment.effectiveDeadline)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.invalidExtensionDate)),
      );
      return;
    }
    setState(() => _saving = true);
    final lead = ref.read(settingsProvider).defaultReminderMinutes;
    await ref.read(repositoryProvider).extendAssignmentDeadline(
          assignmentId: widget.assignment.id,
          newDeadline: _newDeadline,
          reason: _reasonCtrl.text,
          reminderLeadMinutes: lead,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: ext.warningContainer,
                    borderRadius: AppRadius.button,
                  ),
                  child: Icon(Icons.update_rounded, color: ext.warning),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(strings.extendDeadline, style: context.tt.titleLarge),
                      Text(
                        widget.assignment.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: AppRadius.button,
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${strings.originalDeadline}: ${DateFormatter.formatDateTime(widget.assignment.originalDeadline, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)}',
                    style: context.tt.bodySmall,
                  ),
                  if (widget.assignment.extendedDeadline != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${strings.t('مهلت فعلی', 'Current Deadline')}: ${DateFormatter.formatDateTime(widget.assignment.extendedDeadline!, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)}',
                      style: context.tt.labelMedium?.copyWith(color: ext.warning),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            DateTimePickerTile(
              label: strings.newDeadline,
              value: _newDeadline,
              useJalali: settings.useJalaliCalendar,
              isPersian: settings.isPersian,
              onTap: () async {
                final picked = await showCampusDateTimePicker(
                  context: context,
                  initialDateTime: _newDeadline,
                  useJalali: settings.useJalaliCalendar,
                  isPersian: settings.isPersian,
                );
                if (picked != null) setState(() => _newDeadline = picked);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _reasonCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: '${strings.extensionReason} (${strings.optional})',
              ),
            ),
            if (widget.assignment.extensions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  '${strings.extensionHistory} (${PersianUtils.digits(widget.assignment.extensions.length, isPersian: settings.isPersian)})',
                  style: context.tt.labelLarge,
                ),
                children: widget.assignment.extensions.map((h) {
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.history_rounded, size: 18, color: ext.warning),
                    title: Text(
                      '-> ${DateFormatter.formatDate(h.newDeadline, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)}',
                      style: context.tt.bodyLarge,
                    ),
                    subtitle: h.reason != null ? Text(h.reason!) : null,
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(strings.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: Text(strings.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared Add/Edit Exam bottom sheet.
Future<void> showExamFormSheet(
  BuildContext context,
  WidgetRef ref, {
  required int courseId,
  ExamDetailModel? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ExamFormSheet(courseId: courseId, existing: existing),
  );
}

class _ExamFormSheet extends ConsumerStatefulWidget {
  const _ExamFormSheet({required this.courseId, this.existing});

  final int courseId;
  final ExamDetailModel? existing;

  @override
  ConsumerState<_ExamFormSheet> createState() => _ExamFormSheetState();
}

class _ExamFormSheetState extends ConsumerState<_ExamFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _examType;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _roomCtrl;
  late final TextEditingController _seatCtrl;
  late final TextEditingController _topicsCtrl;
  late DateTime _examDate;
  late double _prepPercent;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _examType = widget.existing?.examType ?? 'midterm';
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _roomCtrl = TextEditingController(text: widget.existing?.classroom ?? '');
    _seatCtrl = TextEditingController(text: widget.existing?.seatNumber ?? '');
    _topicsCtrl = TextEditingController(text: widget.existing?.topics ?? '');
    _examDate = widget.existing?.examDate ??
        DateTime.now().add(const Duration(days: 10));
    _prepPercent = (widget.existing?.prepPercent ?? 25).toDouble();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _roomCtrl.dispose();
    _seatCtrl.dispose();
    _topicsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final lead = ref.read(settingsProvider).defaultReminderMinutes;
    await ref.read(repositoryProvider).saveExam(
          id: widget.existing?.id,
          courseId: widget.courseId,
          title: _titleCtrl.text,
          examType: _examType,
          examDate: _examDate,
          classroom: _roomCtrl.text,
          seatNumber: _seatCtrl.text,
          topics: _topicsCtrl.text,
          prepPercent: _prepPercent.round(),
          reminderLeadMinutes: lead,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.existing != null ? strings.editExam : strings.addExam,
                style: context.tt.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              CampusSegmentedBar<String>(
                selected: _examType,
                items: [
                  SegmentItem(value: 'midterm', label: strings.examTypeMidterm),
                  SegmentItem(value: 'final', label: strings.examTypeFinal),
                  SegmentItem(value: 'quiz', label: strings.examTypeQuiz),
                ],
                onChanged: (v) => setState(() => _examType = v),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: '${strings.t('عنوان آزمون', 'Exam Title')} (${strings.optional})',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DateTimePickerTile(
                label: strings.examDate,
                value: _examDate,
                useJalali: settings.useJalaliCalendar,
                isPersian: settings.isPersian,
                onTap: () async {
                  final picked = await showCampusDateTimePicker(
                    context: context,
                    initialDateTime: _examDate,
                    useJalali: settings.useJalaliCalendar,
                    isPersian: settings.isPersian,
                  );
                  if (picked != null) setState(() => _examDate = picked);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _roomCtrl,
                      decoration: InputDecoration(labelText: strings.locationLabel),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? strings.requiredField : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextFormField(
                      controller: _seatCtrl,
                      decoration: InputDecoration(
                        labelText: '${strings.seatNumber} (${strings.optional})',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _topicsCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: '${strings.examTopics} (${strings.optional})',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(strings.prepLevel, style: context.tt.labelLarge),
                  Text(
                    '${PersianUtils.digits(_prepPercent.round(), isPersian: settings.isPersian)}%',
                    style: context.tt.labelLarge?.copyWith(color: context.cs.primary),
                  ),
                ],
              ),
              Slider(
                value: _prepPercent,
                min: 0,
                max: 100,
                divisions: 20,
                onChanged: (v) => setState(() => _prepPercent = v),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(strings.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(strings.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared Add/Edit Event bottom sheet.
Future<void> showEventFormSheet(
  BuildContext context,
  WidgetRef ref, {
  DateTime? initialDate,
  Event? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _EventFormSheet(initialDate: initialDate, existing: existing),
  );
}

class _EventFormSheet extends ConsumerStatefulWidget {
  const _EventFormSheet({this.initialDate, this.existing});

  final DateTime? initialDate;
  final Event? existing;

  @override
  ConsumerState<_EventFormSheet> createState() => _EventFormSheetState();
}

class _EventFormSheetState extends ConsumerState<_EventFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _locCtrl;
  late final TextEditingController _orgCtrl;
  late final TextEditingController _descCtrl;
  late String _category;
  late DateTime _eventDate;
  late bool _hasReminder;
  bool _saving = false;

  static const _categories = [
    'academic',
    'workshop',
    'seminar',
    'cultural',
    'sports',
    'personal',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _locCtrl = TextEditingController(text: widget.existing?.location ?? '');
    _orgCtrl = TextEditingController(text: widget.existing?.organizer ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _category = widget.existing?.category ?? 'seminar';
    _eventDate = widget.existing != null
        ? DateTime.fromMillisecondsSinceEpoch(widget.existing!.eventDate)
        : (widget.initialDate ?? DateTime.now().add(const Duration(days: 2)));
    _hasReminder = widget.existing?.hasReminder ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locCtrl.dispose();
    _orgCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final lead = ref.read(settingsProvider).defaultReminderMinutes;
    await ref.read(repositoryProvider).saveEvent(
          id: widget.existing?.id,
          title: _titleCtrl.text,
          category: _category,
          eventDate: _eventDate,
          location: _locCtrl.text,
          organizer: _orgCtrl.text,
          description: _descCtrl.text,
          hasReminder: _hasReminder,
          reminderMinutes: lead,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.existing != null ? strings.editEvent : strings.addEvent,
                style: context.tt.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(labelText: strings.eventTitle),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? strings.requiredField : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(labelText: strings.categoryLabel),
                items: _categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(strings.eventCategoryLabel(c)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              DateTimePickerTile(
                label: strings.deadlineLabel,
                value: _eventDate,
                useJalali: settings.useJalaliCalendar,
                isPersian: settings.isPersian,
                onTap: () async {
                  final picked = await showCampusDateTimePicker(
                    context: context,
                    initialDateTime: _eventDate,
                    useJalali: settings.useJalaliCalendar,
                    isPersian: settings.isPersian,
                  );
                  if (picked != null) setState(() => _eventDate = picked);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _locCtrl,
                decoration: InputDecoration(labelText: strings.locationLabel),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? strings.requiredField : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _orgCtrl,
                decoration: InputDecoration(
                  labelText: '${strings.organizerLabel} (${strings.optional})',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: '${strings.descriptionLabel} (${strings.optional})',
                ),
              ),
              SwitchListTile.adaptive(
                value: _hasReminder,
                onChanged: (v) => setState(() => _hasReminder = v),
                title: Text(strings.reminderToggle, style: context.tt.bodyLarge),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(strings.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(strings.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
