import 'package:flutter/material.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ProjectIconOption {
  const ProjectIconOption({
    required this.name,
    required this.label,
    required this.icon,
  });

  final String name;
  final String label;
  final IconData icon;
}

class ProjectIconHelper {
  ProjectIconHelper._();

  static const List<ProjectIconOption> iconOptions = [
    ProjectIconOption(name: 'code', label: 'Code', icon: Icons.code_rounded),
    ProjectIconOption(
      name: 'smartphone',
      label: 'Mobile',
      icon: Icons.smartphone_rounded,
    ),
    ProjectIconOption(name: 'globe', label: 'Web', icon: Icons.language_rounded),
    ProjectIconOption(name: 'server', label: 'Server', icon: Icons.dns_rounded),
    ProjectIconOption(
      name: 'terminal',
      label: 'CLI / Tool',
      icon: Icons.terminal_rounded,
    ),
    ProjectIconOption(
      name: 'layers',
      label: 'Architecture',
      icon: Icons.layers_rounded,
    ),
    ProjectIconOption(name: 'cpu', label: 'Systems', icon: Icons.memory_rounded),
    ProjectIconOption(
      name: 'database',
      label: 'Database',
      icon: Icons.storage_rounded,
    ),
    ProjectIconOption(
      name: 'shield',
      label: 'Security',
      icon: Icons.shield_outlined,
    ),
    ProjectIconOption(
      name: 'rocket',
      label: 'Launch',
      icon: Icons.rocket_launch_outlined,
    ),
    ProjectIconOption(
      name: 'gamepad',
      label: 'Game',
      icon: Icons.sports_esports_outlined,
    ),
    ProjectIconOption(
      name: 'cloud',
      label: 'Cloud',
      icon: Icons.cloud_outlined,
    ),
  ];

  static const List<String> colorHexOptions = [
    '#2563EB',
    '#0891B2',
    '#059669',
    '#7C3AED',
    '#D97706',
    '#DC2626',
    '#EC4899',
    '#4F46E5',
  ];

  static IconData iconFromName(String name) {
    return iconOptions
        .firstWhere(
          (option) => option.name == name,
          orElse: () => iconOptions.first,
        )
        .icon;
  }

  static Color colorFromHex(String hex) {
    final sanitized = hex.replaceFirst('#', '').trim();
    if (sanitized.length == 6) {
      final parsed = int.tryParse('FF$sanitized', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (sanitized.length == 8) {
      final parsed = int.tryParse(sanitized, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFF2563EB);
  }

  static IconData platformIcon(ProjectPlatform platform) {
    return switch (platform) {
      ProjectPlatform.ios => Icons.phone_iphone_rounded,
      ProjectPlatform.android => Icons.android_rounded,
      ProjectPlatform.flutter => Icons.flutter_dash_rounded,
      ProjectPlatform.web => Icons.language_rounded,
      ProjectPlatform.backend => Icons.dns_rounded,
      ProjectPlatform.desktop => Icons.desktop_mac_rounded,
      ProjectPlatform.gameDevelopment => Icons.sports_esports_outlined,
      ProjectPlatform.other => Icons.folder_outlined,
    };
  }

  static IconData activityIcon(ActivityType type) {
    return switch (type) {
      ActivityType.projectCreated => Icons.create_new_folder_outlined,
      ActivityType.projectUpdated => Icons.edit_note_rounded,
      ActivityType.featureAdded => Icons.extension_outlined,
      ActivityType.featureCompleted => Icons.check_circle_outline_rounded,
      ActivityType.bugReported => Icons.bug_report_outlined,
      ActivityType.bugFixed => Icons.verified_outlined,
      ActivityType.bugReopened => Icons.refresh_rounded,
      ActivityType.taskCompleted => Icons.task_alt_rounded,
      ActivityType.noteAdded => Icons.description_outlined,
      ActivityType.milestoneCompleted => Icons.flag_outlined,
      ActivityType.releaseCreated => Icons.new_releases_outlined,
      ActivityType.logAdded => Icons.history_edu_outlined,
    };
  }
}
