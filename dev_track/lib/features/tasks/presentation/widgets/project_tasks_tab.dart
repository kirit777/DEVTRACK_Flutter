import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_dialog.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/app_search_field.dart';
import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/features/tasks/presentation/providers/task_providers.dart';
import 'package:dev_track/features/tasks/presentation/widgets/task_card.dart';
import 'package:dev_track/features/tasks/presentation/widgets/task_form_sheet.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ProjectTasksTab extends ConsumerWidget {
  const ProjectTasksTab({
    super.key,
    required this.projectId,
  });

  final String projectId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    TaskEntity task,
  ) async {
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Task',
      message: 'Delete "${task.title}" permanently?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(taskActionsProvider).deleteTask(task.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Task deleted.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final filter = ref.watch(taskFilterProvider(projectId));
    final filterNotifier = ref.read(taskFilterProvider(projectId).notifier);
    final tasksAsync = ref.watch(filteredProjectTasksProvider(projectId));
    final actions = ref.read(taskActionsProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
        child: Column(
          children: [
            // Top Controls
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
                      hintText: 'Search tasks...',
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
                    label: 'Task',
                    icon: Icons.add_rounded,
                    isCompact: true,
                    onPressed: () => TaskFormSheet.show(
                      context,
                      initialProjectId: projectId,
                    ),
                  ),
                ],
              ),
            ),

            // Due Date & Priority Filter Strip
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                ),
                children: [
                  for (final dueOpt in TaskDueFilter.values) ...[
                    _TaskFilterPill(
                      label: dueOpt.label,
                      selected: filter.dueFilter == dueOpt,
                      onTap: () => filterNotifier.setDueFilter(dueOpt),
                    ),
                    const SizedBox(width: 6),
                  ],
                  VerticalDivider(
                    width: 16,
                    indent: 6,
                    endIndent: 6,
                    color: colors.border,
                  ),
                  _TaskFilterPill(
                    label: 'Any Priority',
                    selected: filter.priority == null,
                    onTap: () => filterNotifier.setPriority(null),
                  ),
                  const SizedBox(width: 6),
                  for (final p in ProjectPriority.values) ...[
                    _TaskFilterPill(
                      label: p.label,
                      selected: filter.priority == p,
                      onTap: () => filterNotifier.setPriority(p),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceXs),

            // Tasks Body
            Expanded(
              child: tasksAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: AppEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Error Loading Tasks',
                    subtitle: error.toString(),
                  ),
                ),
                data: (tasks) {
                  if (tasks.isEmpty && !filter.isKanbanView) {
                    final hasFilters = filter.searchQuery.isNotEmpty ||
                        filter.dueFilter != TaskDueFilter.all ||
                        filter.priority != null;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: AppEmptyState(
                        icon: Icons.checklist_rounded,
                        title: hasFilters
                            ? 'No Matching Tasks'
                            : 'No Tasks Created Yet',
                        subtitle: hasFilters
                            ? 'Reset your due-date, priority, or search filters to view all tasks.'
                            : 'Create actionable tasks, set due dates, track durations, or link tasks directly to features and bugs.',
                        actionLabel:
                            hasFilters ? 'Clear Filters' : 'Add First Task',
                        actionIcon: hasFilters
                            ? Icons.refresh_rounded
                            : Icons.add_rounded,
                        onAction: () {
                          if (hasFilters) {
                            filterNotifier.resetFilters();
                          } else {
                            TaskFormSheet.show(
                              context,
                              initialProjectId: projectId,
                            );
                          }
                        },
                      ),
                    );
                  }

                  if (filter.isKanbanView) {
                    return _TaskKanbanBoard(
                      projectId: projectId,
                      tasks: tasks,
                      dateFormat: prefs.dateFormat,
                      onStatusChanged: actions.updateStatus,
                      onDelete: (task) => _confirmDelete(context, ref, task),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spaceMd,
                      AppConstants.spaceXs,
                      AppConstants.spaceMd,
                      AppConstants.space2xl,
                    ),
                    itemCount: tasks.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppConstants.spaceSm),
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return TaskCard(
                        task: task,
                        dateFormat: prefs.dateFormat,
                        onTap: () => TaskFormSheet.show(
                          context,
                          initialProjectId: projectId,
                          existingTask: task,
                        ),
                        onStatusChanged: (status) =>
                            actions.updateStatus(task.id, status),
                        onDelete: () => _confirmDelete(context, ref, task),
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

class _TaskKanbanBoard extends StatelessWidget {
  const _TaskKanbanBoard({
    required this.projectId,
    required this.tasks,
    required this.dateFormat,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final String projectId;
  final List<TaskEntity> tasks;
  final String dateFormat;
  final Future<void> Function(String id, TaskStatus status) onStatusChanged;
  final ValueChanged<TaskEntity> onDelete;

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
      itemCount: TaskStatus.values.length,
      separatorBuilder: (_, __) => const SizedBox(width: AppConstants.spaceSm),
      itemBuilder: (context, index) {
        final columnStatus = TaskStatus.values[index];
        final columnItems =
            tasks.where((t) => t.status == columnStatus).toList();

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
                    tooltip: 'Add ${columnStatus.label} task',
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    onPressed: () => TaskFormSheet.show(
                      context,
                      initialProjectId: projectId,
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
                          'No ${columnStatus.label.toLowerCase()} tasks',
                          style: context.textTheme.bodySmall,
                        ),
                      )
                    : ListView.separated(
                        itemCount: columnItems.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppConstants.spaceXs),
                        itemBuilder: (context, itemIndex) {
                          final task = columnItems[itemIndex];
                          return TaskCard(
                            task: task,
                            dateFormat: dateFormat,
                            compact: true,
                            onTap: () => TaskFormSheet.show(
                              context,
                              initialProjectId: projectId,
                              existingTask: task,
                            ),
                            onStatusChanged: (status) =>
                                onStatusChanged(task.id, status),
                            onDelete: () => onDelete(task),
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

class _TaskFilterPill extends StatelessWidget {
  const _TaskFilterPill({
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
