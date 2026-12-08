import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_dialog.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/app_search_field.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/features/developer_log/presentation/providers/developer_log_providers.dart';
import 'package:dev_track/features/developer_log/presentation/widgets/developer_log_calendar_view.dart';
import 'package:dev_track/features/developer_log/presentation/widgets/developer_log_card.dart';
import 'package:dev_track/features/developer_log/presentation/widgets/developer_log_form_sheet.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/widgets/activity_tile.dart';

final globalActivityTypeFilterProvider =
    StateProvider<ActivityType?>((ref) => null);

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  void _openNewLog(
    BuildContext context,
    WidgetRef ref, {
    DateTime? initialDate,
  }) {
    final projects =
        ref.read(allProjectsStreamProvider).valueOrNull ?? const [];
    if (projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Create a project first before recording a Developer Log.',
          ),
          action: SnackBarAction(
            label: 'New Project',
            onPressed: () => context.push('/projects/new'),
          ),
        ),
      );
      return;
    }

    final selectedProjectFilter = ref.read(devLogFilterProvider).projectId;
    DeveloperLogFormSheet.show(
      context,
      initialProjectId: selectedProjectFilter ?? projects.first.project.id,
      initialDate: initialDate,
    );
  }

  Future<void> _confirmDeleteLog(
    BuildContext context,
    WidgetRef ref,
    DeveloperLogEntity log,
  ) async {
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Developer Log',
      message: 'Delete this log entry permanently?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(developerLogActionsProvider).deleteLog(log.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Developer log deleted.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Activity & Journal'),
          actions: [
            IconButton(
              tooltip: 'Schedule Calendar',
              icon: const Icon(Icons.calendar_month_outlined),
              onPressed: () => context.push('/calendar'),
            ),
            IconButton(
              tooltip: 'Global Search',
              icon: const Icon(Icons.search_rounded),
              onPressed: () => context.push('/search'),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: AppButton(
                label: 'Dev Log',
                icon: Icons.add_rounded,
                isCompact: true,
                onPressed: () => _openNewLog(context, ref),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(44),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: colors.border, width: 1),
                ),
              ),
              child: TabBar(
                indicatorColor: colors.accent,
                indicatorWeight: 2.5,
                labelColor: colors.accent,
                unselectedLabelColor: colors.textSecondary,
                labelStyle: context.textTheme.labelLarge,
                tabs: const [
                  Tab(text: 'Developer Journal'),
                  Tab(text: 'Activity History'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            _DeveloperJournalTab(
              onCreateLog: ({DateTime? initialDate}) =>
                  _openNewLog(context, ref, initialDate: initialDate),
              onDeleteLog: (log) => _confirmDeleteLog(context, ref, log),
            ),
            const _GlobalActivityTab(),
          ],
        ),
      ),
    );
  }
}

class _DeveloperJournalTab extends ConsumerWidget {
  const _DeveloperJournalTab({
    required this.onCreateLog,
    required this.onDeleteLog,
  });

  final void Function({DateTime? initialDate}) onCreateLog;
  final ValueChanged<DeveloperLogEntity> onDeleteLog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final filter = ref.watch(devLogFilterProvider);
    final filterNotifier = ref.read(devLogFilterProvider.notifier);
    final logsAsync = ref.watch(filteredDeveloperLogsProvider);
    final projectsAsync = ref.watch(allProjectsStreamProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
        child: Column(
          children: [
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
                      hintText: 'Search work summaries, blockers...',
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
                        tooltip: 'Chronological List',
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.calendar_month_outlined, size: 17),
                        tooltip: 'Calendar View',
                      ),
                    ],
                    selected: {filter.isCalendarView},
                    onSelectionChanged: (sel) =>
                        filterNotifier.setCalendarView(sel.first),
                  ),
                ],
              ),
            ),
            projectsAsync.when(
              data: (projects) {
                if (projects.isEmpty) return const SizedBox.shrink();
                return SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spaceMd,
                    ),
                    children: [
                      _LogProjectPill(
                        label: 'All Projects',
                        selected: filter.projectId == null,
                        onTap: () => filterNotifier.setProjectId(null),
                      ),
                      const SizedBox(width: 6),
                      for (final item in projects) ...[
                        _LogProjectPill(
                          label: item.project.name,
                          selected: filter.projectId == item.project.id,
                          onTap: () => filterNotifier.setProjectId(
                            filter.projectId == item.project.id
                                ? null
                                : item.project.id,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: AppConstants.spaceXs),
            Expanded(
              child: logsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: AppEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Error Loading Developer Logs',
                    subtitle: err.toString(),
                  ),
                ),
                data: (logs) {
                  if (filter.isCalendarView) {
                    return DeveloperLogCalendarView(
                      logs: logs,
                      dateFormat: prefs.dateFormat,
                      onEditLog: (log) => DeveloperLogFormSheet.show(
                        context,
                        initialProjectId: log.projectId,
                        existingLog: log,
                      ),
                      onDeleteLog: onDeleteLog,
                      onCreateForDate: (date) => onCreateLog(initialDate: date),
                    );
                  }

                  if (logs.isEmpty) {
                    final hasFilters = filter.searchQuery.isNotEmpty ||
                        filter.projectId != null;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: AppEmptyState(
                        icon: Icons.history_edu_outlined,
                        title: hasFilters
                            ? 'No Matching Developer Logs'
                            : 'Start Your Developer Journal',
                        subtitle: hasFilters
                            ? 'Clear active project or search filters to view all logged entries.'
                            : 'Record daily engineering progress, time spent, solved problems, and pending tasks across your projects.',
                        actionLabel:
                            hasFilters ? 'Clear Filters' : 'Record First Log',
                        actionIcon: hasFilters
                            ? Icons.refresh_rounded
                            : Icons.add_rounded,
                        onAction: () {
                          if (hasFilters) {
                            filterNotifier.resetFilters();
                          } else {
                            onCreateLog();
                          }
                        },
                      ),
                    );
                  }

                  final totalMinutes = logs.fold<int>(
                    0,
                    (sum, item) => sum + item.timeSpentMinutes,
                  );

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spaceMd,
                      AppConstants.spaceXs,
                      AppConstants.spaceMd,
                      AppConstants.space2xl,
                    ),
                    itemCount: logs.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppConstants.spaceSm,
                          ),
                          child: AppCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.spaceMd,
                              vertical: 10,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${logs.length} ${logs.length == 1 ? 'Entry' : 'Entries'} Logged',
                                  style: context.textTheme.labelMedium,
                                ),
                                Text(
                                  'Total Time: ${AppFormatUtils.formatDurationMinutes(totalMinutes)}',
                                  style: AppTextStyles.codeStyle(
                                    color: colors.accent,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final log = logs[index - 1];
                      final previousLog = index > 1 ? logs[index - 2] : null;
                      final showDateHeader = previousLog == null ||
                          previousLog.logDate.year != log.logDate.year ||
                          previousLog.logDate.month != log.logDate.month ||
                          previousLog.logDate.day != log.logDate.day;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showDateHeader) ...[
                            if (index > 1)
                              const SizedBox(height: AppConstants.spaceMd),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                AppDateUtils.formatDayGroupHeader(log.logDate),
                                style: context.textTheme.titleSmall,
                              ),
                            ),
                          ],
                          DeveloperLogCard(
                            log: log,
                            dateFormat: prefs.dateFormat,
                            onTap: () => DeveloperLogFormSheet.show(
                              context,
                              initialProjectId: log.projectId,
                              existingLog: log,
                            ),
                            onDelete: () => onDeleteLog(log),
                          ),
                          const SizedBox(height: AppConstants.spaceXs),
                        ],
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

class _GlobalActivityTab extends ConsumerWidget {
  const _GlobalActivityTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityAsync = ref.watch(globalActivityStreamProvider);
    final selectedType = ref.watch(globalActivityTypeFilterProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: Column(
          children: [
            const SizedBox(height: AppConstants.spaceSm),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                ),
                children: [
                  _LogProjectPill(
                    label: 'All Events',
                    selected: selectedType == null,
                    onTap: () => ref
                        .read(globalActivityTypeFilterProvider.notifier)
                        .state = null,
                  ),
                  const SizedBox(width: 6),
                  for (final type in ActivityType.values) ...[
                    _LogProjectPill(
                      label: type.label,
                      selected: selectedType == type,
                      onTap: () => ref
                          .read(globalActivityTypeFilterProvider.notifier)
                          .state = selectedType == type ? null : type,
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceXs),
            Expanded(
              child: activityAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: AppEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Failed to Load Activity',
                    subtitle: err.toString(),
                  ),
                ),
                data: (rawItems) {
                  final items = selectedType == null
                      ? rawItems
                      : rawItems
                          .where((a) => a.activityType == selectedType)
                          .toList();

                  if (items.isEmpty) {
                    return const SingleChildScrollView(
                      padding: EdgeInsets.all(AppConstants.spaceMd),
                      child: AppEmptyState(
                        icon: Icons.history_rounded,
                        title: 'No Matching Activity',
                        subtitle:
                            'All project creations, feature completions, bug fixes, tasks, notes, and releases appear here chronologically.',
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
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final prev = index > 0 ? items[index - 1] : null;
                      final showHeader = prev == null ||
                          prev.occurredAt.year != item.occurredAt.year ||
                          prev.occurredAt.month != item.occurredAt.month ||
                          prev.occurredAt.day != item.occurredAt.day;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showHeader) ...[
                            if (index > 0)
                              const SizedBox(height: AppConstants.spaceMd),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                AppDateUtils.formatDayGroupHeader(
                                  item.occurredAt,
                                ),
                                style: context.textTheme.titleSmall,
                              ),
                            ),
                          ],
                          AppCard(
                            padding: EdgeInsets.zero,
                            child: ActivityTile(
                              activity: item,
                              onTap: item.projectId != null
                                  ? () =>
                                      context.push('/projects/${item.projectId}')
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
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

class _LogProjectPill extends StatelessWidget {
  const _LogProjectPill({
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
