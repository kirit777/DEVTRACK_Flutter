import 'package:flutter/foundation.dart';
import 'package:dev_track/shared/enums/project_enums.dart';

@immutable
class ProjectTechItem {
  const ProjectTechItem({
    required this.id,
    required this.name,
    this.category = 'framework',
    this.version,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String category;
  final String? version;
  final bool isCustom;

  String get displayLabel =>
      (version != null && version!.trim().isNotEmpty) ? '$name $version' : name;
}

@immutable
class ProjectCategoryEntity {
  const ProjectCategoryEntity({
    required this.id,
    required this.name,
    required this.slug,
    required this.iconName,
    required this.colorHex,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String slug;
  final String iconName;
  final String colorHex;
  final int sortOrder;
}

@immutable
class ProjectEntity {
  const ProjectEntity({
    required this.id,
    this.categoryId,
    this.categoryName,
    required this.name,
    required this.description,
    required this.iconName,
    required this.colorHex,
    required this.platform,
    required this.languages,
    required this.technologies,
    required this.status,
    required this.priority,
    this.startDate,
    this.expectedCompletionDate,
    this.actualCompletionDate,
    this.githubUrl,
    this.liveUrl,
    this.clientName,
    this.additionalInfo,
    required this.progressStrategy,
    this.manualProgress,
    required this.milestoneWeight,
    required this.featureWeight,
    required this.taskWeight,
    required this.createdAt,
    required this.updatedAt,
    this.archivedAt,
  });

  final String id;
  final String? categoryId;
  final String? categoryName;
  final String name;
  final String description;
  final String iconName;
  final String colorHex;
  final ProjectPlatform platform;
  final List<String> languages;
  final List<ProjectTechItem> technologies;
  final ProjectStatus status;
  final ProjectPriority priority;
  final DateTime? startDate;
  final DateTime? expectedCompletionDate;
  final DateTime? actualCompletionDate;
  final String? githubUrl;
  final String? liveUrl;
  final String? clientName;
  final String? additionalInfo;
  final ProgressStrategy progressStrategy;
  final double? manualProgress;
  final double milestoneWeight;
  final double featureWeight;
  final double taskWeight;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? archivedAt;

  bool get isArchived => status == ProjectStatus.archived || archivedAt != null;

  List<String> get combinedStackLabels {
    final labels = <String>[
      ...languages,
      ...technologies.map((t) => t.displayLabel),
    ];
    return labels;
  }
}

@immutable
class ProjectProgressMetrics {
  const ProjectProgressMetrics({
    required this.percentage,
    required this.completedMilestones,
    required this.totalMilestones,
    required this.completedFeatures,
    required this.totalFeatures,
    required this.completedTasks,
    required this.remainingTasks,
    required this.totalTasks,
    required this.openBugs,
    required this.totalBugs,
    required this.notesCount,
    required this.releasesCount,
    required this.totalDevelopmentDays,
  });

  final double percentage;
  final int completedMilestones;
  final int totalMilestones;
  final int completedFeatures;
  final int totalFeatures;
  final int completedTasks;
  final int remainingTasks;
  final int totalTasks;
  final int openBugs;
  final int totalBugs;
  final int notesCount;
  final int releasesCount;
  final int totalDevelopmentDays;
}

@immutable
class ProjectWithStats {
  const ProjectWithStats({
    required this.project,
    required this.metrics,
  });

  final ProjectEntity project;
  final ProjectProgressMetrics metrics;
}

@immutable
class ProjectInput {
  const ProjectInput({
    required this.name,
    required this.description,
    required this.iconName,
    required this.colorHex,
    required this.platform,
    required this.languages,
    required this.technologies,
    this.categoryId,
    required this.status,
    required this.priority,
    this.startDate,
    this.expectedCompletionDate,
    this.actualCompletionDate,
    this.githubUrl,
    this.liveUrl,
    this.clientName,
    this.additionalInfo,
    this.progressStrategy = ProgressStrategy.weighted,
    this.manualProgress,
    this.milestoneWeight = 0.4,
    this.featureWeight = 0.35,
    this.taskWeight = 0.25,
  });

  final String name;
  final String description;
  final String iconName;
  final String colorHex;
  final ProjectPlatform platform;
  final List<String> languages;
  final List<String> technologies;
  final String? categoryId;
  final ProjectStatus status;
  final ProjectPriority priority;
  final DateTime? startDate;
  final DateTime? expectedCompletionDate;
  final DateTime? actualCompletionDate;
  final String? githubUrl;
  final String? liveUrl;
  final String? clientName;
  final String? additionalInfo;
  final ProgressStrategy progressStrategy;
  final double? manualProgress;
  final double milestoneWeight;
  final double featureWeight;
  final double taskWeight;
}
