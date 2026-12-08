import 'package:drift/drift.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/features/dashboard/domain/entities/dashboard_entities.dart';
import 'package:dev_track/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:dev_track/features/projects/domain/repositories/project_repository.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({
    required AppDatabase database,
    required ProjectRepository projectRepository,
  })  : _db = database,
        _projectRepository = projectRepository;

  final AppDatabase _db;
  final ProjectRepository _projectRepository;

  @override
  Stream<DashboardData> watchDashboardData() {
    return _projectRepository
        .watchAllProjects(includeArchived: true)
        .asyncMap((allProjects) async {
      final projectNameById = {
        for (final item in allProjects) item.project.id: item.project.name,
      };

      final totalProjects = allProjects.length;
      final activeList = allProjects
          .where(
            (item) =>
                item.project.status == ProjectStatus.inProgress ||
                item.project.status == ProjectStatus.planning,
          )
          .toList();
      final completedProjects = allProjects
          .where((item) => item.project.status == ProjectStatus.completed)
          .length;

      final openBugs = await _db.bugs
          .count(
            where: (t) =>
                t.isDeleted.equals(false) &
                (t.status.equals(BugStatus.open.value) |
                    t.status.equals(BugStatus.inProgress.value) |
                    t.status.equals(BugStatus.reopened.value)),
          )
          .getSingle();

      final pendingTasks = await _db.tasks
          .count(
            where: (t) =>
                t.isDeleted.equals(false) &
                (t.status.equals(TaskStatus.todo.value) |
                    t.status.equals(TaskStatus.inProgress.value)),
          )
          .getSingle();

      final upcomingWork = await _fetchUpcomingWork(allProjects, projectNameById);
      final recentActivity = await _fetchRecentActivity(projectNameById);

      return DashboardData(
        stats: DashboardStats(
          totalProjects: totalProjects,
          activeProjects: activeList.length,
          completedProjects: completedProjects,
          openBugs: openBugs,
          pendingTasks: pendingTasks,
        ),
        activeProjects: activeList.take(4).toList(),
        upcomingWork: upcomingWork,
        recentActivity: recentActivity,
      );
    });
  }

  Future<List<UpcomingWorkItem>> _fetchUpcomingWork(
    List<dynamic> allProjects,
    Map<String, String> projectNameById,
  ) async {
    final items = <UpcomingWorkItem>[];

    // 1. Project target dates for active projects
    for (final item in allProjects) {
      final p = item.project;
      if (p.expectedCompletionDate != null &&
          (p.status == ProjectStatus.planning ||
              p.status == ProjectStatus.inProgress)) {
        items.add(
          UpcomingWorkItem(
            id: p.id,
            projectId: p.id,
            projectName: p.name,
            title: 'Project Target: ${p.name}',
            kind: UpcomingItemKind.projectDeadline,
            dueDate: p.expectedCompletionDate!,
            isOverdue: AppDateUtils.isOverdue(p.expectedCompletionDate),
          ),
        );
      }
    }

    // 2. Upcoming tasks
    final tasks = await (_db.select(_db.tasks)
          ..where(
            (t) =>
                t.isDeleted.equals(false) &
                t.dueDate.isNotNull() &
                (t.status.equals(TaskStatus.todo.value) |
                    t.status.equals(TaskStatus.inProgress.value)),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.dueDate)])
          ..limit(8))
        .get();

    for (final task in tasks) {
      items.add(
        UpcomingWorkItem(
          id: task.id,
          projectId: task.projectId,
          projectName: projectNameById[task.projectId] ?? 'Project',
          title: task.title,
          kind: UpcomingItemKind.task,
          dueDate: task.dueDate!,
          isOverdue: AppDateUtils.isOverdue(task.dueDate),
        ),
      );
    }

    // 3. Upcoming milestones
    final milestones = await (_db.select(_db.milestones)
          ..where(
            (m) =>
                m.isDeleted.equals(false) &
                m.targetDate.isNotNull() &
                m.status.isNotValue(MilestoneStatus.completed.value),
          )
          ..orderBy([(m) => OrderingTerm.asc(m.targetDate)])
          ..limit(6))
        .get();

    for (final m in milestones) {
      items.add(
        UpcomingWorkItem(
          id: m.id,
          projectId: m.projectId,
          projectName: projectNameById[m.projectId] ?? 'Project',
          title: m.title,
          kind: UpcomingItemKind.milestone,
          dueDate: m.targetDate!,
          isOverdue: AppDateUtils.isOverdue(m.targetDate),
        ),
      );
    }

    // 4. Upcoming high-priority features with due dates
    final features = await (_db.select(_db.features)
          ..where(
            (f) =>
                f.isDeleted.equals(false) &
                f.dueDate.isNotNull() &
                (f.status.equals(FeatureStatus.upcoming.value) |
                    f.status.equals(FeatureStatus.inProgress.value)),
          )
          ..orderBy([(f) => OrderingTerm.asc(f.dueDate)])
          ..limit(6))
        .get();

    for (final f in features) {
      items.add(
        UpcomingWorkItem(
          id: f.id,
          projectId: f.projectId,
          projectName: projectNameById[f.projectId] ?? 'Project',
          title: f.title,
          kind: UpcomingItemKind.feature,
          dueDate: f.dueDate!,
          isOverdue: AppDateUtils.isOverdue(f.dueDate),
        ),
      );
    }

    items.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return items.take(6).toList();
  }

  Future<List<ActivityItemEntity>> _fetchRecentActivity(
    Map<String, String> projectNameById,
  ) async {
    final rows = await (_db.select(_db.activityHistory)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
          ..limit(10))
        .get();

    return rows
        .map(
          (row) => ActivityItemEntity(
            id: row.id,
            projectId: row.projectId,
            projectName:
                row.projectId != null ? projectNameById[row.projectId!] : null,
            activityType: ActivityType.fromValue(row.activityType),
            entityType: row.entityType,
            entityId: row.entityId,
            title: row.title,
            description: row.description,
            occurredAt: row.occurredAt,
          ),
        )
        .toList();
  }
}
