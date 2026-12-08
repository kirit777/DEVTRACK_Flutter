import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/app_search_field.dart';
import 'package:dev_track/core/widgets/filter_bottom_sheet.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/projects/presentation/widgets/project_card.dart';
import 'package:dev_track/shared/enums/project_enums.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  void _openFilterSheet(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.read(projectCategoriesProvider);

    FilterBottomSheet.show(
      context,
      title: 'Filter & Sort Projects',
      onReset: () {
        ref.read(projectFilterProvider.notifier).resetAdvancedFilters();
      },
      onApply: () {},
      builder: (sheetContext) {
        return Consumer(
          builder: (context, sheetRef, _) {
            final state = sheetRef.watch(projectFilterProvider);
            final notifier = sheetRef.read(projectFilterProvider.notifier);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sort By', style: context.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ProjectSortOption.values.map((option) {
                    return ChoiceChip(
                      label: Text(option.label),
                      selected: state.sort == option,
                      onSelected: (_) => notifier.setSort(option),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppConstants.spaceMd),
                Text('Platform', style: context.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All Platforms'),
                      selected: state.platform == null,
                      onSelected: (_) => notifier.setPlatform(null),
                    ),
                    ...ProjectPlatform.values.map(
                      (p) => ChoiceChip(
                        label: Text(p.label),
                        selected: state.platform == p,
                        onSelected: (_) => notifier.setPlatform(p),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceMd),
                Text('Priority', style: context.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Any Priority'),
                      selected: state.priority == null,
                      onSelected: (_) => notifier.setPriority(null),
                    ),
                    ...ProjectPriority.values.map(
                      (p) => ChoiceChip(
                        label: Text(p.label),
                        selected: state.priority == p,
                        onSelected: (_) => notifier.setPriority(p),
                      ),
                    ),
                  ],
                ),
                categoriesAsync.when(
                  data: (categories) {
                    if (categories.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppConstants.spaceMd),
                        Text('Category', style: context.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('All Categories'),
                              selected: state.categoryId == null,
                              onSelected: (_) => notifier.setCategoryId(null),
                            ),
                            ...categories.map(
                              (c) => ChoiceChip(
                                label: Text(c.name),
                                selected: state.categoryId == c.id,
                                onSelected: (_) => notifier.setCategoryId(c.id),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final filter = ref.watch(projectFilterProvider);
    final filterNotifier = ref.read(projectFilterProvider.notifier);
    final filteredProjectsAsync = ref.watch(filteredProjectsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Projects'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: AppButton(
              label: 'New Project',
              icon: Icons.add_rounded,
              isCompact: true,
              onPressed: () => context.push('/projects/new'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: Column(
            children: [
              // Search & Filter Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spaceMd,
                  AppConstants.spaceXs,
                  AppConstants.spaceMd,
                  AppConstants.spaceSm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: AppSearchField(
                        hintText: 'Search projects, languages, tech stack...',
                        onChanged: filterNotifier.setSearchQuery,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceXs),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AppButton(
                          label: 'Filter',
                          icon: Icons.tune_rounded,
                          variant: AppButtonVariant.secondary,
                          onPressed: () => _openFilterSheet(context, ref),
                        ),
                        if (filter.activeFilterCount > 0)
                          Positioned(
                            top: -4,
                            right: -4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.accent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${filter.activeFilterCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Status Filter Strip
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spaceMd,
                  ),
                  children: [
                    _StatusChip(
                      label: 'Active',
                      selected:
                          filter.status == null && !filter.includeArchived,
                      onTap: () => filterNotifier.setStatusFilter(
                        null,
                        includeArchived: false,
                      ),
                    ),
                    const SizedBox(width: 8),
                    for (final status in ProjectStatus.values) ...[
                      _StatusChip(
                        label: status.label,
                        selected: filter.status == status,
                        onTap: () => filterNotifier.setStatusFilter(
                          status,
                          includeArchived: status == ProjectStatus.archived,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceSm),

              // Project List
              Expanded(
                child: filteredProjectsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: AppEmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Error Loading Projects',
                      subtitle: error.toString(),
                    ),
                  ),
                  data: (projects) {
                    if (projects.isEmpty) {
                      final hasFilters = filter.searchQuery.trim().isNotEmpty ||
                          filter.status != null ||
                          filter.activeFilterCount > 0;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(AppConstants.spaceMd),
                        child: AppEmptyState(
                          icon: hasFilters
                              ? Icons.filter_alt_off_outlined
                              : Icons.folder_copy_outlined,
                          title: hasFilters
                              ? 'No Matching Projects'
                              : 'No Projects Created Yet',
                          subtitle: hasFilters
                              ? 'Adjust your search query or status filters to view projects.'
                              : 'Create your first software project to track features, bugs, tasks, milestones, releases, and technical documentation.',
                          actionLabel: hasFilters
                              ? 'Clear Filters'
                              : 'Create First Project',
                          actionIcon: hasFilters
                              ? Icons.refresh_rounded
                              : Icons.add_rounded,
                          onAction: () {
                            if (hasFilters) {
                              filterNotifier.setSearchQuery('');
                              filterNotifier.setStatusFilter(null);
                              filterNotifier.resetAdvancedFilters();
                            } else {
                              context.push('/projects/new');
                            }
                          },
                        ),
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final useTwoColumns = constraints.maxWidth >= 820;

                        if (!useTwoColumns) {
                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppConstants.spaceMd,
                              0,
                              AppConstants.spaceMd,
                              AppConstants.space2xl,
                            ),
                            itemCount: projects.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppConstants.spaceSm),
                            itemBuilder: (context, index) {
                              final item = projects[index];
                              return ProjectCard(
                                item: item,
                                onTap: () =>
                                    context.push('/projects/${item.project.id}'),
                              );
                            },
                          );
                        }

                        final rowCount = (projects.length / 2).ceil();
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.spaceMd,
                            0,
                            AppConstants.spaceMd,
                            AppConstants.space2xl,
                          ),
                          itemCount: rowCount,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppConstants.spaceSm),
                          itemBuilder: (context, rowIndex) {
                            final firstIndex = rowIndex * 2;
                            final secondIndex = firstIndex + 1;
                            final first = projects[firstIndex];
                            final second = secondIndex < projects.length
                                ? projects[secondIndex]
                                : null;

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ProjectCard(
                                    item: first,
                                    onTap: () => context.push(
                                      '/projects/${first.project.id}',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppConstants.spaceSm),
                                Expanded(
                                  child: second != null
                                      ? ProjectCard(
                                          item: second,
                                          onTap: () => context.push(
                                            '/projects/${second.project.id}',
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? colors.accentSoft : colors.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(
            color: selected ? colors.accent : colors.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: context.textTheme.labelMedium?.copyWith(
            color: selected ? colors.accent : colors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
