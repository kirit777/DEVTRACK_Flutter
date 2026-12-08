import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/projects/domain/usecases/calculate_project_progress.dart';
import 'package:dev_track/features/reports/domain/entities/reports_entities.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ReportsRepository {
  ReportsRepository(
    this._db, {
    CalculateProjectProgress progressCalculator =
        const CalculateProjectProgress(),
  }) : _progressCalculator = progressCalculator;

  final AppDatabase _db;
  final CalculateProjectProgress _progressCalculator;

  Future<WorkspaceReportData> generateReport({
    String? projectId,
    ReportDateRange dateRange = ReportDateRange.last30Days,
  }) async {
    final now = DateTime.now();
    final cutoff = dateRange.days != null
        ? DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: dateRange.days! - 1))
        : null;

    bool inRange(DateTime dt) => cutoff == null || !dt.isBefore(cutoff);

    // 1. Projects
    final allProjects = await (_db.select(_db.projects)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            if (projectId == null) return base;
            return base & t.id.equals(projectId);
          }))
        .get();

    final allFeatures = await (_db.select(_db.features)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            if (projectId == null) return base;
            return base & t.projectId.equals(projectId);
          }))
        .get();

    final allBugs = await (_db.select(_db.bugs)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            if (projectId == null) return base;
            return base & t.projectId.equals(projectId);
          }))
        .get();

    final allTasks = await (_db.select(_db.tasks)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            if (projectId == null) return base;
            return base & t.projectId.equals(projectId);
          }))
        .get();

    final allMilestones = await (_db.select(_db.milestones)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            if (projectId == null) return base;
            return base & t.projectId.equals(projectId);
          }))
        .get();

    final allLogs = await (_db.select(_db.developerLogs)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            if (projectId == null) return base;
            return base & t.projectId.equals(projectId);
          }))
        .get();

    final allActivities = await (_db.select(_db.activityHistory)
          ..where((t) {
            final base = t.isDeleted.equals(false);
            if (projectId == null) return base;
            return base & t.projectId.equals(projectId);
          }))
        .get();

    // Project Analytics
    final activeCount = allProjects
        .where(
          (p) =>
              p.status == ProjectStatus.inProgress.value ||
              p.status == ProjectStatus.planning.value,
        )
        .length;
    final completedCount = allProjects
        .where((p) => p.status == ProjectStatus.completed.value)
        .length;
    final onHoldCount = allProjects
        .where((p) => p.status == ProjectStatus.onHold.value)
        .length;

    double avgProgress = 0.0;
    if (allProjects.isNotEmpty) {
      double progressSum = 0.0;
      for (final p in allProjects) {
        final pMilestones =
            allMilestones.where((m) => m.projectId == p.id).toList();
        final pFeatures = allFeatures
            .where(
              (f) =>
                  f.projectId == p.id &&
                  f.status != FeatureStatus.cancelled.value,
            )
            .toList();
        final pTasks = allTasks
            .where(
              (t) =>
                  t.projectId == p.id && t.status != TaskStatus.cancelled.value,
            )
            .toList();

        progressSum += _progressCalculator.calculate(
          strategy: ProgressStrategy.fromValue(p.progressStrategy),
          status: ProjectStatus.fromValue(p.status),
          manualProgress: p.manualProgress,
          completedMilestones: pMilestones
              .where((m) => m.status == MilestoneStatus.completed.value)
              .length,
          totalMilestones: pMilestones.length,
          completedFeatures: pFeatures
              .where((f) => f.status == FeatureStatus.completed.value)
              .length,
          totalFeatures: pFeatures.length,
          completedTasks: pTasks
              .where((t) => t.status == TaskStatus.completed.value)
              .length,
          totalTasks: pTasks.length,
          milestoneWeight: p.milestoneWeight,
          featureWeight: p.featureWeight,
          taskWeight: p.taskWeight,
        );
      }
      avgProgress = progressSum / allProjects.length;
    }

    // Feature Analytics
    final scopedFeatures =
        allFeatures.where((f) => inRange(f.createdAt)).toList();
    final featureAnalytics = FeatureAnalyticsSummary(
      totalFeatures: scopedFeatures.length,
      completedFeatures: scopedFeatures
          .where((f) => f.status == FeatureStatus.completed.value)
          .length,
      upcomingFeatures: scopedFeatures
          .where((f) => f.status == FeatureStatus.upcoming.value)
          .length,
      inProgressFeatures: scopedFeatures
          .where((f) => f.status == FeatureStatus.inProgress.value)
          .length,
      cancelledFeatures: scopedFeatures
          .where((f) => f.status == FeatureStatus.cancelled.value)
          .length,
    );

    // Bug Analytics
    final scopedBugs = allBugs.where((b) => inRange(b.reportedAt)).toList();
    final severityCounts = <BugSeverity, int>{
      for (final sev in BugSeverity.values) sev: 0,
    };
    final resolutionSeconds = <int>[];
    for (final b in scopedBugs) {
      final sev = BugSeverity.fromValue(b.severity);
      severityCounts[sev] = (severityCounts[sev] ?? 0) + 1;
      if (b.fixedAt != null) {
        final diff = b.fixedAt!.difference(b.reportedAt).inSeconds;
        resolutionSeconds.add(diff < 0 ? 0 : diff);
      }
    }

    Duration? avgResolution;
    if (resolutionSeconds.isNotEmpty) {
      final totalSecs =
          resolutionSeconds.fold<int>(0, (sum, s) => sum + s);
      avgResolution =
          Duration(seconds: (totalSecs / resolutionSeconds.length).round());
    }

    final bugAnalytics = BugAnalyticsSummary(
      totalReportedBugs: scopedBugs.length,
      openBugs: scopedBugs
          .where(
            (b) =>
                b.status == BugStatus.open.value ||
                b.status == BugStatus.inProgress.value,
          )
          .length,
      fixedBugs: scopedBugs
          .where(
            (b) =>
                b.status == BugStatus.fixed.value ||
                b.status == BugStatus.verified.value,
          )
          .length,
      reopenedBugs: scopedBugs
          .where(
            (b) => b.status == BugStatus.reopened.value || b.reopenedCount > 0,
          )
          .length,
      averageResolutionDuration: avgResolution,
      bugsBySeverity: severityCounts,
    );

    // Development Analytics
    final dailyActivity = _buildDailyBuckets(allActivities, now);
    final weeklyActivity = _buildWeeklyBuckets(allActivities, now);
    final monthlyActivity = _buildMonthlyBuckets(allActivities, now);

    final scopedLogs = allLogs.where((l) => inRange(l.logDate)).toList();
    final minutesByProject = <String, int>{};
    int totalLoggedMinutes = 0;
    for (final l in scopedLogs) {
      minutesByProject[l.projectId] =
          (minutesByProject[l.projectId] ?? 0) + l.timeSpentMinutes;
      totalLoggedMinutes += l.timeSpentMinutes;
    }

    final timeSpentPerProject = allProjects
        .map(
          (p) => ProjectTimeMetric(
            projectId: p.id,
            projectName: p.name,
            colorHex: p.colorHex,
            totalMinutes: minutesByProject[p.id] ?? 0,
          ),
        )
        .where((m) => m.totalMinutes > 0)
        .toList()
      ..sort((a, b) => b.totalMinutes.compareTo(a.totalMinutes));

    final completedTasksOverTime = _buildCompletedTasksTrend(allTasks, now);

    return WorkspaceReportData(
      projectAnalytics: ProjectAnalyticsSummary(
        totalProjects: allProjects.length,
        activeProjects: activeCount,
        completedProjects: completedCount,
        onHoldProjects: onHoldCount,
        averageProgressPercentage: avgProgress,
      ),
      featureAnalytics: featureAnalytics,
      bugAnalytics: bugAnalytics,
      developmentAnalytics: DevelopmentAnalyticsSummary(
        dailyActivity: dailyActivity,
        weeklyActivity: weeklyActivity,
        monthlyActivity: monthlyActivity,
        timeSpentPerProject: timeSpentPerProject,
        completedTasksOverTime: completedTasksOverTime,
        totalLoggedMinutes: totalLoggedMinutes,
      ),
    );
  }

  List<TimeBucketPoint> _buildDailyBuckets(
    List<ActivityHistoryData> activities,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      final count = activities
          .where(
            (a) =>
                a.occurredAt.year == day.year &&
                a.occurredAt.month == day.month &&
                a.occurredAt.day == day.day,
          )
          .length;
      return TimeBucketPoint(
        label: DateFormat('E').format(day),
        value: count.toDouble(),
      );
    });
  }

  List<TimeBucketPoint> _buildWeeklyBuckets(
    List<ActivityHistoryData> activities,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    final currentWeekStart = today.subtract(Duration(days: today.weekday - 1));
    return List.generate(6, (index) {
      final weekStart =
          currentWeekStart.subtract(Duration(days: (5 - index) * 7));
      final weekEnd = weekStart.add(const Duration(days: 7));
      final count = activities
          .where(
            (a) =>
                !a.occurredAt.isBefore(weekStart) &&
                a.occurredAt.isBefore(weekEnd),
          )
          .length;
      return TimeBucketPoint(
        label: DateFormat('M/d').format(weekStart),
        value: count.toDouble(),
      );
    });
  }

  List<TimeBucketPoint> _buildMonthlyBuckets(
    List<ActivityHistoryData> activities,
    DateTime now,
  ) {
    return List.generate(6, (index) {
      final monthDate = DateTime(now.year, now.month - (5 - index), 1);
      final count = activities
          .where(
            (a) =>
                a.occurredAt.year == monthDate.year &&
                a.occurredAt.month == monthDate.month,
          )
          .length;
      return TimeBucketPoint(
        label: DateFormat('MMM').format(monthDate),
        value: count.toDouble(),
      );
    });
  }

  List<TimeBucketPoint> _buildCompletedTasksTrend(
    List<Task> tasks,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      final count = tasks.where((t) {
        final completed = t.completedAt;
        if (completed == null) return false;
        return completed.year == day.year &&
            completed.month == day.month &&
            completed.day == day.day;
      }).length;
      return TimeBucketPoint(
        label: DateFormat('M/d').format(day),
        value: count.toDouble(),
      );
    });
  }
}
