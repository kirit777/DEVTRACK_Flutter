import 'package:flutter/foundation.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

enum ReportDateRange {
  last7Days('7D', 'Last 7 Days', 7),
  last30Days('30D', 'Last 30 Days', 30),
  last90Days('90D', 'Last 90 Days', 90),
  allTime('All', 'All Time', null);

  const ReportDateRange(this.shortLabel, this.label, this.days);
  final String shortLabel;
  final String label;
  final int? days;
}

@immutable
class ProjectAnalyticsSummary {
  const ProjectAnalyticsSummary({
    required this.totalProjects,
    required this.activeProjects,
    required this.completedProjects,
    required this.onHoldProjects,
    required this.averageProgressPercentage,
  });

  final int totalProjects;
  final int activeProjects;
  final int completedProjects;
  final int onHoldProjects;
  final double averageProgressPercentage;
}

@immutable
class FeatureAnalyticsSummary {
  const FeatureAnalyticsSummary({
    required this.totalFeatures,
    required this.completedFeatures,
    required this.upcomingFeatures,
    required this.inProgressFeatures,
    required this.cancelledFeatures,
  });

  final int totalFeatures;
  final int completedFeatures;
  final int upcomingFeatures;
  final int inProgressFeatures;
  final int cancelledFeatures;
}

@immutable
class BugAnalyticsSummary {
  const BugAnalyticsSummary({
    required this.totalReportedBugs,
    required this.openBugs,
    required this.fixedBugs,
    required this.reopenedBugs,
    this.averageResolutionDuration,
    required this.bugsBySeverity,
  });

  final int totalReportedBugs;
  final int openBugs;
  final int fixedBugs;
  final int reopenedBugs;
  final Duration? averageResolutionDuration;
  final Map<BugSeverity, int> bugsBySeverity;

  String get formattedAverageResolutionTime {
    final d = averageResolutionDuration;
    if (d == null) return '—';
    if (d.inMinutes < 1) return '< 1m';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) {
      final mins = d.inMinutes % 60;
      return mins == 0 ? '${d.inHours}h' : '${d.inHours}h ${mins}m';
    }
    final hours = d.inHours % 24;
    return hours == 0 ? '${d.inDays}d' : '${d.inDays}d ${hours}h';
  }
}

@immutable
class TimeBucketPoint {
  const TimeBucketPoint({
    required this.label,
    required this.value,
  });

  final String label;
  final double value;
}

@immutable
class ProjectTimeMetric {
  const ProjectTimeMetric({
    required this.projectId,
    required this.projectName,
    required this.colorHex,
    required this.totalMinutes,
  });

  final String projectId;
  final String projectName;
  final String colorHex;
  final int totalMinutes;

  double get hours => totalMinutes / 60.0;
}

@immutable
class DevelopmentAnalyticsSummary {
  const DevelopmentAnalyticsSummary({
    required this.dailyActivity,
    required this.weeklyActivity,
    required this.monthlyActivity,
    required this.timeSpentPerProject,
    required this.completedTasksOverTime,
    required this.totalLoggedMinutes,
  });

  final List<TimeBucketPoint> dailyActivity;
  final List<TimeBucketPoint> weeklyActivity;
  final List<TimeBucketPoint> monthlyActivity;
  final List<ProjectTimeMetric> timeSpentPerProject;
  final List<TimeBucketPoint> completedTasksOverTime;
  final int totalLoggedMinutes;
}

@immutable
class WorkspaceReportData {
  const WorkspaceReportData({
    required this.projectAnalytics,
    required this.featureAnalytics,
    required this.bugAnalytics,
    required this.developmentAnalytics,
  });

  final ProjectAnalyticsSummary projectAnalytics;
  final FeatureAnalyticsSummary featureAnalytics;
  final BugAnalyticsSummary bugAnalytics;
  final DevelopmentAnalyticsSummary developmentAnalytics;
}
