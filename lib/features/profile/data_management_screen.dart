import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/widgets/campus_card.dart';
import '../../data/database/seed_data.dart';
import '../../providers/app_providers.dart';

/// Figcraft SCR_09_DataManagement (Light & Dark, RTL & LTR):
/// Local SQLite storage overview, JSON export/backup, validated JSON restore & reset.
class DataManagementScreen extends ConsumerStatefulWidget {
  const DataManagementScreen({super.key});

  @override
  ConsumerState<DataManagementScreen> createState() =>
      _DataManagementScreenState();
}

class _DataManagementScreenState extends ConsumerState<DataManagementScreen> {
  bool _busy = false;

  String _formatBytes(int bytes, bool isPersian) {
    if (bytes < 1024) {
      return '${PersianUtils.digits(bytes, isPersian: isPersian)} B';
    }
    final kb = (bytes / 1024).toStringAsFixed(1);
    return '${PersianUtils.digits(kb, isPersian: isPersian)} KB';
  }

  Future<void> _exportJson() async {
    final strings = AppStrings.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(backupServiceProvider).exportAndShareFile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.t(
              'فایل پشتیبان JSON با موفقیت ایجاد شد.',
              'JSON backup exported successfully.',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importJson() async {
    final strings = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.restoreConfirmTitle),
        content: Text(strings.restoreConfirmBody),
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
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final restored = await ref.read(backupServiceProvider).pickAndRestoreJson();
      if (!mounted) return;
      if (restored) {
        ref.invalidate(databaseMetricsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.t(
                'بازیابی اطلاعات با موفقیت انجام شد.',
                'Backup restored successfully.',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings.t('فایل پشتیبان نامعتبر است:', 'Invalid backup file:')} $e',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetDemo() async {
    final strings = AppStrings.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(repositoryProvider).clearAllData();
      await seedCampusDatabase(
        ref.read(appDatabaseProvider),
        isPersian: ref.read(settingsProvider).isPersian,
      );
      ref.invalidate(databaseMetricsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.t(
                'داده‌های نمونه دانشگاهی بازنشانی شدند.',
                'Sample academic dataset restored.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearAll() async {
    final strings = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.clearAllData),
        content: Text(strings.deleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.cs.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(repositoryProvider).clearAllData();
      ref.invalidate(databaseMetricsProvider);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final isFa = ref.watch(settingsProvider).isPersian;
    final metricsAsync = ref.watch(databaseMetricsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(strings.dataManagementTitle)),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: LinearProgressIndicator(),
            ),
          metricsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Text(err.toString()),
            data: (m) => CampusCard(
              accentColor: cs.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.storage_rounded, color: cs.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(strings.databaseSize, style: context.tt.titleMedium),
                      ),
                      Text(
                        _formatBytes(m.fileSizeBytes, isFa),
                        style: context.tt.titleLarge?.copyWith(color: cs.primary),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.xs,
                    children: [
                      _CountLabel(strings.semestersTitle, m.semestersCount, isFa),
                      _CountLabel(strings.navCourses, m.coursesCount, isFa),
                      _CountLabel(strings.tabAssignments, m.assignmentsCount, isFa),
                      _CountLabel(strings.tabProjects, m.projectsCount, isFa),
                      _CountLabel(strings.tabExams, m.examsCount, isFa),
                      _CountLabel(strings.eventsFilter, m.eventsCount, isFa),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: _busy ? null : _exportJson,
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(
              strings.exportJson,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _busy ? null : _importJson,
            icon: const Icon(Icons.download_rounded),
            label: Text(
              strings.importJson,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          CampusCard(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.restore_rounded, color: cs.primary),
                  title: Text(strings.resetDemoData),
                  onTap: _busy ? null : _resetDemo,
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined, color: cs.error),
                  title: Text(
                    strings.clearAllData,
                    style: TextStyle(color: cs.error),
                  ),
                  onTap: _busy ? null : _clearAll,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountLabel extends StatelessWidget {
  const _CountLabel(this.label, this.count, this.isFa);

  final String label;
  final int count;
  final bool isFa;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label: ${PersianUtils.digits(count, isPersian: isFa)}',
      style: context.tt.bodySmall,
    );
  }
}
