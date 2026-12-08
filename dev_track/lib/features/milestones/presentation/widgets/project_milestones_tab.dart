import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_dialog.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/app_progress_bar.dart';
import 'package:dev_track/features/milestones/domain/entities/milestone_entity.dart';
import 'package:dev_track/features/milestones/presentation/providers/milestone_providers.dart';
import 'package:dev_track/features/milestones/presentation/widgets/milestone_form_sheet.dart';
import 'package:dev_track/features/milestones/presentation/widgets/milestone_timeline.dart';

class ProjectMilestonesTab extends ConsumerWidget {
  const ProjectMilestonesTab({
    super.key,
    required this.projectId,
  });

  final String projectId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    MilestoneEntity milestone,
  ) async {
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Milestone',
      message:
          'Delete "${milestone.title}"? Associated features and tasks will remain in the project unlinked.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(milestoneActionsProvider).deleteMilestone(milestone.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Milestone deleted.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final milestonesAsync =
        ref.watch(projectMilestonesStreamProvider(projectId));
    final actions = ref.read(milestoneActionsProvider);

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
                    child: Text(
                      'Roadmap & Delivery Milestones',
                      style: context.textTheme.titleMedium,
                    ),
                  ),
                  AppButton(
                    label: 'Milestone',
                    icon: Icons.add_rounded,
                    isCompact: true,
                    onPressed: () => MilestoneFormSheet.show(
                      context,
                      projectId: projectId,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: milestonesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: AppEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Error Loading Milestones',
                    subtitle: err.toString(),
                  ),
                ),
                data: (milestones) {
                  if (milestones.isEmpty) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: AppEmptyState(
                        icon: Icons.flag_outlined,
                        title: 'No Milestones Defined Yet',
                        subtitle:
                            'Organize key delivery stages—such as Architecture, API Integration, Beta, and Production Launch—and link features and tasks.',
                        actionLabel: 'Create First Milestone',
                        actionIcon: Icons.add_rounded,
                        onAction: () => MilestoneFormSheet.show(
                          context,
                          projectId: projectId,
                        ),
                      ),
                    );
                  }

                  final completedCount =
                      milestones.where((m) => m.isCompleted).length;
                  final pct = (completedCount / milestones.length) * 100.0;

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppConstants.spaceMd,
                          0,
                          AppConstants.spaceMd,
                          AppConstants.spaceSm,
                        ),
                        child: AppCard(
                          padding: const EdgeInsets.all(AppConstants.spaceSm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Milestone Completion',
                                    style: context.textTheme.labelMedium,
                                  ),
                                  Text(
                                    '$completedCount of ${milestones.length} completed',
                                    style: AppTextStyles.codeStyle(
                                      color: colors.accent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              AppProgressBar(
                                percentage: pct,
                                showLabel: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: MilestoneTimeline(
                          milestones: milestones,
                          dateFormat: prefs.dateFormat,
                          onTapMilestone: (m) => MilestoneFormSheet.show(
                            context,
                            projectId: projectId,
                            existingMilestone: m,
                          ),
                          onStatusChanged: actions.updateStatus,
                          onDeleteMilestone: (m) =>
                              _confirmDelete(context, ref, m),
                        ),
                      ),
                    ],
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
