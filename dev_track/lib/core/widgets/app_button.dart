import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, outline, ghost, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.isCompact = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isCompact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final disabled = onPressed == null || isLoading;

    Color backgroundColor;
    Color foregroundColor;
    BorderSide borderSide;

    switch (variant) {
      case AppButtonVariant.primary:
        backgroundColor = disabled ? colors.accent.withValues(alpha: 0.45) : colors.accent;
        foregroundColor = Colors.white;
        borderSide = BorderSide.none;
      case AppButtonVariant.secondary:
        backgroundColor = colors.surfaceElevated;
        foregroundColor = disabled ? colors.textMuted : colors.textPrimary;
        borderSide = BorderSide(color: colors.border, width: 1);
      case AppButtonVariant.outline:
        backgroundColor = Colors.transparent;
        foregroundColor = disabled ? colors.textMuted : colors.accent;
        borderSide = BorderSide(
          color: disabled ? colors.border : colors.accent,
          width: 1,
        );
      case AppButtonVariant.ghost:
        backgroundColor = Colors.transparent;
        foregroundColor = disabled ? colors.textMuted : colors.textSecondary;
        borderSide = BorderSide.none;
      case AppButtonVariant.danger:
        backgroundColor = disabled ? colors.danger.withValues(alpha: 0.45) : colors.danger;
        foregroundColor = Colors.white;
        borderSide = BorderSide.none;
    }

    final height = isCompact ? 36.0 : 44.0;
    final horizontalPadding = isCompact ? 12.0 : 16.0;

    final button = SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          side: borderSide,
        ),
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading) ...[
                  SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else if (icon != null) ...[
                  Icon(icon, size: isCompact ? 16 : 18, color: foregroundColor),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: context.textTheme.labelLarge?.copyWith(
                    color: foregroundColor,
                    fontSize: isCompact ? 12.5 : 13.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return button;
  }
}