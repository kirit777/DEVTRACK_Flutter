import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_dialog.dart';
import 'package:dev_track/core/widgets/priority_indicator.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/features/bugs/presentation/providers/bug_providers.dart';
import 'package:dev_track/features/bugs/presentation/widgets/bug_form_sheet.dart';
import 'package:dev_track/features/tasks/presentation/widgets/task_form_sheet.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/widgets/activity_tile.dart';

class BugDetailSheet extends ConsumerWidget {
  const BugDetailSheet({
    super.key,
    required this.projectId,
    required this.bugId,
  });

  final String projectId;
  final String bugId;

  static Future<void> show(
    BuildContext context, {
    required String projectId,
    required String bugId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusXl),
        ),
        side: BorderSide(color: context.colors.borderStrong, width: 1),
      ),
      builder: (_) => BugDetailSheet(
        projectId: projectId,
        bugId: bugId,
      ),
    );
  }

  BadgeTone _statusTone(BugStatus status) {
    return switch (status) {
      BugStatus.open => BadgeTone.danger,
      BugStatus.inProgress => BadgeTone.accent,
      BugStatus.fixed => BadgeTone.success,
      BugStatus.verified => BadgeTone.success,
      BugStatus.reopened => BadgeTone.warning,
      BugStatus.archived => BadgeTone.neutral,
    };
  }

  BadgeTone _severityTone(BugSeverity severity) {
    return switch (severity) {
      BugSeverity.critical => BadgeTone.danger,
      BugSeverity.high => BadgeTone.warning,
      BugSeverity.medium => BadgeTone.info,
      BugSeverity.low => BadgeTone.neutral,
    };
  }

  Future<void> _promptFixDialog(
    BuildContext context,
    WidgetRef ref,
    BugEntity bug,
  ) async {
    final notesController =
        TextEditingController(text: bug.resolutionNotes ?? '');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.colors.surface,
        title: const Text('Mark Bug as Fixed'),
        content: TextField(
          controller: notesController,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Resolution / Solution Notes',
            hintText: 'Describe root cause and how it was resolved...',
          ),
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            isCompact: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AppButton(
            label: 'Confirm Fix',
            icon: Icons.check_rounded,
            isCompact: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );

    final notesText = notesController.text.trim();
    notesController.dispose();

    if (confirmed != true || !context.mounted) return;
    await ref.read(bugActionsProvider).updateStatus(
          bug.id,
          BugStatus.fixed,
          resolutionNotes: notesText,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bug marked as Fixed.')),
    );
  }

  Future<void> _promptReopenDialog(
    BuildContext context,
    WidgetRef ref,
    BugEntity bug,
  ) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.colors.surface,
        title: const Text('Reopen Bug'),
        content: TextField(
          controller: reasonController,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Reason for Reopening',
            hintText:
                'Explain regression or reproduction details (prior fix history will be preserved)...',
          ),
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            variant: AppButtonVariant.secondary,
            isCompact: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AppButton(
            label: 'Reopen Bug',
            variant: AppButtonVariant.danger,
            isCompact: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );

    final reasonText = reasonController.text.trim();
    reasonController.dispose();

    if (confirmed != true || !context.mounted) return;
    await ref.read(bugActionsProvider).updateStatus(
          bug.id,
          BugStatus.reopened,
          reopenReason: reasonText,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bug reopened with history preserved.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final bugsAsync = ref.watch(projectBugsStreamProvider(projectId));
    final historyAsync = ref.watch(bugHistoryStreamProvider(bugId));
    final actions = ref.read(bugActionsProvider);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: bugsAsync.when(
          loading: () => const SizedBox(
            height: 240,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: Text('Error loading bug: $err'),
          ),
          data: (bugs) {
            final bug = bugs.where((b) => b.id == bugId).firstOrNull;
            if (bug == null) {
              return const Padding(
                padding: EdgeInsets.all(AppConstants.spaceMd),
                child: Text('Bug record no longer exists.'),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceMd),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BUG-${AppFormatUtils.shortId(bug.id)}',
                              style: AppTextStyles.codeStyle(
                                color: colors.accent,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              bug.title,
                              style: context.textTheme.headlineSmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit Bug',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () {
                          Navigator.of(context).pop();
                          BugFormSheet.show(
                            context,
                            initialProjectId: projectId,
                            existingBug: bug,
                          );
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete Bug',
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: colors.danger,
                        ),
                        onPressed: () async {
                          final confirmed = await AppConfirmationDialog.show(
                            context,
                            title: 'Delete Bug',
                            message:
                                'Delete "${bug.title}" permanently? Linked tasks will remain unlinked.',
                            confirmLabel: 'Delete',
                            isDestructive: true,
                          );
                          if (!confirmed || !context.mounted) return;
                          await actions.deleteBug(bug.id);
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(
                        label: bug.status.label,
                        tone: _statusTone(bug.status),
                      ),
                      StatusBadge(
                        label: '${bug.severity.label} Severity',
                        tone: _severityTone(bug.severity),
                        showDot: false,
                      ),
                      PriorityIndicator(
                        label: '${bug.priority.label} Priority',
                        level: bug.priority.rank,
                      ),
                      if (bug.reopenedCount > 0)
                        StatusBadge(
                          label: 'Reopened ${bug.reopenedCount}x',
                          tone: BadgeTone.warning,
                          showDot: false,
                        ),
                      if (bug.formattedResolutionTime != null)
                        StatusBadge(
                          label: 'Resolved in ${bug.formattedResolutionTime}',
                          tone: BadgeTone.success,
                          showDot: false,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceSm),

                  // Quick Lifecycle Action Bar
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        if (bug.status == BugStatus.open ||
                            bug.status == BugStatus.reopened) ...[
                          AppButton(
                            label: 'Start Investigation',
                            icon: Icons.play_arrow_rounded,
                            variant: AppButtonVariant.secondary,
                            isCompact: true,
                            onPressed: () => actions.updateStatus(
                              bug.id,
                              BugStatus.inProgress,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (!bug.isResolved) ...[
                          AppButton(
                            label: 'Mark Fixed',
                            icon: Icons.check_circle_outline_rounded,
                            isCompact: true,
                            onPressed: () =>
                                _promptFixDialog(context, ref, bug),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (bug.status == BugStatus.fixed) ...[
                          AppButton(
                            label: 'Verify Fix',
                            icon: Icons.verified_outlined,
                            isCompact: true,
                            onPressed: () => actions.updateStatus(
                              bug.id,
                              BugStatus.verified,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (bug.isResolved) ...[
                          AppButton(
                            label: 'Reopen Bug',
                            icon: Icons.refresh_rounded,
                            variant: AppButtonVariant.outline,
                            isCompact: true,
                            onPressed: () =>
                                _promptReopenDialog(context, ref, bug),
                          ),
                          const SizedBox(width: 8),
                        ],
                        AppButton(
                          label: 'Create Fix Task',
                          icon: Icons.add_task_rounded,
                          variant: AppButtonVariant.secondary,
                          isCompact: true,
                          onPressed: () {
                            Navigator.of(context).pop();
                            TaskFormSheet.show(
                              context,
                              initialProjectId: projectId,
                              initialBugId: bug.id,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Divider(color: colors.border),
                  Expanded(
                    child: ListView(
                      children: [
                        const SizedBox(height: AppConstants.spaceSm),
                        // Timestamps & Metadata Card
                        AppCard(
                          padding: const EdgeInsets.all(AppConstants.spaceSm),
                          child: Wrap(
                            spacing: AppConstants.spaceLg,
                            runSpacing: 8,
                            children: [
                              _BugMetaColumn(
                                label: 'Reported',
                                value: AppDateUtils.formatDateTime(
                                  bug.reportedAt,
                                  datePattern: prefs.dateFormat,
                                  use24Hour: prefs.use24HourTime,
                                ),
                              ),
                              if (bug.fixedAt != null)
                                _BugMetaColumn(
                                  label: 'Fixed',
                                  value: AppDateUtils.formatDateTime(
                                    bug.fixedAt,
                                    datePattern: prefs.dateFormat,
                                    use24Hour: prefs.use24HourTime,
                                  ),
                                ),
                              if (bug.verifiedAt != null)
                                _BugMetaColumn(
                                  label: 'Verified',
                                  value: AppDateUtils.formatDateTime(
                                    bug.verifiedAt,
                                    datePattern: prefs.dateFormat,
                                    use24Hour: prefs.use24HourTime,
                                  ),
                                ),
                              if (bug.affectedVersion != null)
                                _BugMetaColumn(
                                  label: 'Affected Version',
                                  value: 'v${bug.affectedVersion}',
                                ),
                              if (bug.featureTitle != null)
                                _BugMetaColumn(
                                  label: 'Related Feature',
                                  value: bug.featureTitle!,
                                ),
                            ],
                          ),
                        ),
                        if (bug.description.isNotEmpty) ...[
                          const SizedBox(height: AppConstants.spaceMd),
                          Text('Description', style: context.textTheme.titleSmall),
                          const SizedBox(height: 4),
                          Text(
                            bug.description,
                            style: context.textTheme.bodyLarge,
                          ),
                        ],
                        if (bug.stepsToReproduce.isNotEmpty) ...[
                          const SizedBox(height: AppConstants.spaceMd),
                          Text(
                            'Steps to Reproduce',
                            style: context.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          AppCard(
                            backgroundColor: colors.surfaceElevated,
                            padding: const EdgeInsets.all(AppConstants.spaceSm),
                            child: Text(
                              bug.stepsToReproduce,
                              style: AppTextStyles.codeStyle(
                                color: colors.textPrimary,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                        if (bug.expectedResult.isNotEmpty ||
                            bug.actualResult.isNotEmpty) ...[
                          const SizedBox(height: AppConstants.spaceMd),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: AppCard(
                                  padding:
                                      const EdgeInsets.all(AppConstants.spaceSm),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Expected Result',
                                        style: context.textTheme.labelSmall
                                            ?.copyWith(color: colors.success),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        bug.expectedResult.isNotEmpty
                                            ? bug.expectedResult
                                            : 'Not specified',
                                        style: context.textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppConstants.spaceSm),
                              Expanded(
                                child: AppCard(
                                  padding:
                                      const EdgeInsets.all(AppConstants.spaceSm),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Actual Result',
                                        style: context.textTheme.labelSmall
                                            ?.copyWith(color: colors.danger),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        bug.actualResult.isNotEmpty
                                            ? bug.actualResult
                                            : 'Not specified',
                                        style: context.textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (bug.resolutionNotes != null &&
                            bug.resolutionNotes!.isNotEmpty) ...[
                          const SizedBox(height: AppConstants.spaceMd),
                          Text(
                            'Solution / Resolution Notes',
                            style: context.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          AppCard(
                            borderColor: colors.success.withValues(alpha: 0.4),
                            padding: const EdgeInsets.all(AppConstants.spaceSm),
                            child: Text(
                              bug.resolutionNotes!,
                              style: context.textTheme.bodyLarge,
                            ),
                          ),
                        ],

                        // Screenshot Attachments
                        const SizedBox(height: AppConstants.spaceMd),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Screenshots (${bug.attachments.length})',
                              style: context.textTheme.titleSmall,
                            ),
                            AppButton(
                              label: 'Add Screenshot',
                              icon: Icons.add_photo_alternate_outlined,
                              variant: AppButtonVariant.ghost,
                              isCompact: true,
                              onPressed: () async {
                                final picker = ImagePicker();
                                final file = await picker.pickImage(
                                  source: ImageSource.gallery,
                                );
                                if (file != null) {
                                  await actions.addAttachment(bug.id, file.path);
                                }
                              },
                            ),
                          ],
                        ),
                        if (bug.attachments.isEmpty)
                          Text(
                            'No screenshots attached.',
                            style: context.textTheme.bodySmall,
                          )
                        else
                          SizedBox(
                            height: 92,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: bug.attachments.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final att = bug.attachments[index];
                                final file = File(att.filePath);
                                return Stack(
                                  children: [
                                    Container(
                                      width: 112,
                                      height: 92,
                                      decoration: BoxDecoration(
                                        color: colors.surfaceElevated,
                                        borderRadius: BorderRadius.circular(
                                          AppConstants.radiusMd,
                                        ),
                                        border: Border.all(
                                          color: colors.border,
                                          width: 1,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: file.existsSync()
                                          ? Image.file(
                                              file,
                                              fit: BoxFit.cover,
                                            )
                                          : Center(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.all(6),
                                                child: Text(
                                                  att.fileName,
                                                  style: context
                                                      .textTheme.bodySmall,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                ),
                                              ),
                                            ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: InkWell(
                                        onTap: () =>
                                            actions.removeAttachment(att.id),
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: Colors.black87,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                        // Bug Audit History
                        const SizedBox(height: AppConstants.spaceMd),
                        Text(
                          'Bug Activity & Fix History',
                          style: context.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        historyAsync.when(
                          data: (items) {
                            if (items.isEmpty) {
                              return Text(
                                'No activity recorded.',
                                style: context.textTheme.bodySmall,
                              );
                            }
                            return AppCard(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                children: items
                                    .map(
                                      (item) => ActivityTile(
                                        activity: item,
                                        showProjectBadge: false,
                                      ),
                                    )
                                    .toList(),
                              ),
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                        const SizedBox(height: AppConstants.spaceLg),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BugMetaColumn extends StatelessWidget {
  const _BugMetaColumn({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: context.textTheme.labelMedium),
      ],
    );
  }
}
