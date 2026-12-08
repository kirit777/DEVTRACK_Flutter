import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

typedef TaskLookupMap = Map<String, String>;

class TaskLocalDataSource {
  TaskLocalDataSource(this._db, this._uuid);

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<TaskEntity>> watchProjectTasks(String projectId) {
    final query = _db.select(_db.tasks)
      ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);

    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <TaskEntity>[];

      final featureMap = await _getFeatureMap(projectId);
      final bugMap = await _getBugMap(projectId);
      final milestoneMap = await _getMilestoneMap(projectId);

      return rows
          .map(
            (row) => TaskEntity(
              id: row.id,
              projectId: row.projectId,
              featureId: row.featureId,
              featureTitle:
                  row.featureId != null ? featureMap[row.featureId!] : null,
              bugId: row.bugId,
              bugTitle: row.bugId != null ? bugMap[row.bugId!] : null,
              milestoneId: row.milestoneId,
              milestoneTitle:
                  row.milestoneId != null ? milestoneMap[row.milestoneId!] : null,
              title: row.title,
              description: row.description,
              status: TaskStatus.fromValue(row.status),
              priority: ProjectPriority.fromValue(row.priority),
              dueDate: row.dueDate,
              completedAt: row.completedAt,
              estimatedMinutes: row.estimatedMinutes,
              actualMinutes: row.actualMinutes,
              notes: row.notes,
              sortOrder: row.sortOrder,
              createdAt: row.createdAt,
              updatedAt: row.updatedAt,
            ),
          )
          .toList();
    });
  }

  Future<String> createTask(TaskInput input) async {
    final taskId = _uuid.v4();
    final now = DateTime.now();
    final isCompleted = input.status == TaskStatus.completed;

    await _db.transaction(() async {
      await _db.into(_db.tasks).insert(
            TasksCompanion.insert(
              id: taskId,
              projectId: input.projectId,
              featureId: Value(input.featureId),
              bugId: Value(input.bugId),
              milestoneId: Value(input.milestoneId),
              title: input.title.trim(),
              description: Value(input.description.trim()),
              status: Value(input.status.value),
              priority: Value(input.priority.value),
              dueDate: Value(input.dueDate),
              completedAt: Value(
                isCompleted ? (input.completedAt ?? now) : input.completedAt,
              ),
              estimatedMinutes: Value(input.estimatedMinutes),
              actualMinutes: Value(input.actualMinutes),
              notes: Value(_trimOrNull(input.notes)),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _touchProject(input.projectId, now);

      await _insertActivity(
        projectId: input.projectId,
        type: isCompleted
            ? ActivityType.taskCompleted
            : ActivityType.projectUpdated,
        entityId: taskId,
        title: isCompleted
            ? 'Completed task "${input.title.trim()}"'
            : 'Added task "${input.title.trim()}"',
        description:
            'Status: ${input.status.label} • Priority: ${input.priority.label}',
        occurredAt: now,
      );
    });

    return taskId;
  }

  Future<void> updateTask(String taskId, TaskInput input) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(taskId)))
          .getSingleOrNull();
      if (existing == null) return;

      final wasCompleted = existing.status == TaskStatus.completed.value;
      final isNowCompleted = input.status == TaskStatus.completed;
      final DateTime? resolvedCompletedAt = isNowCompleted
          ? (input.completedAt ?? existing.completedAt ?? now)
          : null;

      await (_db.update(_db.tasks)..where((t) => t.id.equals(taskId))).write(
        TasksCompanion(
          projectId: Value(input.projectId),
          featureId: Value(input.featureId),
          bugId: Value(input.bugId),
          milestoneId: Value(input.milestoneId),
          title: Value(input.title.trim()),
          description: Value(input.description.trim()),
          status: Value(input.status.value),
          priority: Value(input.priority.value),
          dueDate: Value(input.dueDate),
          completedAt: Value(resolvedCompletedAt),
          estimatedMinutes: Value(input.estimatedMinutes),
          actualMinutes: Value(input.actualMinutes),
          notes: Value(_trimOrNull(input.notes)),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _touchProject(input.projectId, now);

      final newlyCompleted = !wasCompleted && isNowCompleted;
      await _insertActivity(
        projectId: input.projectId,
        type: newlyCompleted
            ? ActivityType.taskCompleted
            : ActivityType.projectUpdated,
        entityId: taskId,
        title: newlyCompleted
            ? 'Completed task "${input.title.trim()}"'
            : 'Updated task "${input.title.trim()}"',
        description:
            'Status: ${input.status.label} • Priority: ${input.priority.label}',
        occurredAt: now,
      );
    });
  }

  Future<void> updateTaskStatus(String taskId, TaskStatus status) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(taskId)))
          .getSingleOrNull();
      if (existing == null) return;

      final isCompleted = status == TaskStatus.completed;
      await (_db.update(_db.tasks)..where((t) => t.id.equals(taskId))).write(
        TasksCompanion(
          status: Value(status.value),
          completedAt: Value(isCompleted ? (existing.completedAt ?? now) : null),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: isCompleted
            ? ActivityType.taskCompleted
            : ActivityType.projectUpdated,
        entityId: taskId,
        title: isCompleted
            ? 'Completed task "${existing.title}"'
            : 'Moved task "${existing.title}" to ${status.label}',
        description: 'Task status changed to ${status.label}.',
        occurredAt: now,
      );
    });
  }

  Future<void> deleteTask(String taskId) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(taskId)))
          .getSingleOrNull();
      if (existing == null) return;

      await (_db.delete(_db.tasks)..where((t) => t.id.equals(taskId))).go();

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: ActivityType.projectUpdated,
        entityId: taskId,
        title: 'Deleted task "${existing.title}"',
        description: 'Removed task from project.',
        occurredAt: now,
      );
    });
  }

  Future<void> _touchProject(String projectId, DateTime timestamp) async {
    await (_db.update(_db.projects)..where((t) => t.id.equals(projectId)))
        .write(
      ProjectsCompanion(
        updatedAt: Value(timestamp),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> _insertActivity({
    required String projectId,
    required ActivityType type,
    required String entityId,
    required String title,
    required String description,
    required DateTime occurredAt,
  }) async {
    await _db.into(_db.activityHistory).insert(
          ActivityHistoryCompanion.insert(
            id: _uuid.v4(),
            projectId: Value(projectId),
            activityType: type.value,
            entityType: 'task',
            entityId: entityId,
            title: title,
            description: Value(description),
            occurredAt: occurredAt,
            createdAt: occurredAt,
            updatedAt: occurredAt,
          ),
        );
  }

  Future<TaskLookupMap> _getFeatureMap(String projectId) async {
    final rows = await (_db.select(_db.features)
          ..where((t) => t.projectId.equals(projectId)))
        .get();
    return {for (final f in rows) f.id: f.title};
  }

  Future<TaskLookupMap> _getBugMap(String projectId) async {
    final rows = await (_db.select(_db.bugs)
          ..where((t) => t.projectId.equals(projectId)))
        .get();
    return {for (final b in rows) b.id: b.title};
  }

  Future<TaskLookupMap> _getMilestoneMap(String projectId) async {
    final rows = await (_db.select(_db.milestones)
          ..where((t) => t.projectId.equals(projectId)))
        .get();
    return {for (final m in rows) m.id: m.title};
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
