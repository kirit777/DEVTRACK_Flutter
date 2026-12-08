import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/app_search_field.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/features/bugs/presentation/providers/bug_providers.dart';
import 'package:dev_track/features/bugs/presentation/widgets/bug_card.dart';
import 'package:dev_track/features/bugs/presentation/widgets/bug_detail_sheet.dart';
import 'package:dev_track/features/bugs/presentation/widgets/bug_form_sheet.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ProjectBugsTab extends ConsumerWidget {
  const ProjectBugsTab({
    super.key,
    required this.projectId,
  });

  final String projectId;

  Future<void> _handleQuickStatus(
    BuildContext context,
    WidgetRef ref,
    BugEntity bug,
    BugStatus nextStatus,
  ) async {
    if (nextStatus == BugStatus.reopened) {
      await ref.read(bugActionsProvider).updateStatus(
            bug.id,
            BugStatus.reopened,
            reopenReason: 'Reopened from issue list',
          );
      return;
    }
    await ref.read(bugActionsProvider).updateStatus(bug.id, nextStatus);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final filter = ref.watch(bugFilterProvider(projectId));
    final filterNotifier = ref.read(bugFilterProvider(projectId).notifier);
    final statsAsync = ref.watch(projectBugStatsProvider(projectId));
    final bugsAsync = ref.watch(filteredProjectBugsProvider(projectId));
    final historyGroupsAsync =
        ref.watch(bugDateHistoryGroupsProvider(projectId));

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
        child: Column(
          children: [
            // Bug Statistics Header
            statsAsync.when(
              data: (stats) {
                if (stats.totalBugs == 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spaceMd,
                    AppConstants.spaceMd,
                    AppConstants.spaceMd,
                    0,
                  ),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spaceSm,
                      vertical: 10,
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _BugStatItem(
                            label: 'Open',
                            value:
                                '${stats.openBugs + stats.inProgressBugs + stats.reopenedBugs}',
                            color: colors.danger,
                          ),
                          _StatDivider(color: colors.border),
                          _BugStatItem(
                            label: 'Fixed',
                            value: '${stats.totalResolvedCount}',
                            color: colors.success,
                          ),
                          _StatDivider(color: colors.border),
                          _BugStatItem(
                            label: 'Reopened',
                            value: '${stats.reopenedBugs}',
                            color: colors.warning,
                          ),
                          _StatDivider(color: colors.border),
                          _BugStatItem(
                            label: 'Critical',
                            value: '${stats.criticalBugs}',
                            color: colors.danger,
                          ),
                          _StatDivider(color: colors.border),
                          _BugStatItem(
                            label: 'Avg Resolution',
                            value: stats.formattedAverageResolutionTime,
                            color: colors.accent,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // Search, View Mode & Report Button
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spaceMd,
                AppConstants.spaceSm,
                AppConstants.spaceMd,
                AppConstants.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppSearchField(
                      hintText: 'Search bugs, steps, version...',
                      onChanged: filterNotifier.setSearchQuery,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.bug_report_outlined, size: 17),
                        tooltip: 'Issues List',
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.history_rounded, size: 17),
                        tooltip: 'Date History',
                      ),
                    ],
                    selected: {filter.isHistoryView},
                    onSelectionChanged: (sel) =>
                        filterNotifier.setHistoryView(sel.first),
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    label: 'Bug',
                    icon: Icons.add_rounded,
                    isCompact: true,
                    onPressed: () => BugFormSheet.show(
                      context,
                      initialProjectId: projectId,
                    ),
                  ),
                ],
              ),
            ),

            // Status & Severity Filter Bar
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                ),
                children: [
                  if (!filter.isHistoryView) ...[
                    _BugFilterPill(
                      label: 'All Bugs',
                      selected: filter.status == null,
                      onTap: () => filterNotifier.setStatus(null),
                    ),
                    const SizedBox(width: 6),
                    for (final status in BugStatus.values) ...[
                      _BugFilterPill(
                        label: status.label,
                        selected: filter.status == status,
                        onTap: () => filterNotifier.setStatus(status),
                      ),
                      const SizedBox(width: 6),
                    ],
                    VerticalDivider(
                      width: 16,
                      indent: 6,
                      endIndent: 6,
                      color: colors.border,
                    ),
                  ],
                  _BugFilterPill(
                    label: 'All Severities',
                    selected: filter.severity == null,
                    onTap: () => filterNotifier.setSeverity(null),
                  ),
                  const SizedBox(width: 6),
                  for (final sev in BugSeverity.values) ...[
                    _BugFilterPill(
                      label: sev.label,
                      selected: filter.severity == sev,
                      onTap: () => filterNotifier.setSeverity(sev),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceXs),

            // Body: Issues List OR Date-Based Bug History
            Expanded(
              child: filter.isHistoryView
                  ? _BugDateHistoryView(
                      projectId: projectId,
                      historyGroupsAsync: historyGroupsAsync,
                      dateFormat: prefs.dateFormat,
                      onQuickStatus: (bug, status) =>
                          _handleQuickStatus(context, ref, bug, status),
                    )
                  : bugsAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Padding(
                        padding: const EdgeInsets.all(AppConstants.spaceMd),
                        child: AppEmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Error Loading Bugs',
                          subtitle: err.toString(),
                        ),
                      ),
                      data: (bugs) {
                        if (bugs.isEmpty) {
                          final hasFilters = filter.searchQuery.isNotEmpty ||
                              filter.status != null ||
                              filter.severity != null ||
                              filter.priority != null;

                          return SingleChildScrollView(
                            padding: const EdgeInsets.all(AppConstants.spaceMd),
                            child: AppEmptyState(
                              icon: Icons.bug_report_outlined,
                              title: hasFilters
                                  ? 'No Matching Bugs'
                                  : 'No Bugs Reported Yet',
                              subtitle: hasFilters
                                  ? 'Clear active status, severity, or search filters to view all bug reports.'
                                  : 'Track defects with reproduction steps, expected vs. actual behavior, severity levels, resolution history, and reopen logs.',
                              actionLabel: hasFilters
                                  ? 'Clear Filters'
                                  : 'Report First Bug',
                              actionIcon: hasFilters
                                  ? Icons.refresh_rounded
                                  : Icons.add_rounded,
                              onAction: () {
                                if (hasFilters) {
                                  filterNotifier.resetFilters();
                                } else {
                                  BugFormSheet.show(
                                    context,
                                    initialProjectId: projectId,
                                  );
                                }
                              },
                            ),
                          );
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.spaceMd,
                            AppConstants.spaceXs,
                            AppConstants.spaceMd,
                            AppConstants.space2xl,
                          ),
                          itemCount: bugs.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppConstants.spaceSm),
                          itemBuilder: (context, index) {
                            final bug = bugs[index];
                            return BugCard(
                              bug: bug,
                              dateFormat: prefs.dateFormat,
                              onTap: () => BugDetailSheet.show(
                                context,
                                projectId: projectId,
                                bugId: bug.id,
                              ),
                              onStatusAction: (status) =>
                                  _handleQuickStatus(context, ref, bug, status),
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

class _BugDateHistoryView extends StatelessWidget {
  const _BugDateHistoryView({
    required this.projectId,
    required this.historyGroupsAsync,
    required this.dateFormat,
    required this.onQuickStatus,
  });

  final String projectId;
  final AsyncValue<List<BugDateHistoryGroup>> historyGroupsAsync;
  final String dateFormat;
  final Future<void> Function(BugEntity bug, BugStatus status) onQuickStatus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return historyGroupsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Error Loading Bug History',
          subtitle: err.toString(),
        ),
      ),
      data: (groups) {
        if (groups.isEmpty) {
          return const SingleChildScrollView(
            padding: EdgeInsets.all(AppConstants.spaceMd),
            child: AppEmptyState(
              icon: Icons.history_rounded,
              title: 'No Bug History Records',
              subtitle:
                  'Bugs reported today, fixed today, fixed this week/month, and reopened issues will appear grouped chronologically here.',
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceMd,
            AppConstants.spaceXs,
            AppConstants.spaceMd,
            AppConstants.space2xl,
          ),
          itemCount: groups.length,
          itemBuilder: (context, groupIndex) {
            final group = groups[groupIndex];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        group.category.label,
                        style: context.textTheme.titleSmall,
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: colors.border, width: 1),
                        ),
                        child: Text(
                          '${group.bugs.length}',
                          style: AppTextStyles.codeStyle(
                            color: colors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  for (int i = 0; i < group.bugs.length; i++) ...[
                    BugCard(
                      bug: group.bugs[i],
                      dateFormat: dateFormat,
                      onTap: () => BugDetailSheet.show(
                        context,
                        projectId: projectId,
                        bugId: group.bugs[i].id,
                      ),
                      onStatusAction: (status) =>
                          onQuickStatus(group.bugs[i], status),
                    ),
                    if (i < group.bugs.length - 1)
                      const SizedBox(height: AppConstants.spaceXs),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _BugStatItem extends StatelessWidget {
  const _BugStatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTextStyles.codeStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      color: color,
    );
  }
}

class _BugFilterPill extends StatelessWidget {
  const _BugFilterPill({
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
