import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/campus_logo.dart';
import '../../providers/app_providers.dart';

/// Figcraft SCR_Sup_01_Onboarding_Step1 & SCR_Sup_02_Onboarding_Step2 (Light & Dark).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _withSampleData = true;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({bool? overrideSample}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(settingsProvider.notifier).completeOnboarding(
            withSampleData: overrideSample ?? _withSampleData,
          );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const CampusLogo(size: 36),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        strings.appName,
                        style: context.tt.titleMedium?.copyWith(color: cs.primary),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _saving ? null : () => _finish(overrideSample: true),
                    child: Text(strings.skip),
                  ),
                ],
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _OnboardingSlide(
                      icon: Icons.auto_stories_rounded,
                      tint: cs.primary,
                      title: strings.onboarding1Title,
                      body: strings.onboarding1Body,
                      extra: _FeatureChipsGrid(
                        items: [
                          (Icons.schedule_rounded, strings.navTimetable),
                          (Icons.menu_book_rounded, strings.navCourses),
                          (Icons.assignment_turned_in_rounded, strings.tabAssignments),
                          (Icons.layers_rounded, strings.tabProjects),
                        ],
                      ),
                    ),
                    SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Column(
                        children: [
                          _OnboardingSlide(
                            icon: Icons.calendar_month_rounded,
                            tint: cs.secondary,
                            title: strings.onboarding2Title,
                            body: strings.onboarding2Body,
                            compact: true,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              strings.chooseLanguage,
                              style: context.tt.labelLarge,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              Expanded(
                                child: _ChoiceTile(
                                  selected: settings.isPersian,
                                  icon: Icons.language_rounded,
                                  label: strings.persianJalali,
                                  onTap: () => ref
                                      .read(settingsProvider.notifier)
                                      .setLanguage('fa', useJalali: true),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _ChoiceTile(
                                  selected: !settings.isPersian,
                                  icon: Icons.public_rounded,
                                  label: strings.englishGregorian,
                                  onTap: () => ref
                                      .read(settingsProvider.notifier)
                                      .setLanguage('en', useJalali: false),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SwitchListTile.adaptive(
                            value: _withSampleData,
                            onChanged: (v) => setState(() => _withSampleData = v),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xxs,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.card,
                              side: BorderSide(color: cs.outlineVariant),
                            ),
                            tileColor: cs.surfaceContainer,
                            title: Text(
                              strings.loadSampleData,
                              style: context.tt.bodyLarge,
                            ),
                            subtitle: Text(
                              _withSampleData
                                  ? strings.t(
                                      'چند درس و تمرین نمونه برای شروع سریع اضافه می‌شود.',
                                      'Includes sample courses & assignments to explore right away.',
                                    )
                                  : strings.startEmptyWorkspace,
                              style: context.tt.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(2, (i) {
                      final active = i == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsetsDirectional.only(end: 6),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? cs.primary : cs.outline,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      );
                    }),
                  ),
                  FilledButton.icon(
                    onPressed: _saving
                        ? null
                        : () {
                            if (_page == 0) {
                              _controller.nextPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            } else {
                              _finish();
                            }
                          },
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _page == 0
                                ? Icons.arrow_forward_rounded
                                : Icons.check_rounded,
                            size: 18,
                          ),
                    label: Text(_page == 0 ? strings.next : strings.getStarted),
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

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.icon,
    required this.tint,
    required this.title,
    required this.body,
    this.extra,
    this.compact = false,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String body;
  final Widget? extra;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment:
          compact ? MainAxisAlignment.start : MainAxisAlignment.center,
      children: [
        Container(
          width: compact ? 84 : 104,
          height: compact ? 84 : 104,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.xxl),
            border: Border.all(color: tint.withValues(alpha: 0.25)),
          ),
          child: Icon(icon, size: compact ? 42 : 52, color: tint),
        ),
        SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.tt.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          body,
          textAlign: TextAlign.center,
          style: context.tt.bodyMedium,
        ),
        if (extra != null) ...[
          const SizedBox(height: AppSpacing.xl),
          extra!,
        ],
      ],
    );
  }
}

class _FeatureChipsGrid extends StatelessWidget {
  const _FeatureChipsGrid({required this.items});

  final List<(IconData, String)> items;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: items
          .map(
            (e) => Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: cs.surfaceContainer,
                borderRadius: AppRadius.button,
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(e.$1, size: 16, color: cs.primary),
                  const SizedBox(width: 6),
                  Text(e.$2, style: context.tt.labelMedium),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.card,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected ? cs.primaryContainer : cs.surfaceContainer,
          borderRadius: AppRadius.card,
          border: Border.all(
            color: selected ? cs.primary : cs.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.tt.labelMedium?.copyWith(
                  color: selected ? cs.onPrimaryContainer : cs.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
