import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/bugs/presentation/widgets/bug_form_sheet.dart';
import 'package:dev_track/features/dashboard/domain/entities/dashboard_entities.dart';
import 'package:dev_track/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:dev_track/features/dashboard/presentation/widgets/statistic_card.dart';
import 'package:dev_track/features/developer_log/presentation/widgets/developer_log_form_sheet.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/projects/presentation/widgets/project_card.dart';
import 'package:dev_track/features/tasks/presentation/widgets/task_form_sheet.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/widgets/activity_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _openQuickTask(
    BuildContext context,
    WidgetRef ref, {
    required bool hasProjects,
  }) {
    if (!hasProjects) {
      _promptCreateProjectFirst(context, 'Task');
      return;
    }

    final projects =
        ref.read(allProjectsStreamProvider).valueOrNull ?? const [];
    if (projects.isEmpty) return;

    TaskFormSheet.show(
      context,
      initialProjectId: projects.first.project.id,
      allowProjectSelection: true,
    );
  }

  void _openQuickBug(
    BuildContext context,
    WidgetRef ref, {
    required bool hasProjects,
  }) {
    if (!hasProjects) {
      _promptCreateProjectFirst(context, 'Bug');
      return;
    }

    final projects =
        ref.read(allProjectsStreamProvider).valueOrNull ?? const [];
    if (projects.isEmpty) return;

    BugFormSheet.show(
      context,
      initialProjectId: projects.first.project.id,
      allowProjectSelection: true,
    );
  }

  void _openQuickNote(
    BuildContext context,
    WidgetRef ref, {
    required bool hasProjects,
  }) {
    if (!hasProjects) {
      _promptCreateProjectFirst(context, 'Note');
      return;
    }

    final projects =
        ref.read(allProjectsStreamProvider).valueOrNull ?? const [];
    if (projects.isEmpty) return;

    context.push(
      '/notes/new?projectId=${projects.first.project.id}&selectProject=true',
    );
  }

  void _openQuickDevLog(
    BuildContext context,
    WidgetRef ref, {
    required bool hasProjects,
  }) {
    if (!hasProjects) {
      _promptCreateProjectFirst(context, 'Developer Log');
      return;
    }

    final projects =
        ref.read(allProjectsStreamProvider).valueOrNull ?? const [];
    if (projects.isEmpty) return;

    DeveloperLogFormSheet.show(
      context,
      initialProjectId: projects.first.project.id,
    );
  }

  void _promptCreateProjectFirst(BuildContext context, String itemName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Create a project first before adding a $itemName.'),
        action: SnackBarAction(
          label: 'New Project',
          onPressed: () => context.push('/projects/new'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final dashboardAsync = ref.watch(dashboardDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_greeting()}, Developer',
              style: context.textTheme.headlineSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              AppDateUtils.formatDate(
                DateTime.now(),
                pattern: prefs.dateFormat,
              ),
              style: context.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Global Search',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            tooltip: 'Schedule Calendar',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => context.push('/calendar'),
          ),
          IconButton(
            tooltip: 'New Project',
            icon: const Icon(Icons.add_box_outlined),
            onPressed: () => context.push('/projects/new'),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.go('/settings'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: dashboardAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Dashboard Unavailable',
            subtitle: error.toString(),
          ),
        ),
        data: (data) {
          final stats = data.stats;
          final hasProjects = stats.totalProjects > 0;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppConstants.maxContentWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spaceMd,
                  AppConstants.spaceXs,
                  AppConstants.spaceMd,
                  AppConstants.space2xl,
                ),
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final columns = width >= 920 ? 5 : (width >= 600 ? 3 : 2);
                      final cards = [
                        StatisticCard(
                          label: 'Total Projects',
                          value: '${stats.totalProjects}',
                          icon: Icons.folder_outlined,
                          accentColor: colors.accent,
                          onTap: () {
                            ref
                                .read(projectFilterProvider.notifier)
                                .setStatusFilter(null, includeArchived: true);
                            context.go('/projects');
                          },
                        ),
                        StatisticCard(
                          label: 'Active',
                          value: '${stats.activeProjects}',
                          icon: Icons.bolt_rounded,
                          accentColor: colors.info,
                          onTap: () {
                            ref
                                .read(projectFilterProvider.notifier)
                                .setStatusFilter(ProjectStatus.inProgress);
                            context.go('/projects');
                          },
                        ),
                        StatisticCard(
                          label: 'Completed',
                          value: '${stats.completedProjects}',
                          icon: Icons.verified_outlined,
                          accentColor: colors.success,
                          onTap: () {
                            ref
                                .read(projectFilterProvider.notifier)
                                .setStatusFilter(ProjectStatus.completed);
                            context.go('/projects');
                          },
                        ),
                        StatisticCard(
                          label: 'Open Bugs',
                          value: '${stats.openBugs}',
                          icon: Icons.bug_report_outlined,
                          accentColor: colors.danger,
                          onTap: () => context.go('/projects'),
                        ),
                        StatisticCard(
                          label: 'Pending Tasks',
                          value: '${stats.pendingTasks}',
                          icon: Icons.checklist_rounded,
                          accentColor: colors.warning,
                          onTap: () => context.go('/projects'),
                        ),
                      ];

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: AppConstants.spaceSm,
                          mainAxisSpacing: AppConstants.spaceSm,
                          mainAxisExtent: 92,
                        ),
                        itemCount: cards.length,
                        itemBuilder: (context, index) => cards[index],
                      );
                    },
                  ),
                  const SizedBox(height: AppConstants.spaceLg),

                  // Quick Actions Bar
                  Text('Quick Actions', style: context.textTheme.titleSmall),
                  const SizedBox(height: AppConstants.spaceXs),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        AppButton(
                          label: 'New Project',
                          icon: Icons.create_new_folder_outlined,
                          isCompact: true,
                          onPressed: () => context.push('/projects/new'),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: 'New Task',
                          icon: Icons.add_task_rounded,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: () => _openQuickTask(
                            context,
                            ref,
                            hasProjects: hasProjects,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: 'Report Bug',
                          icon: Icons.bug_report_outlined,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: () => _openQuickBug(
                            context,
                            ref,
                            hasProjects: hasProjects,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: 'New Note',
                          icon: Icons.note_add_outlined,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: () => _openQuickNote(
                            context,
                            ref,
                            hasProjects: hasProjects,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: 'Dev Log',
                          icon: Icons.history_edu_outlined,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: () => _openQuickDevLog(
                            context,
                            ref,
                            hasProjects: hasProjects,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceLg),

                  // Active Projects Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Active Projects (${stats.activeProjects})',
                        style: context.textTheme.titleMedium,
                      ),
                      if (hasProjects)
                        AppButton(
                          label: 'View All',
                          variant: AppButtonVariant.ghost,
                          isCompact: true,
                          onPressed: () => context.go('/projects'),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  if (data.activeProjects.isEmpty)
                    AppEmptyState(
                      icon: Icons.rocket_launch_outlined,
                      title: hasProjects
                          ? 'No Active Projects Right Now'
                          : 'Start Your First Project',
                      subtitle: hasProjects
                          ? 'All existing projects are currently Completed, On Hold, or Archived.'
                          : 'Create a project to organize features, track bugs, manage tasks, write technical notes, and monitor release progress.',
                      actionLabel: 'Create Project',
                      actionIcon: Icons.add_rounded,
                      onAction: () => context.push('/projects/new'),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoCols = constraints.maxWidth >= 820;
                        if (!twoCols) {
                          return Column(
                            children: [
                              for (int i = 0;
                                  i < data.activeProjects.length;
                                  i++) ...[
                                ProjectCard(
                                  item: data.activeProjects[i],
                                  compact: true,
                                  onTap: () => context.push(
                                    '/projects/${data.activeProjects[i].project.id}',
                                  ),
                                ),
                                if (i < data.activeProjects.length - 1)
                                  const SizedBox(height: AppConstants.spaceSm),
                              ],
                            ],
                          );
                        }

                        final rows = (data.activeProjects.length / 2).ceil();
                        return Column(
                          children: [
                            for (int r = 0; r < rows; r++) ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: ProjectCard(
                                      item: data.activeProjects[r * 2],
                                      compact: true,
                                      onTap: () => context.push(
                                        '/projects/${data.activeProjects[r * 2].project.id}',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppConstants.spaceSm),
                                  Expanded(
                                    child: (r * 2 + 1) <
                                            data.activeProjects.length
                                        ? ProjectCard(
                                            item:
                                                data.activeProjects[r * 2 + 1],
                                            compact: true,
                                            onTap: () => context.push(
                                              '/projects/${data.activeProjects[r * 2 + 1].project.id}',
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                              if (r < rows - 1)
                                const SizedBox(height: AppConstants.spaceSm),
                            ],
                          ],
                        );
                      },
                    ),
                  const SizedBox(height: AppConstants.spaceLg),

                  // Upcoming Work & Recent Activity
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 860;
                      final upcomingSection = _UpcomingWorkSection(
                        items: data.upcomingWork,
                        dateFormat: prefs.dateFormat,
                      );
                      final activitySection = _RecentActivitySection(
                        items: data.recentActivity,
                      );

                      if (isWide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: upcomingSection),
                            const SizedBox(width: AppConstants.spaceMd),
                            Expanded(child: activitySection),
                          ],
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          upcomingSection,
                          const SizedBox(height: AppConstants.spaceLg),
                          activitySection,
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _UpcomingWorkSection extends StatelessWidget {
  const _UpcomingWorkSection({
    required this.items,
    required this.dateFormat,
  });

  final List<UpcomingWorkItem> items;
  final String dateFormat;

  String _kindLabel(UpcomingItemKind kind) {
    return switch (kind) {
      UpcomingItemKind.projectDeadline => 'Target',
      UpcomingItemKind.milestone => 'Milestone',
      UpcomingItemKind.feature => 'Feature',
      UpcomingItemKind.task => 'Task',
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Upcoming Deadlines & Work',
              style: context.textTheme.titleMedium,
            ),
            AppButton(
              label: 'Calendar',
              variant: AppButtonVariant.ghost,
              isCompact: true,
              onPressed: () => context.push('/calendar'),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceXs),
        if (items.isEmpty)
          const AppEmptyState(
            icon: Icons.event_available_outlined,
            title: 'No Upcoming Deadlines',
            subtitle:
                'Set expected completion dates on projects or due dates on tasks and milestones to track upcoming deadlines.',
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  InkWell(
                    onTap: () =>
                        context.push('/projects/${items[i].projectId}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spaceSm,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  items[i].title,
                                  style: context.textTheme.titleSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${items[i].projectName} • ${_kindLabel(items[i].kind)}',
                                  style: context.textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: AppDateUtils.formatDate(
                              items[i].dueDate,
                              pattern: dateFormat,
                            ),
                            tone: items[i].isOverdue
                                ? BadgeTone.danger
                                : BadgeTone.neutral,
                            showDot: items[i].isOverdue,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (i < items.length - 1) Divider(color: colors.border),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _RecentActivitySection extends StatelessWidget {
  const _RecentActivitySection({required this.items});

  final List<dynamic> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Activity', style: context.textTheme.titleMedium),
            if (items.isNotEmpty)
              AppButton(
                label: 'History',
                variant: AppButtonVariant.ghost,
                isCompact: true,
                onPressed: () => context.go('/activity'),
              ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceXs),
        if (items.isEmpty)
          const AppEmptyState(
            icon: Icons.history_rounded,
            title: 'No Recent Activity',
            subtitle:
                'Every created or updated project, completed feature, bug fix, and release is logged automatically.',
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  ActivityTile(
                    activity: items[i],
                    onTap: items[i].projectId != null
                        ? () =>
                            context.push('/projects/${items[i].projectId}')
                        : null,
                  ),
                  if (i < items.length - 1) Divider(color: colors.border),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
