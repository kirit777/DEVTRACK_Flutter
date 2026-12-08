import 'package:flutter/material.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/format_utils.dart';

class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.percentage,
    this.height = 6.0,
    this.showLabel = false,
    this.color,
  });

  final double percentage;
  final double height;
  final bool showLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final clamped = percentage.clamp(0.0, 100.0);
    final effectiveColor = color ??
        (clamped >= 100.0 ? colors.success : colors.accent);

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(height),
            child: SizedBox(
              height: height,
              child: LinearProgressIndicator(
                value: clamped / 100.0,
                backgroundColor: colors.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
              ),
            ),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(width: 10),
          Text(
            AppFormatUtils.formatPercentage(clamped),
            style: AppTextStyles.codeStyle(
              color: colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}