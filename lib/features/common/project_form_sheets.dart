import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/date_time_picker_row.dart';
import '../../data/models/academic_models.dart';
import '../../providers/app_providers.dart';

Future<void> showProjectFormSheet(
  BuildContext context,
  WidgetRef ref, {
  required int courseId,
  ProjectDetailModel? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ProjectFormSheet(courseId: courseId, existing: existing),
  );
}

class _ProjectFormSheet extends ConsumerStatefulWidget {
  const _ProjectFormSheet({required this.courseId, this.existing});

  final int courseId;
  final ProjectDetailModel? existing;

  @override
  ConsumerState<_ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends ConsumerState<_ProjectFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    await ref.read(repositoryProvider).saveProject(
          id: widget.existing?.id,
          courseId: widget.courseId,
          title: _titleCtrl.text,
          description: _descCtrl.text,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing != null ? strings.editProject : strings.addProject,
              style: context.tt.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(labelText: strings.projectTitle),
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
    );
  }
}

Future<void> showProjectPhaseFormSheet(
  BuildContext context,
  WidgetRef ref, {
  required int projectId,
  required int nextPhaseNumber,
  ProjectPhaseModel? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _PhaseFormSheet(
      projectId: projectId,
      nextPhaseNumber: nextPhaseNumber,
      existing: existing,
    ),
  );
}

class _PhaseFormSheet extends ConsumerStatefulWidget {
  const _PhaseFormSheet({
    required this.projectId,
    required this.nextPhaseNumber,
    this.existing,
  });

  final int projectId;
  final int nextPhaseNumber;
  final ProjectPhaseModel? existing;

  @override
  ConsumerState<_PhaseFormSheet> createState() => _PhaseFormSheetState();
}

class _PhaseFormSheetState extends ConsumerState<_PhaseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late DateTime _deadline;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _deadline = widget.existing?.deadline ??
        DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    await ref.read(repositoryProvider).saveProjectPhase(
          id: widget.existing?.id,
          projectId: widget.projectId,
          phaseNumber: widget.existing?.phaseNumber ?? widget.nextPhaseNumber,
          title: _titleCtrl.text,
          deadline: _deadline,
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
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.addPhase, style: context.tt.titleLarge),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(labelText: strings.phaseTitle),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? strings.requiredField : null,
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
    );
  }
}
