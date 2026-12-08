import 'package:flutter/material.dart';
import 'package:dev_track/core/theme/app_theme.dart';

class PriorityIndicator extends StatelessWidget {
  const PriorityIndicator({
    super.key,
    required this.label,
    required this.level, // 1 = low, 2 = normal, 3 = high, 4 = critical/urgent
    this.compact = false,
  });

  final String label;
  final int level;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final clampedLevel = level.clamp(1, 4);

    final activeColor = switch (clampedLevel) {
      1 => colors.textMuted,
      2 => colors.info,
      3 => colors.warning,
      _ => colors.danger,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (int bar = 1; bar <= 4; bar++) ...[
          Container(
            width: 3,
            height: 4.0 + (bar * 2.2),
            decoration: BoxDecoration(
              color: bar <= clampedLevel ? activeColor : colors.borderStrong,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
          if (bar < 4) const SizedBox(width: 2),
        ],
        if (!compact) ...[
          const SizedBox(width: 6),
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: activeColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}