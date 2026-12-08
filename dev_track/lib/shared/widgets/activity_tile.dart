import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/project_icon_helper.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

class ActivityTile extends StatelessWidget {
  const ActivityTile({
    super.key,
    required this.activity,
    this.onTap,
    this.showProjectBadge = true,
  });

  final ActivityItemEntity activity;
  final VoidCallback? onTap;
  final bool showProjectBadge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final toneColor = switch (activity.activityType) {
      ActivityType.bugReported || ActivityType.bugReopened => colors.danger,
      ActivityType.bugFixed ||
      ActivityType.featureCompleted ||
      ActivityType.taskCompleted ||
      ActivityType.milestoneCompleted ||
      ActivityType.releaseCreated =>
        colors.success,
      ActivityType.projectCreated || ActivityType.featureAdded => colors.accent,
      _ => colors.info,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spaceSm,
          vertical: 10,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: toneColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                border: Border.all(
                  color: toneColor.withValues(alpha: 0.28),
                  width: 1,
                ),
              ),
              child: Icon(
                ProjectIconHelper.activityIcon(activity.activityType),
                size: 16,
                color: toneColor,
              ),
            ),
            const SizedBox(width: AppConstants.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          activity.title,
                          style: context.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppDateUtils.formatRelative(activity.occurredAt),
                        style: context.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  if (activity.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      activity.description,
                      style: context.textTheme.bodyMedium?.copyWith(fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (showProjectBadge &&
                      activity.projectName != null &&
                      activity.projectName!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: colors.border, width: 1),
                      ),
                      child: Text(
                        activity.projectName!,
                        style: context.textTheme.labelSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
