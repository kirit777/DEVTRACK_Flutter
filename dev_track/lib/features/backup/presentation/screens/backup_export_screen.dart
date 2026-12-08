import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/features/backup/presentation/providers/backup_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/services/backup_service.dart';

class BackupExportScreen extends ConsumerStatefulWidget {
  const BackupExportScreen({super.key});

  @override
  ConsumerState<BackupExportScreen> createState() => _BackupExportScreenState();
}

class _BackupExportScreenState extends ConsumerState<BackupExportScreen> {
  bool _isBusy = false;
  String? _selectedExportProjectId;

  Future<void> _shareFile(File file, String subject) async {
    try {
      await Share.shareXFiles([XFile(file.path)], subject: subject);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved locally to: ${file.path}')),
      );
    }
  }

  Future<void> _createFullBackup() async {
    setState(() => _isBusy = true);
    try {
      final zipFile =
          await ref.read(backupServiceProvider).createFullBackupZip();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Full backup created: ${zipFile.uri.pathSegments.last}'),
          action: SnackBarAction(
            label: 'Share',
            onPressed: () => _shareFile(zipFile, 'DevTrack Full Backup'),
          ),
        ),
      );
      ref.invalidate(workspaceStorageInfoProvider);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pickAndRestoreBackup() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
      );
      final filePath = picked?.files.single.path;
      if (filePath == null || !mounted) return;

      setState(() => _isBusy = true);
      final backupService = ref.read(backupServiceProvider);
      final validation = await backupService.validateBackupFile(filePath);
      if (!mounted) return;
      setState(() => _isBusy = false);

      if (!validation.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validation.errorMessage ?? 'Invalid backup file.'),
          ),
        );
        return;
      }

      final chosenMode = await _showRestoreConfirmationDialog(validation);
      if (chosenMode == null || !mounted) return;

      setState(() => _isBusy = true);
      final summary = await backupService.restoreBackup(
        validation,
        mode: chosenMode,
      );
      if (!mounted) return;

      ref.invalidate(allProjectsStreamProvider);
      ref.invalidate(workspaceStorageInfoProvider);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Restored ${summary.insertedRecords} records (${summary.skippedDuplicates} duplicates skipped).',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restore failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<BackupRestoreMode?> _showRestoreConfirmationDialog(
    BackupValidationResult validation,
  ) {
    final prefs = ref.read(appPreferencesProvider);
    BackupRestoreMode selectedMode = BackupRestoreMode.mergeSkipDuplicates;

    return showDialog<BackupRestoreMode>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final colors = context.colors;
            final counts = validation.tableCounts;

            return AlertDialog(
              backgroundColor: colors.surface,
              title: const Text('Restore Workspace Backup'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Validated Backup Package',
                      style: context.textTheme.titleSmall?.copyWith(
                        color: colors.success,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Created: ${AppDateUtils.formatDateTime(validation.exportedAt, datePattern: prefs.dateFormat, use24Hour: prefs.use24HourTime)}',
                      style: context.textTheme.bodySmall,
                    ),
                    Text(
                      'Projects: ${counts['projects'] ?? 0} • Features: ${counts['features'] ?? 0} • Bugs: ${counts['bugs'] ?? 0} • Tasks: ${counts['tasks'] ?? 0} • Notes: ${counts['notes'] ?? 0}',
                      style: context.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    Text(
                      'Select Restore Strategy:',
                      style: context.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    for (final mode in BackupRestoreMode.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () =>
                              setDialogState(() => selectedMode = mode),
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusMd),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: selectedMode == mode
                                  ? colors.accentSoft
                                  : colors.surfaceElevated,
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusMd),
                              border: Border.all(
                                color: selectedMode == mode
                                    ? colors.accent
                                    : colors.border,
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mode.label,
                                  style: context.textTheme.titleSmall?.copyWith(
                                    color: selectedMode == mode
                                        ? colors.accent
                                        : colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  mode.description,
                                  style: context.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.secondary,
                  isCompact: true,
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                ),
                AppButton(
                  label: 'Restore Now',
                  variant: selectedMode == BackupRestoreMode.replaceWorkspace
                      ? AppButtonVariant.danger
                      : AppButtonVariant.primary,
                  isCompact: true,
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(selectedMode),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _exportPdfReport({String? projectId}) async {
    setState(() => _isBusy = true);
    try {
      final bytes = await ref
          .read(exportServiceProvider)
          .generateWorkspaceReportPdf(projectId: projectId);
      await Printing.sharePdf(
        bytes: bytes,
        filename: projectId == null
            ? 'devtrack_workspace_report.pdf'
            : 'devtrack_project_report.pdf',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF generation failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _runFileExport(
    Future<File> Function() exporter,
    String label,
  ) async {
    setState(() => _isBusy = true);
    try {
      final file = await exporter();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$label exported: ${file.uri.pathSegments.last}'),
          action: SnackBarAction(
            label: 'Share',
            onPressed: () => _shareFile(file, 'DevTrack $label'),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label export failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final storageAsync = ref.watch(workspaceStorageInfoProvider);
    final projectsAsync = ref.watch(allProjectsStreamProvider);
    final exportService = ref.read(exportServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup, Restore & Export'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spaceMd,
              AppConstants.spaceXs,
              AppConstants.spaceMd,
              AppConstants.space2xl,
            ),
            children: [
              if (_isBusy) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: AppConstants.spaceSm),
              ],

              // 1. Storage Telemetry Card
              Text('Local Workspace Storage', style: context.textTheme.titleSmall),
              const SizedBox(height: AppConstants.spaceXs),
              storageAsync.when(
                loading: () => const AppCard(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => AppCard(child: Text('Error: $err')),
                data: (info) => AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _StorageStat(
                              label: 'SQLite Database',
                              value: AppFormatUtils.formatFileSize(
                                info.databaseBytes,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _StorageStat(
                              label: 'Attachments (${info.attachmentFilesCount})',
                              value: AppFormatUtils.formatFileSize(
                                info.attachmentsBytes,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _StorageStat(
                              label: 'Total Records',
                              value: '${info.totalWorkItems}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Divider(color: colors.border),
                      const SizedBox(height: AppConstants.spaceXs),
                      Text(
                        '${info.totalProjects} Projects • ${info.totalFeatures} Features • ${info.totalBugs} Bugs • ${info.totalTasks} Tasks • ${info.totalNotes} Notes • ${info.totalMilestones} Milestones • ${info.totalReleases} Releases',
                        style: context.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // 2. Full Backup & Restore
              Text(
                'Full Database & Attachment Backup',
                style: context.textTheme.titleSmall,
              ),
              const SizedBox(height: AppConstants.spaceXs),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create a portable ZIP archive containing your entire SQLite workspace and attached screenshots/files, or restore from a validated backup.',
                      style: context.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    Wrap(
                      spacing: AppConstants.spaceSm,
                      runSpacing: AppConstants.spaceSm,
                      children: [
                        AppButton(
                          label: 'Create Full Backup (.zip)',
                          icon: Icons.backup_outlined,
                          onPressed: _isBusy ? null : _createFullBackup,
                        ),
                        AppButton(
                          label: 'Restore From Backup',
                          icon: Icons.restore_rounded,
                          variant: AppButtonVariant.secondary,
                          onPressed: _isBusy ? null : _pickAndRestoreBackup,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // 3. Individual Project Export
              Text(
                'Single-Project Export',
                style: context.textTheme.titleSmall,
              ),
              const SizedBox(height: AppConstants.spaceXs),
              AppCard(
                child: projectsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Error: $e'),
                  data: (projects) {
                    if (projects.isEmpty) {
                      return Text(
                        'Create a project first to export individual project dossiers.',
                        style: context.textTheme.bodyMedium,
                      );
                    }

                    final activeId = projects.any(
                            (p) => p.project.id == _selectedExportProjectId)
                        ? _selectedExportProjectId!
                        : projects.first.project.id;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: activeId,
                          decoration: const InputDecoration(
                            labelText: 'Select Project',
                          ),
                          items: projects
                              .map(
                                (p) => DropdownMenuItem<String>(
                                  value: p.project.id,
                                  child: Text(p.project.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedExportProjectId = v);
                            }
                          },
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Wrap(
                          spacing: AppConstants.spaceSm,
                          runSpacing: AppConstants.spaceSm,
                          children: [
                            AppButton(
                              label: 'Export Project PDF',
                              icon: Icons.picture_as_pdf_outlined,
                              isCompact: true,
                              onPressed: _isBusy
                                  ? null
                                  : () => _exportPdfReport(projectId: activeId),
                            ),
                            AppButton(
                              label: 'Export Project JSON',
                              icon: Icons.data_object_rounded,
                              variant: AppButtonVariant.secondary,
                              isCompact: true,
                              onPressed: _isBusy
                                  ? null
                                  : () => _runFileExport(
                                        () => exportService
                                            .exportProjectJson(activeId),
                                        'Project JSON',
                                      ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // 4. Reports & Structured Data Export (PDF / JSON / CSV)
              Text(
                'Reports & Structured Data Export',
                style: context.textTheme.titleSmall,
              ),
              const SizedBox(height: AppConstants.spaceXs),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Generate executive PDF reports or export structured JSON and CSV datasets for spreadsheets and external tools.',
                      style: context.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    Wrap(
                      spacing: AppConstants.spaceSm,
                      runSpacing: AppConstants.spaceSm,
                      children: [
                        AppButton(
                          label: 'Workspace PDF Report',
                          icon: Icons.picture_as_pdf_outlined,
                          isCompact: true,
                          onPressed:
                              _isBusy ? null : () => _exportPdfReport(),
                        ),
                        AppButton(
                          label: 'Full Workspace JSON',
                          icon: Icons.code_rounded,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: _isBusy
                              ? null
                              : () => _runFileExport(
                                    exportService.exportWorkspaceJson,
                                    'Workspace JSON',
                                  ),
                        ),
                        AppButton(
                          label: 'Projects CSV',
                          icon: Icons.table_chart_outlined,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: _isBusy
                              ? null
                              : () => _runFileExport(
                                    exportService.exportProjectsCsv,
                                    'Projects CSV',
                                  ),
                        ),
                        AppButton(
                          label: 'Bugs CSV',
                          icon: Icons.bug_report_outlined,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: _isBusy
                              ? null
                              : () => _runFileExport(
                                    exportService.exportBugsCsv,
                                    'Bugs CSV',
                                  ),
                        ),
                        AppButton(
                          label: 'Tasks CSV',
                          icon: Icons.checklist_rounded,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: _isBusy
                              ? null
                              : () => _runFileExport(
                                    exportService.exportTasksCsv,
                                    'Tasks CSV',
                                  ),
                        ),
                        AppButton(
                          label: 'Developer Logs CSV',
                          icon: Icons.history_edu_outlined,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: _isBusy
                              ? null
                              : () => _runFileExport(
                                    exportService.exportDeveloperLogsCsv,
                                    'Developer Logs CSV',
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StorageStat extends StatelessWidget {
  const _StorageStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.labelSmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTextStyles.metricStyle(
            color: colors.textPrimary,
            fontSize: 18,
          ),
        ),
      ],
    );
  }
}
