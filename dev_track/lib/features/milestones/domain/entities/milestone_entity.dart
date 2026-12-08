import 'package:flutter/foundation.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

@immutable
class MilestoneEntity {
  const MilestoneEntity({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    this.targetDate,
    this.completedAt,
    required this.status,
    required this.priority,
    required this.sortOrder,
    required this.linkedFeatureIds,
    required this.linkedFeatureTitles,
    required this.completedFeaturesCount,
    required this.linkedTaskIds,
    required this.linkedTaskTitles,
    required this.completedTasksCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String title;
  final String description;
  final DateTime? targetDate;
  final DateTime? completedAt;
  final MilestoneStatus status;
  final ProjectPriority priority;
  final int sortOrder;
  final List<String> linkedFeatureIds;
  final List<String> linkedFeatureTitles;
  final int completedFeaturesCount;
  final List<String> linkedTaskIds;
  final List<String> linkedTaskTitles;
  final int completedTasksCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted => status == MilestoneStatus.completed;

  bool get isOverdue => AppDateUtils.isOverdue(
        targetDate,
        isCompleted: isCompleted,
      );

  int get totalLinkedWorkItems =>
      linkedFeatureIds.length + linkedTaskIds.length;

  int get completedLinkedWorkItems =>
      completedFeaturesCount + completedTasksCount;
}

@immutable
class MilestoneInput {
  const MilestoneInput({
    required this.projectId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    this.targetDate,
    this.completedAt,
    this.featureIds = const <String>[],
    this.taskIds = const <String>[],
  });

  final String projectId;
  final String title;
  final String description;
  final MilestoneStatus status;
  final ProjectPriority priority;
  final DateTime? targetDate;
  final DateTime? completedAt;
  final List<String> featureIds;
  final List<String> taskIds;
}
