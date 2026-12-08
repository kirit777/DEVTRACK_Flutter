import 'package:flutter/foundation.dart';

enum CalendarEventKind {
  taskDeadline('Task Deadline'),
  featureDeadline('Feature Deadline'),
  milestoneTarget('Milestone'),
  projectTarget('Project Target'),
  developerLog('Dev Log');

  const CalendarEventKind(this.label);
  final String label;
}

enum CalendarViewMode {
  month('Month'),
  week('Week'),
  day('Day');

  const CalendarViewMode(this.label);
  final String label;
}

@immutable
class CalendarEventEntity {
  const CalendarEventEntity({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.title,
    required this.kind,
    required this.date,
    required this.isCompleted,
    required this.isOverdue,
    this.subtitle,
  });

  final String id;
  final String projectId;
  final String projectName;
  final String title;
  final CalendarEventKind kind;
  final DateTime date;
  final bool isCompleted;
  final bool isOverdue;
  final String? subtitle;
}
