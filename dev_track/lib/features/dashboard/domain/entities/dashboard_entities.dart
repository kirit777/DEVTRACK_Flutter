import 'package:flutter/foundation.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

@immutable
class DashboardStats {
  const DashboardStats({
    required this.totalProjects,
    required this.activeProjects,
    required this.completedProjects,
    required this.openBugs,
    required this.pendingTasks,
  });

  final int totalProjects;
  final int activeProjects;
  final int completedProjects;
  final int openBugs;
  final int pendingTasks;
}

enum UpcomingItemKind { projectDeadline, milestone, feature, task }

@immutable
class UpcomingWorkItem {
  const UpcomingWorkItem({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.title,
    required this.kind,
    required this.dueDate,
    required this.isOverdue,
  });

  final String id;
  final String projectId;
  final String projectName;
  final String title;
  final UpcomingItemKind kind;
  final DateTime dueDate;
  final bool isOverdue;
}

@immutable
class DashboardData {
  const DashboardData({
    required this.stats,
    required this.activeProjects,
    required this.upcomingWork,
    required this.recentActivity,
  });

  final DashboardStats stats;
  final List<ProjectWithStats> activeProjects;
  final List<UpcomingWorkItem> upcomingWork;
  final List<ActivityItemEntity> recentActivity;
}
