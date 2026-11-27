import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/persian_utils.dart';
import '../../core/widgets/campus_app_bar.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/campus_segmented_bar.dart';
import '../../providers/app_providers.dart';
import '../notifications/notifications_screen.dart';
import '../search/global_search_screen.dart';
import 'data_management_screen.dart';
import 'semester_management_screen.dart';

/// Figcraft SCR_06_Profile_Settings (Light & Dark, RTL & LTR):
/// Student identity card + photo picker, Theme/Locale/LeadTime/WeekStart/Security controls,
/// and deep navigation to Semesters, Data Backup, Notifications, and Search.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final profile = settings.profile;
    final activeSem = ref.watch(activeSemesterProvider).value;
    final unread = ref.watch(unreadNotificationsCountProvider);

    return Scaffold(
      appBar: CampusTopBar(
        title: strings.profileTitle,
        unreadCount: unread,
        onSearchTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const GlobalSearchScreen()),
        ),
        onBellTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
        ),
      ),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          // Student Identity Hero Card
          CampusCard(
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _pickAvatar(context, ref),
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: cs.primaryContainer,
                        backgroundImage: (!kIsWeb &&
                                profile.avatarPath != null &&
                                File(profile.avatarPath!).existsSync())
                            ? FileImage(File(profile.avatarPath!))
                            : null,
                        child: (profile.avatarPath == null || kIsWeb)
                            ? Text(
                                profile.fullName.isNotEmpty
                                    ? profile.fullName.characters.first
                                    : 'C',
                                style: context.tt.headlineMedium?.copyWith(
                                  color: cs.onPrimaryContainer,
                                ),
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: cs.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: cs.surface, width: 1.5),
                          ),
                          child: Icon(
                            Icons.camera_alt_rounded,
                            size: 13,
                            color: cs.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${profile.major}${profile.faculty.isNotEmpty ? ' • ${profile.faculty}' : ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.bodySmall,
                      ),
                      if (profile.studentId.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHigh,
                            borderRadius: AppRadius.chip,
                          ),
                          child: Text(
                            PersianUtils.digits(
                              profile.studentId,
                              isPersian: settings.isPersian,
                            ),
                            style: context.tt.labelSmall,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: strings.editProfile,
                  onPressed: () => _showEditProfileSheet(context, ref),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Appearance & Language Preferences
          Text(strings.appearanceSettings, style: context.tt.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CampusSegmentedBar<ThemeMode>(
                  selected: settings.themeMode,
                  items: [
                    SegmentItem(
                      value: ThemeMode.light,
                      icon: Icons.light_mode_outlined,
                      label: strings.themeLight,
                    ),
                    SegmentItem(
                      value: ThemeMode.dark,
                      icon: Icons.dark_mode_outlined,
                      label: strings.themeDark,
                    ),
                    SegmentItem(
                      value: ThemeMode.system,
                      icon: Icons.brightness_auto_outlined,
                      label: strings.themeSystem,
                    ),
                  ],
                  onChanged: (m) =>
                      ref.read(settingsProvider.notifier).setThemeMode(m),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(strings.languageSettings, style: context.tt.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                CampusSegmentedBar<String>(
                  selected: settings.languageCode,
                  items: [
                    SegmentItem(value: 'fa', label: strings.persianJalali),
                    SegmentItem(value: 'en', label: strings.englishGregorian),
                  ],
                  onChanged: (lang) => ref
                      .read(settingsProvider.notifier)
                      .setLanguage(lang, useJalali: lang == 'fa'),
                ),
                const Divider(height: 24),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.alarm_outlined, color: cs.primary),
                  title: Text(strings.reminderLeadTime),
                  trailing: DropdownButton<int>(
                    value: settings.defaultReminderMinutes,
                    underline: const SizedBox.shrink(),
                    items: const [15, 30, 60, 1440].map((m) {
                      final label = m == 1440
                          ? strings.t('۱ روز قبل', '1 day before')
                          : '${PersianUtils.digits(m, isPersian: settings.isPersian)} ${strings.t('دقیقه', 'min')}';
                      return DropdownMenuItem(value: m, child: Text(label));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        ref
                            .read(settingsProvider.notifier)
                            .setReminderLeadMinutes(val);
                      }
                    },
                  ),
                ),
                const Divider(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.calendar_view_week_outlined, color: cs.primary),
                  title: Text(strings.weekStartLabel),
                  trailing: DropdownButton<int>(
                    value: settings.weekStartDay,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                        value: DateTime.saturday,
                        child: Text(strings.t('شنبه', 'Saturday')),
                      ),
                      DropdownMenuItem(
                        value: DateTime.monday,
                        child: Text(strings.t('دوشنبه', 'Monday')),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        ref.read(settingsProvider.notifier).setWeekStartDay(val);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Security & Privacy
          Text(strings.securitySection, style: context.tt.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          CampusCard(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(Icons.lock_outline_rounded, color: cs.primary),
                  title: Text(strings.pinLockLabel),
                  value: settings.pinEnabled,
                  onChanged: (enable) async {
                    if (enable) {
                      await _showSetPinDialog(context, ref);
                    } else {
                      await ref.read(settingsProvider.notifier).disablePin();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(strings.pinDisabled)),
                        );
                      }
                    }
                  },
                ),
                if (settings.pinEnabled) ...[
                  const Divider(),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(Icons.fingerprint_rounded, color: cs.primary),
                    title: Text(strings.biometricLockLabel),
                    value: settings.biometricEnabled,
                    onChanged: (val) => ref
                        .read(settingsProvider.notifier)
                        .setBiometricEnabled(val),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Semesters & Data Navigation Tiles
          Text(strings.workspaceSection, style: context.tt.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          CampusCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.school_outlined, color: cs.primary),
                  title: Text(strings.semestersTitle),
                  subtitle: activeSem != null ? Text(activeSem.title) : null,
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SemesterManagementScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.storage_outlined, color: cs.secondary),
                  title: Text(strings.dataManagementTitle),
                  subtitle: Text(strings.exportJson),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DataManagementScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.notifications_none_rounded, color: cs.tertiary),
                  title: Text(strings.notificationsTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _pickAvatar(BuildContext context, WidgetRef ref) async {
    if (kIsWeb) return;
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        imageQuality: 85,
      );
      if (xfile == null) return;
      final curr = ref.read(settingsProvider).profile;
      await ref
          .read(settingsProvider.notifier)
          .updateProfile(curr.copyWith(avatarPath: xfile.path));
    } catch (_) {}
  }

  Future<void> _showEditProfileSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final strings = AppStrings.of(context);
    final curr = ref.read(settingsProvider).profile;
    final nameCtrl = TextEditingController(text: curr.fullName);
    final idCtrl = TextEditingController(text: curr.studentId);
    final facCtrl = TextEditingController(text: curr.faculty);
    final majCtrl = TextEditingController(text: curr.major);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: AppSpacing.md,
          bottom: MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.md,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(strings.editProfile, style: context.tt.titleLarge),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: strings.fullName),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: idCtrl,
                decoration: InputDecoration(
                  labelText: '${strings.studentIdLabel} (${strings.optional})',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: facCtrl,
                decoration: InputDecoration(labelText: strings.facultyLabel),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: majCtrl,
                decoration: InputDecoration(labelText: strings.majorLabel),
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
                        if (nameCtrl.text.trim().isEmpty) return;
                        await ref.read(settingsProvider.notifier).updateProfile(
                              curr.copyWith(
                                fullName: nameCtrl.text.trim(),
                                studentId: idCtrl.text.trim(),
                                faculty: facCtrl.text.trim(),
                                major: majCtrl.text.trim(),
                              ),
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
        ),
      ),
    );
    nameCtrl.dispose();
    idCtrl.dispose();
    facCtrl.dispose();
    majCtrl.dispose();
  }

  Future<void> _showSetPinDialog(BuildContext context, WidgetRef ref) async {
    final strings = AppStrings.of(context);
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(strings.setPinTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  decoration: InputDecoration(labelText: strings.enterNewPin),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: confirmCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                  decoration: InputDecoration(labelText: strings.confirmPin),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    errorMsg!,
                    style: context.tt.bodySmall?.copyWith(color: context.cs.error),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () async {
                  final p1 = PersianUtils.toEnglishDigits(pinCtrl.text.trim());
                  final p2 = PersianUtils.toEnglishDigits(confirmCtrl.text.trim());
                  if (!RegExp(r'^\d{4}$').hasMatch(p1)) {
                    setDialogState(() => errorMsg = strings.pinLengthError);
                    return;
                  }
                  if (p1 != p2) {
                    setDialogState(() => errorMsg = strings.pinMismatch);
                    return;
                  }
                  await ref.read(settingsProvider.notifier).enablePin(p1);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(strings.pinSaved)),
                    );
                  }
                },
                child: Text(strings.save),
              ),
            ],
          );
        },
      ),
    );
    pinCtrl.dispose();
    confirmCtrl.dispose();
  }
}
