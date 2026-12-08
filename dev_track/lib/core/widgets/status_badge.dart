import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';

enum BadgeTone { neutral, accent, success, warning, danger, info }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.neutral,
    this.showDot = true,
  });

  final String label;
  final BadgeTone tone;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final (Color fg, Color bg) = switch (tone) {
      BadgeTone.neutral => (colors.textSecondary, colors.surfaceElevated),
      BadgeTone.accent => (colors.accent, colors.accentSoft),
      BadgeTone.success => (colors.success, colors.successSoft),
      BadgeTone.warning => (colors.warning, colors.warningSoft),
      BadgeTone.danger => (colors.danger, colors.dangerSoft),
      BadgeTone.info => (colors.info, colors.infoSoft),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        border: Border.all(color: fg.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}