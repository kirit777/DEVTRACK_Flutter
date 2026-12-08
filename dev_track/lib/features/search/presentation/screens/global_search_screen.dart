import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/app_search_field.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/search/domain/entities/search_result_entity.dart';
import 'package:dev_track/features/search/presentation/providers/search_providers.dart';

class GlobalSearchScreen extends ConsumerWidget {
  const GlobalSearchScreen({super.key});

  IconData _categoryIcon(SearchResultCategory category) {
    return switch (category) {
      SearchResultCategory.all => Icons.search_rounded,
      SearchResultCategory.projects => Icons.folder_outlined,
      SearchResultCategory.features => Icons.extension_outlined,
      SearchResultCategory.bugs => Icons.bug_report_outlined,
      SearchResultCategory.tasks => Icons.checklist_rounded,
      SearchResultCategory.notes => Icons.description_outlined,
      SearchResultCategory.developerLogs => Icons.history_edu_outlined,
      SearchResultCategory.releases => Icons.new_releases_outlined,
    };
  }

  BadgeTone _categoryTone(SearchResultCategory category) {
    return switch (category) {
      SearchResultCategory.projects => BadgeTone.accent,
      SearchResultCategory.features => BadgeTone.info,
      SearchResultCategory.bugs => BadgeTone.danger,
      SearchResultCategory.tasks => BadgeTone.warning,
      SearchResultCategory.releases => BadgeTone.success,
      _ => BadgeTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final query = ref.watch(globalSearchQueryProvider);
    final selectedCategory = ref.watch(globalSearchCategoryProvider);
    final resultsAsync = ref.watch(globalSearchResultsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Global Workspace Search'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spaceMd,
                  AppConstants.spaceXs,
                  AppConstants.spaceMd,
                  AppConstants.spaceXs,
                ),
                child: AppSearchField(
                  autofocus: true,
                  hintText:
                      'Search projects, features, bugs, tasks, notes, logs, releases...',
                  onChanged: (value) => ref
                      .read(globalSearchQueryProvider.notifier)
                      .state = value,
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spaceMd,
                  ),
                  children: [
                    for (final cat in SearchResultCategory.values) ...[
                      InkWell(
                        onTap: () => ref
                            .read(globalSearchCategoryProvider.notifier)
                            .state = cat,
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusMd),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selectedCategory == cat
                                ? colors.accentSoft
                                : colors.surface,
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusMd),
                            border: Border.all(
                              color: selectedCategory == cat
                                  ? colors.accent
                                  : colors.border,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            cat.label,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: selectedCategory == cat
                                  ? colors.accent
                                  : colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              Expanded(
                child: query.trim().isEmpty
                    ? const SingleChildScrollView(
                        padding: EdgeInsets.all(AppConstants.spaceMd),
                        child: AppEmptyState(
                          icon: Icons.manage_search_rounded,
                          title: 'Search Across Your Entire Workspace',
                          subtitle:
                              'Type a keyword, version number, error message, or tag to find matching records offline across all 7 workspace modules.',
                        ),
                      )
                    : resultsAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (err, _) => Padding(
                          padding: const EdgeInsets.all(AppConstants.spaceMd),
                          child: AppEmptyState(
                            icon: Icons.error_outline_rounded,
                            title: 'Search Failed',
                            subtitle: err.toString(),
                          ),
                        ),
                        data: (results) {
                          if (results.isEmpty) {
                            return SingleChildScrollView(
                              padding: const EdgeInsets.all(AppConstants.spaceMd),
                              child: AppEmptyState(
                                icon: Icons.search_off_rounded,
                                title: 'No Matching Results',
                                subtitle:
                                    'No records matched "${query.trim()}" in ${selectedCategory.label}.',
                              ),
                            );
                          }

                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppConstants.spaceMd,
                              0,
                              AppConstants.spaceMd,
                              AppConstants.space2xl,
                            ),
                            itemCount: results.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppConstants.spaceXs),
                            itemBuilder: (context, index) {
                              final item = results[index];
                              return AppCard(
                                onTap: () => context.push(item.routePath),
                                padding:
                                    const EdgeInsets.all(AppConstants.spaceSm),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: colors.surfaceElevated,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: colors.border,
                                          width: 1,
                                        ),
                                      ),
                                      child: Icon(
                                        _categoryIcon(item.category),
                                        size: 17,
                                        color: colors.accent,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            style: context.textTheme.titleSmall,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.subtitle,
                                            style: context.textTheme.bodySmall,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${item.projectName} • ${AppDateUtils.formatRelative(item.timestamp)}',
                                            style: context.textTheme.labelSmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusBadge(
                                      label: item.category.label,
                                      tone: _categoryTone(item.category),
                                      showDot: false,
                                    ),
                                  ],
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
      ),
    );
  }
}
