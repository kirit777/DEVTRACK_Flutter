import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/priority_indicator.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.dateFormat,
    required this.onTap,
    required this.onStatusChanged,
    required this.onDelete,
    this.compact = false,
  });

  final TaskEntity task;
  final String dateFormat;
  final VoidCallback onTap;
  final ValueChanged<TaskStatus> onStatusChanged;
  final VoidCallback onDelete;
  final bool compact;

  BadgeTone _statusTone(TaskStatus status) {
    return switch (status) {
      TaskStatus.todo => BadgeTone.neutral,
      TaskStatus.inProgress => BadgeTone.accent,
      TaskStatus.completed => BadgeTone.success,
      TaskStatus.cancelled => BadgeTone.neutral,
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
      borderColor: task.isOverdue ? colors.danger.withValues(alpha: 0.45) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => onStatusChanged(
                  task.isCompleted ? TaskStatus.todo : TaskStatus.completed,
                ),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.only(top: 1, right: 8),
                  child: Icon(
                    task.isCompleted
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    size: 20,
                    color:
                        task.isCompleted ? colors.success : colors.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  task.title,
                  style: context.textTheme.titleMedium?.copyWith(
                    decoration: task.isCompleted ||
                            task.status == TaskStatus.cancelled
                        ? TextDecoration.lineThrough
                        : null,
                    color: task.isCompleted ||
                            task.status == TaskStatus.cancelled
                        ? colors.textMuted
                        : colors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Task actions',
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
                onSelected: (value) {
                  if (value == 'delete') {
                    onDelete();
                  } else {
                    onStatusChanged(TaskStatus.fromValue(value));
                  }
                },
                itemBuilder: (context) => [
                  for (final s in TaskStatus.values)
                    PopupMenuItem<String>(
                      value: s.value,
                      child: Row(
                        children: [
                          Icon(
                            s == task.status
                                ? Icons.check_rounded
                                : Icons.circle_outlined,
                            size: 15,
                            color: s == task.status
                                ? colors.accent
                                : colors.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Text('Move to ${s.label}'),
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
                          'Delete Task',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (!compact && task.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(
                task.description,
                style: context.textTheme.bodyMedium?.copyWith(fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Padding(
            padding: EdgeInsets.only(left: compact ? 0 : 28),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!compact)
                  StatusBadge(
                    label: task.status.label,
                    tone: _statusTone(task.status),
                  ),
                PriorityIndicator(
                  label: task.priority.label,
                  level: task.priority.weight,
                  compact: compact,
                ),
                if (task.featureTitle != null)
                  _TaskLinkPill(
                    icon: Icons.extension_outlined,
                    label: task.featureTitle!,
                  ),
                if (task.bugTitle != null)
                  _TaskLinkPill(
                    icon: Icons.bug_report_outlined,
                    label: task.bugTitle!,
                  ),
                if (task.estimatedMinutes != null)
                  _TaskLinkPill(
                    icon: Icons.timer_outlined,
                    label: AppFormatUtils.formatDurationMinutes(
                      task.estimatedMinutes!,
                    ),
                  ),
                if (task.dueDate != null)
                  StatusBadge(
                    label: task.isOverdue
                        ? 'Overdue • ${AppDateUtils.formatDate(task.dueDate, pattern: dateFormat)}'
                        : AppDateUtils.formatDate(
                            task.dueDate,
                            pattern: dateFormat,
                          ),
                    tone: task.isOverdue ? BadgeTone.danger : BadgeTone.neutral,
                    showDot: task.isOverdue,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskLinkPill extends StatelessWidget {
  const _TaskLinkPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      constraints: const BoxConstraints(maxWidth: 180),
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
