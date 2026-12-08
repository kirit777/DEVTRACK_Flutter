import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/utils/project_icon_helper.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_progress_bar.dart';
import 'package:dev_track/core/widgets/priority_indicator.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/core/widgets/technology_chip.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/shared/enums/project_enums.dart';

class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.item,
    required this.onTap,
    this.compact = false,
  });

  final ProjectWithStats item;
  final VoidCallback onTap;
  final bool compact;

  BadgeTone _statusTone(ProjectStatus status) {
    return switch (status) {
      ProjectStatus.planning => BadgeTone.info,
      ProjectStatus.inProgress => BadgeTone.accent,
      ProjectStatus.onHold => BadgeTone.warning,
      ProjectStatus.completed => BadgeTone.success,
      ProjectStatus.archived => BadgeTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final project = item.project;
    final metrics = item.metrics;
    final brandColor = ProjectIconHelper.colorFromHex(project.colorHex);
    final stack = project.combinedStackLabels;
    final visibleStack = stack.take(compact ? 3 : 4).toList();
    final extraStackCount = stack.length - visibleStack.length;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: brandColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  border: Border.all(
                    color: brandColor.withValues(alpha: 0.32),
                    width: 1,
                  ),
                ),
                child: Icon(
                  ProjectIconHelper.iconFromName(project.iconName),
                  color: brandColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: context.textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          ProjectIconHelper.platformIcon(project.platform),
                          size: 13,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            project.categoryName != null
                                ? '${project.platform.label} • ${project.categoryName}'
                                : project.platform.label,
                            style: context.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: project.status.label,
                tone: _statusTone(project.status),
              ),
            ],
          ),
          if (!compact && project.description.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              project.description,
              style: context.textTheme.bodyMedium?.copyWith(fontSize: 13.5),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (visibleStack.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tech in visibleStack) TechnologyChip(label: tech),
                if (extraStackCount > 0)
                  TechnologyChip(label: '+$extraStackCount'),
              ],
            ),
          ],
          const SizedBox(height: AppConstants.spaceMd),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progress',
                style: context.textTheme.labelSmall,
              ),
              Text(
                AppFormatUtils.formatPercentage(metrics.percentage),
                style: AppTextStyles.codeStyle(
                  color: colors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppProgressBar(
            percentage: metrics.percentage,
            color: brandColor,
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Divider(color: colors.border),
          const SizedBox(height: AppConstants.spaceXs),
          Row(
            children: [
              PriorityIndicator(
                label: project.priority.label,
                level: project.priority.weight,
              ),
              const Spacer(),
              if (metrics.openBugs > 0) ...[
                Icon(
                  Icons.bug_report_outlined,
                  size: 14,
                  color: colors.danger,
                ),
                const SizedBox(width: 3),
                Text(
                  '${metrics.openBugs}',
                  style: AppTextStyles.codeStyle(
                    color: colors.danger,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Icon(
                Icons.schedule_rounded,
                size: 13,
                color: colors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                AppDateUtils.formatRelative(project.updatedAt),
                style: context.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
