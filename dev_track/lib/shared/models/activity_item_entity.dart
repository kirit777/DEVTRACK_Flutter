import 'package:flutter/foundation.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

@immutable
class ActivityItemEntity {
  const ActivityItemEntity({
    required this.id,
    this.projectId,
    this.projectName,
    required this.activityType,
    required this.entityType,
    required this.entityId,
    required this.title,
    required this.description,
    required this.occurredAt,
  });

  final String id;
  final String? projectId;
  final String? projectName;
  final ActivityType activityType;
  final String entityType;
  final String entityId;
  final String title;
  final String description;
  final DateTime occurredAt;
}
