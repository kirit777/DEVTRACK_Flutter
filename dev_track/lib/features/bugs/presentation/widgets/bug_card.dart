import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/priority_indicator.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class BugCard extends StatelessWidget {
  const BugCard({
    super.key,
    required this.bug,
    required this.dateFormat,
    required this.onTap,
    required this.onStatusAction,
  });

  final BugEntity bug;
  final String dateFormat;
  final VoidCallback onTap;
  final ValueChanged<BugStatus> onStatusAction;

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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      onTap: onTap,
      borderColor: bug.isOpenState && bug.severity == BugSeverity.critical
          ? colors.danger.withValues(alpha: 0.5)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: (bug.isResolved ? colors.success : colors.danger)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  bug.isResolved
                      ? Icons.verified_outlined
                      : Icons.bug_report_outlined,
                  size: 16,
                  color: bug.isResolved ? colors.success : colors.danger,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'BUG-${AppFormatUtils.shortId(bug.id)}',
                          style: AppTextStyles.codeStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        if (bug.affectedVersion != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            'v${bug.affectedVersion}',
                            style: AppTextStyles.codeStyle(
                              color: colors.accent,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bug.title,
                      style: context.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<BugStatus>(
                tooltip: 'Update bug status',
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
                onSelected: onStatusAction,
                itemBuilder: (context) => BugStatus.values
                    .map(
                      (s) => PopupMenuItem<BugStatus>(
                        value: s,
                        child: Row(
                          children: [
                            Icon(
                              s == bug.status
                                  ? Icons.check_rounded
                                  : Icons.circle_outlined,
                              size: 15,
                              color: s == bug.status
                                  ? colors.accent
                                  : colors.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Text('Mark as ${s.label}'),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          if (bug.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              bug.description,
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
                label: bug.priority.label,
                level: bug.priority.rank,
              ),
              if (bug.reopenedCount > 0)
                StatusBadge(
                  label: 'Reopened ${bug.reopenedCount}x',
                  tone: BadgeTone.warning,
                  showDot: false,
                ),
              if (bug.formattedResolutionTime != null)
                _BugMetaPill(
                  icon: Icons.timer_outlined,
                  label: 'Resolved in ${bug.formattedResolutionTime}',
                ),
              if (bug.featureTitle != null)
                _BugMetaPill(
                  icon: Icons.extension_outlined,
                  label: bug.featureTitle!,
                ),
              if (bug.attachments.isNotEmpty)
                _BugMetaPill(
                  icon: Icons.image_outlined,
                  label: '${bug.attachments.length}',
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            bug.fixedAt != null
                ? 'Reported ${AppDateUtils.formatDate(bug.reportedAt, pattern: dateFormat)} • Fixed ${AppDateUtils.formatDate(bug.fixedAt, pattern: dateFormat)}'
                : 'Reported ${AppDateUtils.formatRelative(bug.reportedAt)} (${AppDateUtils.formatDate(bug.reportedAt, pattern: dateFormat)})',
            style: context.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BugMetaPill extends StatelessWidget {
  const _BugMetaPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      constraints: const BoxConstraints(maxWidth: 185),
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
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.codeStyle(
                color: colors.textSecondary,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
