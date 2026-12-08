import 'package:flutter/foundation.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

@immutable
class TaskEntity {
  const TaskEntity({
    required this.id,
    required this.projectId,
    this.projectName,
    this.featureId,
    this.featureTitle,
    this.bugId,
    this.bugTitle,
    this.milestoneId,
    this.milestoneTitle,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.completedAt,
    this.estimatedMinutes,
    this.actualMinutes,
    this.notes,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String? projectName;
  final String? featureId;
  final String? featureTitle;
  final String? bugId;
  final String? bugTitle;
  final String? milestoneId;
  final String? milestoneTitle;
  final String title;
  final String description;
  final TaskStatus status;
  final ProjectPriority priority;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final int? estimatedMinutes;
  final int? actualMinutes;
  final String? notes;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted => status == TaskStatus.completed;

  bool get isOverdue => AppDateUtils.isOverdue(
        dueDate,
        isCompleted: isCompleted || status == TaskStatus.cancelled,
      );
}

@immutable
class TaskInput {
  const TaskInput({
    required this.projectId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    this.featureId,
    this.bugId,
    this.milestoneId,
    this.dueDate,
    this.completedAt,
    this.estimatedMinutes,
    this.actualMinutes,
    this.notes,
  });

  final String projectId;
  final String title;
  final String description;
  final TaskStatus status;
  final ProjectPriority priority;
  final String? featureId;
  final String? bugId;
  final String? milestoneId;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final int? estimatedMinutes;
  final int? actualMinutes;
  final String? notes;
}
