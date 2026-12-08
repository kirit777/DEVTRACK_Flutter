import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/features/presentation/providers/feature_providers.dart';
import 'package:dev_track/features/features/presentation/widgets/feature_form_sheet.dart';
import 'package:dev_track/features/tasks/presentation/providers/task_providers.dart';
import 'package:dev_track/features/tasks/presentation/widgets/task_form_sheet.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/widgets/activity_tile.dart';

class FeatureDetailSheet extends ConsumerWidget {
  const FeatureDetailSheet({
    super.key,
    required this.feature,
  });

  final FeatureEntity feature;

  static Future<void> show(BuildContext context, FeatureEntity feature) {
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
      builder: (_) => FeatureDetailSheet(feature: feature),
    );
  }

  BadgeTone _statusTone(FeatureStatus status) {
    return switch (status) {
      FeatureStatus.upcoming => BadgeTone.info,
      FeatureStatus.inProgress => BadgeTone.accent,
      FeatureStatus.completed => BadgeTone.success,
      FeatureStatus.cancelled => BadgeTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final historyAsync = ref.watch(featureHistoryStreamProvider(feature.id));
    final tasksAsync = ref.watch(projectTasksStreamProvider(feature.projectId));

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: Padding(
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
                          'FEAT-${AppFormatUtils.shortId(feature.id)}',
                          style: AppTextStyles.codeStyle(
                            color: colors.accent,
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          feature.title,
                          style: context.textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit Feature',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () {
                      Navigator.of(context).pop();
                      FeatureFormSheet.show(
                        context,
                        projectId: feature.projectId,
                        existingFeature: feature,
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'Delete Feature',
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.danger,
                    ),
                    onPressed: () async {
                      final confirmed = await AppConfirmationDialog.show(
                        context,
                        title: 'Delete Feature',
                        message:
                            'Delete "${feature.title}"? Linked tasks will remain in the project unlinked.',
                        confirmLabel: 'Delete',
                        isDestructive: true,
                      );
                      if (!confirmed || !context.mounted) return;
                      await ref
                          .read(featureActionsProvider)
                          .deleteFeature(feature.id);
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
                    label: feature.status.label,
                    tone: _statusTone(feature.status),
                  ),
                  PriorityIndicator(
                    label: '${feature.priority.label} Priority',
                    level: feature.priority.weight,
                  ),
                  if (feature.estimatedEffortHours != null)
                    StatusBadge(
                      label:
                          'Est. ${feature.estimatedEffortHours!.toStringAsFixed(1)}h',
                      tone: BadgeTone.neutral,
                      showDot: false,
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceSm),
              Divider(color: colors.border),
              Expanded(
                child: ListView(
                  children: [
                    const SizedBox(height: AppConstants.spaceSm),
                    Text(
                      feature.description.isNotEmpty
                          ? feature.description
                          : 'No description provided.',
                      style: context.textTheme.bodyLarge?.copyWith(
                        color: feature.description.isNotEmpty
                            ? colors.textPrimary
                            : colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    AppCard(
                      padding: const EdgeInsets.all(AppConstants.spaceSm),
                      child: Wrap(
                        spacing: AppConstants.spaceLg,
                        runSpacing: 8,
                        children: [
                          _DetailMeta(
                            label: 'Created',
                            value: AppDateUtils.formatDate(
                              feature.createdAt,
                              pattern: prefs.dateFormat,
                            ),
                          ),
                          _DetailMeta(
                            label: 'Start Date',
                            value: AppDateUtils.formatDate(
                              feature.startDate,
                              pattern: prefs.dateFormat,
                            ),
                          ),
                          _DetailMeta(
                            label: 'Due Date',
                            value: AppDateUtils.formatDate(
                              feature.dueDate,
                              pattern: prefs.dateFormat,
                            ),
                          ),
                          if (feature.completedAt != null)
                            _DetailMeta(
                              label: 'Completed',
                              value: AppDateUtils.formatDate(
                                feature.completedAt,
                                pattern: prefs.dateFormat,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    // Linked Tasks Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Linked Tasks',
                          style: context.textTheme.titleSmall,
                        ),
                        AppButton(
                          label: 'Add Task',
                          icon: Icons.add_rounded,
                          variant: AppButtonVariant.ghost,
                          isCompact: true,
                          onPressed: () {
                            Navigator.of(context).pop();
                            TaskFormSheet.show(
                              context,
                              initialProjectId: feature.projectId,
                              initialFeatureId: feature.id,
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    tasksAsync.when(
                      data: (allTasks) {
                        final linked = allTasks
                            .where((t) => t.featureId == feature.id)
                            .toList();
                        if (linked.isEmpty) {
                          return Text(
                            'No tasks linked to this feature yet.',
                            style: context.textTheme.bodySmall,
                          );
                        }
                        return AppCard(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: linked
                                .map(
                                  (t) => ListTile(
                                    dense: true,
                                    leading: Icon(
                                      t.isCompleted
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked_rounded,
                                      size: 18,
                                      color: t.isCompleted
                                          ? colors.success
                                          : colors.textMuted,
                                    ),
                                    title: Text(
                                      t.title,
                                      style: context.textTheme.bodyMedium?.copyWith(
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                    trailing: StatusBadge(
                                      label: t.status.label,
                                      tone: t.isCompleted
                                          ? BadgeTone.success
                                          : BadgeTone.neutral,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        );
                      },
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),

                    // Feature Activity History
                    Text(
                      'Feature History',
                      style: context.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    historyAsync.when(
                      data: (items) {
                        if (items.isEmpty) {
                          return Text(
                            'No recorded history entries.',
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

class _DetailMeta extends StatelessWidget {
  const _DetailMeta({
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
