import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/utils/project_icon_helper.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_progress_bar.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';

class ProjectProgressCard extends StatelessWidget {
  const ProjectProgressCard({
    super.key,
    required this.item,
    required this.dateFormat,
  });

  final ProjectWithStats item;
  final String dateFormat;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final project = item.project;
    final metrics = item.metrics;
    final brandColor = ProjectIconHelper.colorFromHex(project.colorHex);

    final statTiles = [
      (
        'Milestones',
        '${metrics.completedMilestones}/${metrics.totalMilestones}',
        Icons.flag_outlined,
      ),
      (
        'Features',
        '${metrics.completedFeatures}/${metrics.totalFeatures}',
        Icons.extension_outlined,
      ),
      (
        'Tasks Left',
        '${metrics.remainingTasks}',
        Icons.checklist_rounded,
      ),
      (
        'Dev Days',
        '${metrics.totalDevelopmentDays}d',
        Icons.timelapse_rounded,
      ),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Development Progress',
                  style: context.textTheme.titleMedium,
                ),
              ),
              StatusBadge(
                label: project.progressStrategy.label.split(' ').first,
                tone: BadgeTone.neutral,
                showDot: false,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                AppFormatUtils.formatPercentage(metrics.percentage),
                style: AppTextStyles.metricStyle(
                  color: colors.textPrimary,
                  fontSize: 28,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'complete',
                style: context.textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AppProgressBar(
            percentage: metrics.percentage,
            height: 8,
            color: brandColor,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 520;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isWide ? 4 : 2,
                  crossAxisSpacing: AppConstants.spaceXs,
                  mainAxisSpacing: AppConstants.spaceXs,
                  mainAxisExtent: 64,
                ),
                itemCount: statTiles.length,
                itemBuilder: (context, index) {
                  final tile = statTiles[index];
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                      border: Border.all(color: colors.border, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                tile.$1,
                                style: context.textTheme.labelSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(tile.$3, size: 13, color: colors.textMuted),
                          ],
                        ),
                        Text(
                          tile.$2,
                          style: AppTextStyles.codeStyle(
                            color: colors.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Divider(color: colors.border),
          const SizedBox(height: AppConstants.spaceXs),
          Wrap(
            spacing: AppConstants.spaceLg,
            runSpacing: 6,
            children: [
              _DateMetaItem(
                label: 'Start Date',
                value: AppDateUtils.formatDate(
                  project.startDate,
                  pattern: dateFormat,
                ),
              ),
              _DateMetaItem(
                label: 'Target Date',
                value: AppDateUtils.formatDate(
                  project.expectedCompletionDate,
                  pattern: dateFormat,
                ),
              ),
              if (project.actualCompletionDate != null)
                _DateMetaItem(
                  label: 'Completed On',
                  value: AppDateUtils.formatDate(
                    project.actualCompletionDate,
                    pattern: dateFormat,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DateMetaItem extends StatelessWidget {
  const _DateMetaItem({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ', style: context.textTheme.bodySmall),
        Text(value, style: context.textTheme.labelMedium),
      ],
    );
  }
}
