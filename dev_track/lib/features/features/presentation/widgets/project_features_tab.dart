import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/app_search_field.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/features/presentation/providers/feature_providers.dart';
import 'package:dev_track/features/features/presentation/widgets/feature_card.dart';
import 'package:dev_track/features/features/presentation/widgets/feature_detail_sheet.dart';
import 'package:dev_track/features/features/presentation/widgets/feature_form_sheet.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ProjectFeaturesTab extends ConsumerWidget {
  const ProjectFeaturesTab({
    super.key,
    required this.projectId,
  });

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final filter = ref.watch(featureFilterProvider(projectId));
    final filterNotifier = ref.read(featureFilterProvider(projectId).notifier);
    final featuresAsync = ref.watch(filteredProjectFeaturesProvider(projectId));
    final actions = ref.read(featureActionsProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
        child: Column(
          children: [
            // Controls Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spaceMd,
                AppConstants.spaceMd,
                AppConstants.spaceMd,
                AppConstants.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppSearchField(
                      hintText: 'Search features...',
                      onChanged: filterNotifier.setSearchQuery,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.view_list_rounded, size: 17),
                        tooltip: 'List View',
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.view_kanban_outlined, size: 17),
                        tooltip: 'Kanban Board',
                      ),
                    ],
                    selected: {filter.isKanbanView},
                    onSelectionChanged: (sel) =>
                        filterNotifier.setKanbanView(sel.first),
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    label: 'Feature',
                    icon: Icons.add_rounded,
                    isCompact: true,
                    onPressed: () => FeatureFormSheet.show(
                      context,
                      projectId: projectId,
                    ),
                  ),
                ],
              ),
            ),

            // Priority & Sort Filter Row
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                ),
                children: [
                  _FilterPill(
                    label: 'All Priorities',
                    selected: filter.priority == null,
                    onTap: () => filterNotifier.setPriority(null),
                  ),
                  const SizedBox(width: 6),
                  for (final priority in ProjectPriority.values) ...[
                    _FilterPill(
                      label: priority.label,
                      selected: filter.priority == priority,
                      onTap: () => filterNotifier.setPriority(priority),
                    ),
                    const SizedBox(width: 6),
                  ],
                  VerticalDivider(
                    width: 16,
                    indent: 6,
                    endIndent: 6,
                    color: colors.border,
                  ),
                  for (final sortOpt in FeatureSortOption.values) ...[
                    _FilterPill(
                      label: 'Sort: ${sortOpt.label}',
                      selected: filter.sort == sortOpt,
                      onTap: () => filterNotifier.setSort(sortOpt),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceXs),

            // Content Area
            Expanded(
              child: featuresAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: AppEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Error Loading Features',
                    subtitle: error.toString(),
                  ),
                ),
                data: (features) {
                  if (features.isEmpty && !filter.isKanbanView) {
                    final hasFilters =
                        filter.searchQuery.isNotEmpty || filter.priority != null;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: AppEmptyState(
                        icon: Icons.extension_outlined,
                        title: hasFilters
                            ? 'No Matching Features'
                            : 'No Features Planned Yet',
                        subtitle: hasFilters
                            ? 'Clear active search or priority filters to view all project features.'
                            : 'Break down your product roadmap into features with effort estimates, due dates, and linked implementation tasks.',
                        actionLabel:
                            hasFilters ? 'Clear Filters' : 'Add First Feature',
                        actionIcon: hasFilters
                            ? Icons.refresh_rounded
                            : Icons.add_rounded,
                        onAction: () {
                          if (hasFilters) {
                            filterNotifier.resetFilters();
                          } else {
                            FeatureFormSheet.show(
                              context,
                              projectId: projectId,
                            );
                          }
                        },
                      ),
                    );
                  }

                  if (filter.isKanbanView) {
                    return _FeatureKanbanBoard(
                      projectId: projectId,
                      features: features,
                      dateFormat: prefs.dateFormat,
                      onStatusChanged: actions.updateStatus,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spaceMd,
                      AppConstants.spaceXs,
                      AppConstants.spaceMd,
                      AppConstants.space2xl,
                    ),
                    itemCount: features.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppConstants.spaceSm),
                    itemBuilder: (context, index) {
                      final feature = features[index];
                      return FeatureCard(
                        feature: feature,
                        dateFormat: prefs.dateFormat,
                        onTap: () => FeatureDetailSheet.show(context, feature),
                        onStatusChanged: (status) =>
                            actions.updateStatus(feature.id, status),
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

class _FeatureKanbanBoard extends StatelessWidget {
  const _FeatureKanbanBoard({
    required this.projectId,
    required this.features,
    required this.dateFormat,
    required this.onStatusChanged,
  });

  final String projectId;
  final List<FeatureEntity> features;
  final String dateFormat;
  final Future<void> Function(String id, FeatureStatus status) onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceMd,
        AppConstants.spaceXs,
        AppConstants.spaceMd,
        AppConstants.spaceLg,
      ),
      itemCount: FeatureStatus.values.length,
      separatorBuilder: (_, __) => const SizedBox(width: AppConstants.spaceSm),
      itemBuilder: (context, index) {
        final columnStatus = FeatureStatus.values[index];
        final columnItems =
            features.where((f) => f.status == columnStatus).toList();

        return Container(
          width: 292,
          padding: const EdgeInsets.all(AppConstants.spaceSm),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            border: Border.all(color: colors.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      columnStatus.label,
                      style: context.textTheme.titleSmall,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: colors.border, width: 1),
                    ),
                    child: Text(
                      '${columnItems.length}',
                      style: AppTextStyles.codeStyle(
                        color: colors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Add ${columnStatus.label} feature',
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    onPressed: () => FeatureFormSheet.show(
                      context,
                      projectId: projectId,
                      initialStatus: columnStatus,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceXs),
              Expanded(
                child: columnItems.isEmpty
                    ? Center(
                        child: Text(
                          'No ${columnStatus.label.toLowerCase()} features',
                          style: context.textTheme.bodySmall,
                        ),
                      )
                    : ListView.separated(
                        itemCount: columnItems.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppConstants.spaceXs),
                        itemBuilder: (context, itemIndex) {
                          final feature = columnItems[itemIndex];
                          return FeatureCard(
                            feature: feature,
                            dateFormat: dateFormat,
                            compact: true,
                            onTap: () =>
                                FeatureDetailSheet.show(context, feature),
                            onStatusChanged: (status) =>
                                onStatusChanged(feature.id, status),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
          style: context.textTheme.labelSmall?.copyWith(
            color: selected ? colors.accent : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
