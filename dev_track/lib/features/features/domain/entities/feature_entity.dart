import 'package:flutter/foundation.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

@immutable
class FeatureEntity {
  const FeatureEntity({
    required this.id,
    required this.projectId,
    this.releaseId,
    this.releaseVersion,
    this.milestoneId,
    this.milestoneTitle,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    this.estimatedEffortHours,
    this.actualEffortHours,
    this.startDate,
    this.dueDate,
    this.completedAt,
    required this.sortOrder,
    required this.linkedTasksCount,
    required this.completedTasksCount,
    required this.linkedNotesCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String? releaseId;
  final String? releaseVersion;
  final String? milestoneId;
  final String? milestoneTitle;
  final String title;
  final String description;
  final FeatureStatus status;
  final ProjectPriority priority;
  final double? estimatedEffortHours;
  final double? actualEffortHours;
  final DateTime? startDate;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final int sortOrder;
  final int linkedTasksCount;
  final int completedTasksCount;
  final int linkedNotesCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted => status == FeatureStatus.completed;

  bool get isOverdue => AppDateUtils.isOverdue(
        dueDate,
        isCompleted: isCompleted || status == FeatureStatus.cancelled,
      );
}

@immutable
class FeatureInput {
  const FeatureInput({
    required this.projectId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    this.releaseId,
    this.milestoneId,
    this.estimatedEffortHours,
    this.actualEffortHours,
    this.startDate,
    this.dueDate,
    this.completedAt,
  });

  final String projectId;
  final String title;
  final String description;
  final FeatureStatus status;
  final ProjectPriority priority;
  final String? releaseId;
  final String? milestoneId;
  final double? estimatedEffortHours;
  final double? actualEffortHours;
  final DateTime? startDate;
  final DateTime? dueDate;
  final DateTime? completedAt;
}
