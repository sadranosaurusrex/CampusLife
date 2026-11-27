import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/campus_card.dart';
import '../../core/widgets/empty_state_card.dart';
import '../../data/models/academic_models.dart';
import '../../providers/app_providers.dart';
import '../courses/course_details_screen.dart';

/// Figcraft SCR_10_GlobalSearch (Light & Dark, RTL & LTR):
/// Live offline search across courses, assignments, projects, exams & events.
class GlobalSearchScreen extends ConsumerStatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  ConsumerState<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends ConsumerState<GlobalSearchScreen> {
  final TextEditingController _ctrl = TextEditingController();
  SearchCategory _category = SearchCategory.all;
  List<SearchHit> _results = [];
  bool _searching = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _results = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    final activeSem = ref.read(activeSemesterProvider).value;
    final hits = await ref
        .read(repositoryProvider)
        .searchAll(trimmed, activeSemesterId: activeSem?.id);
    if (!mounted) return;
    setState(() {
      _results = hits;
      _searching = false;
    });
  }

  String _catLabel(AppStrings s, SearchCategory cat) {
    switch (cat) {
      case SearchCategory.all:
        return s.all;
      case SearchCategory.courses:
        return s.navCourses;
      case SearchCategory.assignments:
        return s.tabAssignments;
      case SearchCategory.projects:
        return s.tabProjects;
      case SearchCategory.exams:
        return s.tabExams;
      case SearchCategory.events:
        return s.eventsFilter;
    }
  }

  IconData _catIcon(SearchCategory cat) {
    switch (cat) {
      case SearchCategory.all:
        return Icons.search_rounded;
      case SearchCategory.courses:
        return Icons.menu_book_rounded;
      case SearchCategory.assignments:
        return Icons.assignment_outlined;
      case SearchCategory.projects:
        return Icons.layers_outlined;
      case SearchCategory.exams:
        return Icons.fact_check_outlined;
      case SearchCategory.events:
        return Icons.event_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final visible = _category == SearchCategory.all
        ? _results
        : _results.where((h) => h.category == _category).toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            onChanged: _runSearch,
            decoration: InputDecoration(
              hintText: strings.searchHint,
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _ctrl.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _ctrl.clear();
                        _runSearch('');
                      },
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: SearchCategory.values.map((c) {
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                  child: ChoiceChip(
                    label: Text(_catLabel(strings, c)),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                );
              }).toList(),
            ),
          ),
          if (_searching) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _ctrl.text.trim().isEmpty
                ? ListView(
                    padding: AppSpacing.pagePadding,
                    children: [
                      EmptyStateCard(
                        icon: Icons.manage_search_rounded,
                        title: strings.search,
                        subtitle: strings.searchHint,
                      ),
                    ],
                  )
                : visible.isEmpty
                    ? ListView(
                        padding: AppSpacing.pagePadding,
                        children: [
                          EmptyStateCard(
                            icon: Icons.search_off_rounded,
                            title: strings.t('نتیجه‌ای یافت نشد', 'No matches found'),
                            subtitle: strings.t(
                              'عبارت دیگری را امتحان کنید یا فیلتر دسته‌بندی را تغییر دهید.',
                              'Try another keyword or clear category filters.',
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
                          final hit = visible[idx];
                          final accent = AppColors.fromHex(hit.colorHex);
                          return CampusCard(
                            accentColor: accent,
                            onTap: () {
                              if (hit.category == SearchCategory.events) {
                                ref.read(mainTabProvider.notifier).setTab(3);
                                Navigator.of(context).pop();
                              } else if (hit.courseId != null) {
                                final tab = switch (hit.category) {
                                  SearchCategory.assignments => 1,
                                  SearchCategory.projects => 2,
                                  SearchCategory.exams => 3,
                                  _ => 0,
                                };
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CourseDetailsScreen(
                                      courseId: hit.courseId!,
                                      initialTab: tab,
                                    ),
                                  ),
                                );
                              }
                            },
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(AppRadius.sm),
                                  ),
                                  child: Icon(
                                    _catIcon(hit.category),
                                    size: 18,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(hit.title, style: context.tt.titleMedium),
                                      const SizedBox(height: 2),
                                      Text(
                                        hit.date != null
                                            ? '${hit.subtitle} • ${DateFormatter.formatShortDate(hit.date!, useJalali: settings.useJalaliCalendar, isPersian: settings.isPersian)}'
                                            : hit.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.tt.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Chip(label: Text(_catLabel(strings, hit.category))),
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
