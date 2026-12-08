import 'package:flutter/material.dart';

class DeveloperAccentOption {
  const DeveloperAccentOption({
    required this.id,
    required this.name,
    required this.color,
  });

  final String id;
  final String name;
  final Color color;
}

class AppPalette {
  AppPalette._();

  static const List<DeveloperAccentOption> accentOptions = [
    DeveloperAccentOption(
      id: 'cobalt',
      name: 'Cobalt Blue',
      color: Color(0xFF2563EB),
    ),
    DeveloperAccentOption(
      id: 'cyan',
      name: 'Electric Cyan',
      color: Color(0xFF0891B2),
    ),
    DeveloperAccentOption(
      id: 'emerald',
      name: 'Terminal Emerald',
      color: Color(0xFF059669),
    ),
    DeveloperAccentOption(
      id: 'violet',
      name: 'Indigo Violet',
      color: Color(0xFF7C3AED),
    ),
    DeveloperAccentOption(
      id: 'amber',
      name: 'Amber Gold',
      color: Color(0xFFD97706),
    ),
  ];

  static Color accentFromId(String? id) {
    return accentOptions
        .firstWhere(
          (item) => item.id == id,
          orElse: () => accentOptions.first,
        )
        .color;
  }
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.info,
    required this.infoSoft,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceSubtle;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color info;
  final Color infoSoft;

  factory AppColors.dark({required Color accent}) {
    return AppColors(
      background: const Color(0xFF0B0F17),
      surface: const Color(0xFF111827),
      surfaceElevated: const Color(0xFF172033),
      surfaceSubtle: const Color(0xFF0E1420),
      border: const Color(0xFF222E44),
      borderStrong: const Color(0xFF334155),
      textPrimary: const Color(0xFFF8FAFC),
      textSecondary: const Color(0xFF94A3B8),
      textMuted: const Color(0xFF64748B),
      accent: accent,
      accentSoft: accent.withValues(alpha: 0.16),
      success: const Color(0xFF10B981),
      successSoft: const Color(0xFF10B981).withValues(alpha: 0.16),
      warning: const Color(0xFFF59E0B),
      warningSoft: const Color(0xFFF59E0B).withValues(alpha: 0.16),
      danger: const Color(0xFFEF4444),
      dangerSoft: const Color(0xFFEF4444).withValues(alpha: 0.16),
      info: const Color(0xFF38BDF8),
      infoSoft: const Color(0xFF38BDF8).withValues(alpha: 0.16),
    );
  }

  factory AppColors.light({required Color accent}) {
    return AppColors(
      background: const Color(0xFFF8FAFC),
      surface: const Color(0xFFFFFFFF),
      surfaceElevated: const Color(0xFFF1F5F9),
      surfaceSubtle: const Color(0xFFF8FAFC),
      border: const Color(0xFFE2E8F0),
      borderStrong: const Color(0xFFCBD5E1),
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF475569),
      textMuted: const Color(0xFF94A3B8),
      accent: accent,
      accentSoft: accent.withValues(alpha: 0.10),
      success: const Color(0xFF059669),
      successSoft: const Color(0xFF059669).withValues(alpha: 0.10),
      warning: const Color(0xFFD97706),
      warningSoft: const Color(0xFFD97706).withValues(alpha: 0.10),
      danger: const Color(0xFFDC2626),
      dangerSoft: const Color(0xFFDC2626).withValues(alpha: 0.10),
      info: const Color(0xFF0284C7),
      infoSoft: const Color(0xFF0284C7).withValues(alpha: 0.10),
    );
  }

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceSubtle,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    Color? info,
    Color? infoSoft,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      info: info ?? this.info,
      infoSoft: infoSoft ?? this.infoSoft,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t)!,
    );
  }
}
