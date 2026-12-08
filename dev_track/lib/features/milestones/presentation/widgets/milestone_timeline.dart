import 'package:flutter/material.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/priority_indicator.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/core/widgets/technology_chip.dart';
import 'package:dev_track/features/milestones/domain/entities/milestone_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class MilestoneTimeline extends StatelessWidget {
  const MilestoneTimeline({
    super.key,
    required this.milestones,
    required this.dateFormat,
    required this.onTapMilestone,
    required this.onStatusChanged,
    required this.onDeleteMilestone,
  });

  final List<MilestoneEntity> milestones;
  final String dateFormat;
  final ValueChanged<MilestoneEntity> onTapMilestone;
  final void Function(String milestoneId, MilestoneStatus status) onStatusChanged;
  final ValueChanged<MilestoneEntity> onDeleteMilestone;

  BadgeTone _statusTone(MilestoneStatus status) {
    return switch (status) {
      MilestoneStatus.planned => BadgeTone.info,
      MilestoneStatus.inProgress => BadgeTone.accent,
      MilestoneStatus.completed => BadgeTone.success,
      MilestoneStatus.delayed => BadgeTone.danger,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceMd,
        AppConstants.spaceXs,
        AppConstants.spaceMd,
        AppConstants.space2xl,
      ),
      itemCount: milestones.length,
      itemBuilder: (context, index) {
        final milestone = milestones[index];
        final isLast = index == milestones.length - 1;

        final nodeColor = switch (milestone.status) {
          MilestoneStatus.completed => colors.success,
          MilestoneStatus.inProgress => colors.accent,
          MilestoneStatus.delayed => colors.danger,
          MilestoneStatus.planned => colors.textMuted,
        };

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Timeline Rail & Status Node
              SizedBox(
                width: 30,
                child: Column(
                  children: [
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () => onStatusChanged(
                        milestone.id,
                        milestone.isCompleted
                            ? MilestoneStatus.inProgress
                            : MilestoneStatus.completed,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: milestone.isCompleted
                              ? nodeColor
                              : nodeColor.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(color: nodeColor, width: 1.5),
                        ),
                        child: Icon(
                          milestone.isCompleted
                              ? Icons.check_rounded
                              : Icons.flag_outlined,
                          size: 13,
                          color: milestone.isCompleted
                              ? Colors.white
                              : nodeColor,
                        ),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: milestone.isCompleted
                              ? colors.success.withValues(alpha: 0.5)
                              : colors.border,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),

              // Milestone Content Card
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: isLast ? 0 : AppConstants.spaceSm,
                  ),
                  child: AppCard(
                    onTap: () => onTapMilestone(milestone),
                    borderColor: milestone.isOverdue
                        ? colors.danger.withValues(alpha: 0.45)
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                milestone.title,
                                style: context.textTheme.titleMedium,
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Milestone actions',
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Icons.more_horiz_rounded,
                                size: 18,
                                color: colors.textSecondary,
                              ),
                              onSelected: (value) {
                                if (value == 'delete') {
                                  onDeleteMilestone(milestone);
                                } else {
                                  onStatusChanged(
                                    milestone.id,
                                    MilestoneStatus.fromValue(value),
                                  );
                                }
                              },
                              itemBuilder: (context) => [
                                for (final s in MilestoneStatus.values)
                                  PopupMenuItem<String>(
                                    value: s.value,
                                    child: Row(
                                      children: [
                                        Icon(
                                          s == milestone.status
                                              ? Icons.check_rounded
                                              : Icons.circle_outlined,
                                          size: 15,
                                          color: s == milestone.status
                                              ? colors.accent
                                              : colors.textMuted,
                                        ),
                                        const SizedBox(width: 8),
                                        Text('Mark ${s.label}'),
                                      ],
                                    ),
                                  ),
                                const PopupMenuDivider(),
                                const PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                        color: Colors.redAccent,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Delete Milestone',
                                        style:
                                            TextStyle(color: Colors.redAccent),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (milestone.description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            milestone.description,
                            style: context.textTheme.bodyMedium
                                ?.copyWith(fontSize: 13),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StatusBadge(
                              label: milestone.status.label,
                              tone: _statusTone(milestone.status),
                            ),
                            PriorityIndicator(
                              label: milestone.priority.label,
                              level: milestone.priority.weight,
                            ),
                            if (milestone.targetDate != null)
                              StatusBadge(
                                label: milestone.isOverdue
                                    ? 'Overdue • ${AppDateUtils.formatDate(milestone.targetDate, pattern: dateFormat)}'
                                    : 'Target ${AppDateUtils.formatDate(milestone.targetDate, pattern: dateFormat)}',
                                tone: milestone.isOverdue
                                    ? BadgeTone.danger
                                    : BadgeTone.neutral,
                                showDot: milestone.isOverdue,
                              ),
                            if (milestone.completedAt != null)
                              StatusBadge(
                                label:
                                    'Done ${AppDateUtils.formatDate(milestone.completedAt, pattern: dateFormat)}',
                                tone: BadgeTone.success,
                                showDot: false,
                              ),
                          ],
                        ),
                        if (milestone.totalLinkedWorkItems > 0) ...[
                          const SizedBox(height: 10),
                          Divider(color: colors.border),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                'Linked Work (${milestone.completedLinkedWorkItems}/${milestone.totalLinkedWorkItems})',
                                style: AppTextStyles.codeStyle(
                                  color: colors.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final fTitle
                                  in milestone.linkedFeatureTitles)
                                TechnologyChip(label: 'Feat: $fTitle'),
                              for (final tTitle in milestone.linkedTaskTitles)
                                TechnologyChip(label: 'Task: $tTitle'),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
