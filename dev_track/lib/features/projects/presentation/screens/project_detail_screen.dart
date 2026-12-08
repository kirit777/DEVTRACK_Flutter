import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/utils/project_icon_helper.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_dialog.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/priority_indicator.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/core/widgets/technology_chip.dart';
import 'package:dev_track/features/backup/presentation/providers/backup_providers.dart';
import 'package:dev_track/features/bugs/presentation/widgets/project_bugs_tab.dart';
import 'package:dev_track/features/features/presentation/widgets/project_features_tab.dart';
import 'package:dev_track/features/milestones/presentation/widgets/project_milestones_tab.dart';
import 'package:dev_track/features/notes/presentation/widgets/project_notes_tab.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/projects/presentation/widgets/project_progress_card.dart';
import 'package:dev_track/features/releases/presentation/widgets/project_releases_tab.dart';
import 'package:dev_track/features/tasks/presentation/widgets/project_tasks_tab.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/widgets/activity_tile.dart';

class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({
    super.key,
    required this.projectId,
  });

  final String projectId;

  BadgeTone _statusTone(ProjectStatus status) {
    return switch (status) {
      ProjectStatus.planning => BadgeTone.info,
      ProjectStatus.inProgress => BadgeTone.accent,
      ProjectStatus.onHold => BadgeTone.warning,
      ProjectStatus.completed => BadgeTone.success,
      ProjectStatus.archived => BadgeTone.neutral,
    };
  }

  Future<void> _handleMenuAction(
    BuildContext context,
    WidgetRef ref,
    ProjectEntity project,
    String action,
  ) async {
    final controller = ref.read(projectActionsProvider);
    final exportService = ref.read(exportServiceProvider);

    if (action == 'edit') {
      context.push('/projects/${project.id}/edit');
      return;
    }

    if (action == 'export_pdf') {
      final bytes = await exportService.generateWorkspaceReportPdf(
        projectId: project.id,
      );
      await Printing.sharePdf(
        bytes: bytes,
        filename: '${project.name.toLowerCase().replaceAll(' ', '_')}_report.pdf',
      );
      return;
    }

    if (action == 'export_json') {
      final file = await exportService.exportProjectJson(project.id);
      if (!context.mounted) return;
      try {
        await Share.shareXFiles(
          [XFile(file.path)],
          subject: '${project.name} Export',
        );
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported to: ${file.path}')),
        );
      }
      return;
    }

    if (action == 'archive') {
      final confirmed = await AppConfirmationDialog.show(
        context,
        title: 'Archive Project',
        message:
            'Archive "${project.name}"? It will be hidden from active views but all features, bugs, notes, and history remain preserved.',
        confirmLabel: 'Archive',
      );
      if (!confirmed || !context.mounted) return;
      await controller.archiveProject(project.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project archived.')),
      );
      return;
    }

    if (action == 'unarchive') {
      await controller.unarchiveProject(project.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project restored from archive.')),
      );
      return;
    }

    if (action == 'delete') {
      final confirmed = await AppConfirmationDialog.show(
        context,
        title: 'Delete Project Permanently',
        message:
            'Delete "${project.name}" and all linked features, bugs, tasks, notes, milestones, and releases? This action cannot be undone.',
        confirmLabel: 'Delete',
        isDestructive: true,
      );
      if (!confirmed || !context.mounted) return;
      await controller.deleteProject(project.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project deleted.')),
      );
      context.go('/projects');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final projectAsync = ref.watch(projectByIdStreamProvider(projectId));

    return projectAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Project')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Project')),
        body: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Unable to Load Project',
            subtitle: error.toString(),
            actionLabel: 'Back to Projects',
            actionIcon: Icons.arrow_back_rounded,
            onAction: () => context.go('/projects'),
          ),
        ),
      ),
      data: (item) {
        if (item == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Project Not Found')),
            body: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: AppEmptyState(
                icon: Icons.folder_off_outlined,
                title: 'Project Not Found',
                subtitle: 'This project may have been deleted.',
                actionLabel: 'Back to Projects',
                actionIcon: Icons.arrow_back_rounded,
                onAction: () => context.go('/projects'),
              ),
            ),
          );
        }

        final project = item.project;
        final brandColor = ProjectIconHelper.colorFromHex(project.colorHex);

        return DefaultTabController(
          length: 8,
          child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Back to Projects',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/projects');
                  }
                },
              ),
              title: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: brandColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: brandColor.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      ProjectIconHelper.iconFromName(project.iconName),
                      size: 16,
                      color: brandColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      project.name,
                      style: context.textTheme.headlineSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Edit Project',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => context.push('/projects/${project.id}/edit'),
                ),
                PopupMenuButton<String>(
                  tooltip: 'More actions',
                  onSelected: (value) =>
                      _handleMenuAction(context, ref, project, value),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.edit_outlined, size: 18),
                        title: Text('Edit Project'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'export_pdf',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.picture_as_pdf_outlined, size: 18),
                        title: Text('Export PDF Report'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'export_json',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.data_object_rounded, size: 18),
                        title: Text('Export Project JSON'),
                      ),
                    ),
                    const PopupMenuDivider(),
                    if (project.isArchived)
                      const PopupMenuItem(
                        value: 'unarchive',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.unarchive_outlined, size: 18),
                          title: Text('Restore from Archive'),
                        ),
                      )
                    else
                      const PopupMenuItem(
                        value: 'archive',
                        child: ListTile(
                          dense: true,
                          leading: Icon(Icons.archive_outlined, size: 18),
                          title: Text('Archive Project'),
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: Colors.redAccent,
                        ),
                        title: Text(
                          'Delete Project',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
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
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    indicatorColor: colors.accent,
                    indicatorWeight: 2.5,
                    labelColor: colors.accent,
                    unselectedLabelColor: colors.textSecondary,
                    labelStyle: context.textTheme.labelLarge,
                    tabs: [
                      const Tab(text: 'Overview'),
                      Tab(text: 'Features (${item.metrics.totalFeatures})'),
                      Tab(text: 'Bugs (${item.metrics.openBugs})'),
                      Tab(text: 'Tasks (${item.metrics.remainingTasks})'),
                      Tab(text: 'Notes (${item.metrics.notesCount})'),
                      Tab(text: 'Milestones (${item.metrics.totalMilestones})'),
                      Tab(text: 'Releases (${item.metrics.releasesCount})'),
                      const Tab(text: 'Activity'),
                    ],
                  ),
                ),
              ),
            ),
            body: TabBarView(
              children: [
                _OverviewTab(
                  item: item,
                  dateFormat: prefs.dateFormat,
                  statusTone: _statusTone(project.status),
                ),
                ProjectFeaturesTab(projectId: project.id),
                ProjectBugsTab(projectId: project.id),
                ProjectTasksTab(projectId: project.id),
                ProjectNotesTab(projectId: project.id),
                ProjectMilestonesTab(projectId: project.id),
                ProjectReleasesTab(projectId: project.id),
                _ProjectActivityTab(projectId: project.id),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.item,
    required this.dateFormat,
    required this.statusTone,
  });

  final ProjectWithStats item;
  final String dateFormat;
  final BadgeTone statusTone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final project = item.project;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(
                        label: project.status.label,
                        tone: statusTone,
                      ),
                      PriorityIndicator(
                        label: '${project.priority.label} Priority',
                        level: project.priority.weight,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusSm,
                          ),
                          border: Border.all(color: colors.border, width: 1),
                        ),
                        child: Text(
                          project.categoryName != null
                              ? '${project.platform.label} • ${project.categoryName}'
                              : project.platform.label,
                          style: context.textTheme.labelSmall,
                        ),
                      ),
                      Text(
                        'ID: ${AppFormatUtils.shortId(project.id)}',
                        style: AppTextStyles.codeStyle(
                          color: colors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Text(
                    project.description.isNotEmpty
                        ? project.description
                        : 'No project description provided yet.',
                    style: context.textTheme.bodyLarge?.copyWith(
                      color: project.description.isNotEmpty
                          ? colors.textPrimary
                          : colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Text(
                    'Created ${AppDateUtils.formatDate(project.createdAt, pattern: dateFormat)} • Updated ${AppDateUtils.formatRelative(project.updatedAt)}',
                    style: context.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            ProjectProgressCard(
              item: item,
              dateFormat: dateFormat,
            ),
            const SizedBox(height: AppConstants.spaceMd),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Technologies & Languages',
                        style: context.textTheme.titleMedium,
                      ),
                      AppButton(
                        label: 'Edit Stack',
                        variant: AppButtonVariant.ghost,
                        isCompact: true,
                        onPressed: () =>
                            context.push('/projects/${project.id}/edit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  if (project.languages.isEmpty && project.technologies.isEmpty)
                    Text(
                      'No languages or technologies configured.',
                      style: context.textTheme.bodyMedium,
                    )
                  else ...[
                    if (project.languages.isNotEmpty) ...[
                      Text('Languages', style: context.textTheme.labelSmall),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: project.languages
                            .map((lang) => TechnologyChip(label: lang))
                            .toList(),
                      ),
                      if (project.technologies.isNotEmpty)
                        const SizedBox(height: AppConstants.spaceSm),
                    ],
                    if (project.technologies.isNotEmpty) ...[
                      Text(
                        'Frameworks & Tools',
                        style: context.textTheme.labelSmall,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: project.technologies
                            .map((t) => TechnologyChip(label: t.displayLabel))
                            .toList(),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Links & Workspace Metadata',
                    style: context.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  _MetadataRow(
                    icon: Icons.code_rounded,
                    label: 'Repository',
                    value: project.githubUrl ?? 'Not linked',
                    copyable: project.githubUrl != null,
                  ),
                  const SizedBox(height: 10),
                  _MetadataRow(
                    icon: Icons.open_in_new_rounded,
                    label: 'Live URL',
                    value: project.liveUrl ?? 'Not linked',
                    copyable: project.liveUrl != null,
                  ),
                  if (project.clientName != null) ...[
                    const SizedBox(height: 10),
                    _MetadataRow(
                      icon: Icons.business_outlined,
                      label: 'Client',
                      value: project.clientName!,
                    ),
                  ],
                  if (project.additionalInfo != null) ...[
                    const SizedBox(height: AppConstants.spaceSm),
                    Divider(color: colors.border),
                    const SizedBox(height: AppConstants.spaceSm),
                    Text(
                      'Additional Notes',
                      style: context.textTheme.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      project.additionalInfo!,
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppConstants.space2xl),
          ],
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
    this.copyable = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Icon(icon, size: 16, color: colors.textMuted),
        const SizedBox(width: 8),
        SizedBox(
          width: 84,
          child: Text(label, style: context.textTheme.bodySmall),
        ),
        Expanded(
          child: Text(
            value,
            style: copyable
                ? AppTextStyles.codeStyle(color: colors.accent, fontSize: 12.5)
                : context.textTheme.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (copyable)
          IconButton(
            tooltip: 'Copy $label',
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            icon: Icon(Icons.copy_rounded, size: 15, color: colors.textMuted),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$label copied to clipboard.')),
              );
            },
          ),
      ],
    );
  }
}

class _ProjectActivityTab extends ConsumerWidget {
  const _ProjectActivityTab({required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityAsync = ref.watch(projectActivityStreamProvider(projectId));

    return activityAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Failed to Load Activity',
          subtitle: err.toString(),
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(AppConstants.spaceMd),
            child: AppEmptyState(
              icon: Icons.history_rounded,
              title: 'No Project Activity Yet',
              subtitle:
                  'Project updates, features, bug fixes, tasks, and releases will appear here chronologically.',
            ),
          );
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView.separated(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                return AppCard(
                  padding: EdgeInsets.zero,
                  child: ActivityTile(
                    activity: items[index],
                    showProjectBadge: false,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
