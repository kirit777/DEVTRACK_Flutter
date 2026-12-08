import 'package:flutter/material.dart';

import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/utils/project_icon_helper.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';

class DeveloperLogCard extends StatelessWidget {
  const DeveloperLogCard({
    super.key,
    required this.log,
    required this.dateFormat,
    required this.onTap,
    required this.onDelete,
  });

  final DeveloperLogEntity log;
  final String dateFormat;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final projectColor = ProjectIconHelper.colorFromHex(log.projectColorHex);

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: projectColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  log.projectName,
                  style: context.textTheme.labelLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusBadge(
                label: AppFormatUtils.formatDurationMinutes(log.timeSpentMinutes),
                tone: BadgeTone.accent,
                showDot: false,
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Delete log',
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 16,
                  color: colors.textMuted,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            log.workSummary,
            style: context.textTheme.titleMedium,
          ),
          if (log.completedWork.isNotEmpty) ...[
            const SizedBox(height: 8),
            _LogDetailSection(
              icon: Icons.check_circle_outline_rounded,
              label: 'Completed',
              text: log.completedWork,
              toneColor: colors.success,
            ),
          ],
          if (log.problemsEncountered.isNotEmpty) ...[
            const SizedBox(height: 6),
            _LogDetailSection(
              icon: Icons.warning_amber_rounded,
              label: 'Problems / Blockers',
              text: log.problemsEncountered,
              toneColor: colors.warning,
            ),
          ],
          if (log.pendingWork.isNotEmpty) ...[
            const SizedBox(height: 6),
            _LogDetailSection(
              icon: Icons.pending_actions_rounded,
              label: 'Next / Pending',
              text: log.pendingWork,
              toneColor: colors.info,
            ),
          ],
          if (log.additionalNotes != null &&
              log.additionalNotes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              log.additionalNotes!,
              style: context.textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            AppDateUtils.formatDate(log.logDate, pattern: dateFormat),
            style: AppTextStyles.codeStyle(
              color: colors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _LogDetailSection extends StatelessWidget {
  const _LogDetailSection({
    required this.icon,
    required this.label,
    required this.text,
    required this.toneColor,
  });

  final IconData icon;
  final String label;
  final String text;
  final Color toneColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 14, color: toneColor),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: context.textTheme.bodyMedium?.copyWith(fontSize: 13),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: toneColor,
                  ),
                ),
                TextSpan(text: text),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
