import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/priority_indicator.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    required this.feature,
    required this.dateFormat,
    required this.onTap,
    required this.onStatusChanged,
    this.compact = false,
  });

  final FeatureEntity feature;
  final String dateFormat;
  final VoidCallback onTap;
  final ValueChanged<FeatureStatus> onStatusChanged;
  final bool compact;

  BadgeTone _statusTone(FeatureStatus status) {
    return switch (status) {
      FeatureStatus.upcoming => BadgeTone.info,
      FeatureStatus.inProgress => BadgeTone.accent,
      FeatureStatus.completed => BadgeTone.success,
      FeatureStatus.cancelled => BadgeTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.all(
        compact ? AppConstants.spaceSm : AppConstants.spaceMd,
      ),
      borderColor: feature.isOverdue ? colors.danger.withValues(alpha: 0.45) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => onStatusChanged(
                  feature.isCompleted
                      ? FeatureStatus.inProgress
                      : FeatureStatus.completed,
                ),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.only(top: 1, right: 8),
                  child: Icon(
                    feature.isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: feature.isCompleted
                        ? colors.success
                        : colors.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feature.title,
                      style: context.textTheme.titleMedium?.copyWith(
                        decoration: feature.status == FeatureStatus.cancelled
                            ? TextDecoration.lineThrough
                            : null,
                        color: feature.status == FeatureStatus.cancelled
                            ? colors.textMuted
                            : colors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'FEAT-${AppFormatUtils.shortId(feature.id)}',
                      style: AppTextStyles.codeStyle(
                        color: colors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<FeatureStatus>(
                tooltip: 'Change status',
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
                onSelected: onStatusChanged,
                itemBuilder: (context) => FeatureStatus.values
                    .map(
                      (s) => PopupMenuItem<FeatureStatus>(
                        value: s,
                        child: Row(
                          children: [
                            Icon(
                              s == feature.status
                                  ? Icons.check_rounded
                                  : Icons.circle_outlined,
                              size: 15,
                              color: s == feature.status
                                  ? colors.accent
                                  : colors.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Text(s.label),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          if (!compact && feature.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              feature.description,
              style: context.textTheme.bodyMedium?.copyWith(fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!compact)
                StatusBadge(
                  label: feature.status.label,
                  tone: _statusTone(feature.status),
                ),
              PriorityIndicator(
                label: feature.priority.label,
                level: feature.priority.weight,
                compact: compact,
              ),
              if (feature.releaseVersion != null)
                _MetaPill(
                  icon: Icons.new_releases_outlined,
                  label: 'v${feature.releaseVersion}',
                ),
              if (feature.estimatedEffortHours != null)
                _MetaPill(
                  icon: Icons.schedule_rounded,
                  label: '${feature.estimatedEffortHours!.toStringAsFixed(1)}h',
                ),
              if (feature.linkedTasksCount > 0)
                _MetaPill(
                  icon: Icons.checklist_rounded,
                  label:
                      '${feature.completedTasksCount}/${feature.linkedTasksCount} tasks',
                ),
              if (feature.dueDate != null)
                StatusBadge(
                  label: AppDateUtils.formatDate(
                    feature.dueDate,
                    pattern: dateFormat,
                  ),
                  tone: feature.isOverdue ? BadgeTone.danger : BadgeTone.neutral,
                  showDot: feature.isOverdue,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        border: Border.all(color: colors.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: colors.textMuted),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.codeStyle(
              color: colors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
