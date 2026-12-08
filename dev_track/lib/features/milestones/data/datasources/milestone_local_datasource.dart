import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/milestones/domain/entities/milestone_entity.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class MilestoneLocalDataSource {
  MilestoneLocalDataSource(this._db, this._uuid);

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<MilestoneEntity>> watchProjectMilestones(String projectId) {
    final query = _db.select(_db.milestones)
      ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.targetDate),
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);

    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <MilestoneEntity>[];

      final featureRows = await (_db.select(_db.features)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.isDeleted.equals(false) &
                  t.milestoneId.isNotNull(),
            ))
          .get();

      final taskRows = await (_db.select(_db.tasks)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.isDeleted.equals(false) &
                  t.milestoneId.isNotNull(),
            ))
          .get();

      return rows.map((row) {
        final linkedFeatures =
            featureRows.where((f) => f.milestoneId == row.id).toList();
        final completedFeatures = linkedFeatures
            .where((f) => f.status == FeatureStatus.completed.value)
            .length;

        final linkedTasks =
            taskRows.where((t) => t.milestoneId == row.id).toList();
        final completedTasks = linkedTasks
            .where((t) => t.status == TaskStatus.completed.value)
            .length;

        return MilestoneEntity(
          id: row.id,
          projectId: row.projectId,
          title: row.title,
          description: row.description,
          targetDate: row.targetDate,
          completedAt: row.completedAt,
          status: MilestoneStatus.fromValue(row.status),
          priority: ProjectPriority.fromValue(row.priority),
          sortOrder: row.sortOrder,
          linkedFeatureIds: linkedFeatures.map((f) => f.id).toList(),
          linkedFeatureTitles: linkedFeatures.map((f) => f.title).toList(),
          completedFeaturesCount: completedFeatures,
          linkedTaskIds: linkedTasks.map((t) => t.id).toList(),
          linkedTaskTitles: linkedTasks.map((t) => t.title).toList(),
          completedTasksCount: completedTasks,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
        );
      }).toList();
    });
  }

  Future<String> createMilestone(MilestoneInput input) async {
    final milestoneId = _uuid.v4();
    final now = DateTime.now();
    final isCompleted = input.status == MilestoneStatus.completed;

    await _db.transaction(() async {
      await _db.into(_db.milestones).insert(
            MilestonesCompanion.insert(
              id: milestoneId,
              projectId: input.projectId,
              title: input.title.trim(),
              description: Value(input.description.trim()),
              targetDate: Value(input.targetDate),
              completedAt: Value(
                isCompleted ? (input.completedAt ?? now) : input.completedAt,
              ),
              status: Value(input.status.value),
              priority: Value(input.priority.value),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _syncAssociations(
        projectId: input.projectId,
        milestoneId: milestoneId,
        featureIds: input.featureIds,
        taskIds: input.taskIds,
      );

      await _touchProject(input.projectId, now);

      await _insertActivity(
        projectId: input.projectId,
        type: isCompleted
            ? ActivityType.milestoneCompleted
            : ActivityType.projectUpdated,
        entityId: milestoneId,
        title: isCompleted
            ? 'Completed milestone "${input.title.trim()}"'
            : 'Added milestone "${input.title.trim()}"',
        description:
            'Status: ${input.status.label} • Priority: ${input.priority.label}',
        occurredAt: now,
      );
    });

    return milestoneId;
  }

  Future<void> updateMilestone(String milestoneId, MilestoneInput input) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.milestones)
            ..where((t) => t.id.equals(milestoneId)))
          .getSingleOrNull();
      if (existing == null) return;

      final wasCompleted = existing.status == MilestoneStatus.completed.value;
      final isNowCompleted = input.status == MilestoneStatus.completed;
      final DateTime? resolvedCompletedAt = isNowCompleted
          ? (input.completedAt ?? existing.completedAt ?? now)
          : null;

      await (_db.update(_db.milestones)
            ..where((t) => t.id.equals(milestoneId)))
          .write(
        MilestonesCompanion(
          title: Value(input.title.trim()),
          description: Value(input.description.trim()),
          targetDate: Value(input.targetDate),
          completedAt: Value(resolvedCompletedAt),
          status: Value(input.status.value),
          priority: Value(input.priority.value),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _syncAssociations(
        projectId: existing.projectId,
        milestoneId: milestoneId,
        featureIds: input.featureIds,
        taskIds: input.taskIds,
      );

      await _touchProject(existing.projectId, now);

      final newlyCompleted = !wasCompleted && isNowCompleted;
      await _insertActivity(
        projectId: existing.projectId,
        type: newlyCompleted
            ? ActivityType.milestoneCompleted
            : ActivityType.projectUpdated,
        entityId: milestoneId,
        title: newlyCompleted
            ? 'Completed milestone "${input.title.trim()}"'
            : 'Updated milestone "${input.title.trim()}"',
        description:
            'Status: ${input.status.label} • Priority: ${input.priority.label}',
        occurredAt: now,
      );
    });
  }

  Future<void> updateMilestoneStatus(
    String milestoneId,
    MilestoneStatus status,
  ) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.milestones)
            ..where((t) => t.id.equals(milestoneId)))
          .getSingleOrNull();
      if (existing == null) return;

      final isCompleted = status == MilestoneStatus.completed;
      await (_db.update(_db.milestones)
            ..where((t) => t.id.equals(milestoneId)))
          .write(
        MilestonesCompanion(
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
            ? ActivityType.milestoneCompleted
            : ActivityType.projectUpdated,
        entityId: milestoneId,
        title: isCompleted
            ? 'Completed milestone "${existing.title}"'
            : 'Updated milestone "${existing.title}" to ${status.label}',
        description: 'Milestone status changed to ${status.label}.',
        occurredAt: now,
      );
    });
  }

  Future<void> deleteMilestone(String milestoneId) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.milestones)
            ..where((t) => t.id.equals(milestoneId)))
          .getSingleOrNull();
      if (existing == null) return;

      await (_db.update(_db.features)
            ..where((t) => t.milestoneId.equals(milestoneId)))
          .write(const FeaturesCompanion(milestoneId: Value(null)));

      await (_db.update(_db.tasks)
            ..where((t) => t.milestoneId.equals(milestoneId)))
          .write(const TasksCompanion(milestoneId: Value(null)));

      await (_db.delete(_db.milestones)..where((t) => t.id.equals(milestoneId)))
          .go();

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: ActivityType.projectUpdated,
        entityId: milestoneId,
        title: 'Deleted milestone "${existing.title}"',
        description: 'Removed milestone from project roadmap.',
        occurredAt: now,
      );
    });
  }

  Future<void> _syncAssociations({
    required String projectId,
    required String milestoneId,
    required List<String> featureIds,
    required List<String> taskIds,
  }) async {
    await (_db.update(_db.features)
          ..where((t) => t.milestoneId.equals(milestoneId)))
        .write(const FeaturesCompanion(milestoneId: Value(null)));

    if (featureIds.isNotEmpty) {
      await (_db.update(_db.features)
            ..where(
              (t) => t.projectId.equals(projectId) & t.id.isIn(featureIds),
            ))
          .write(FeaturesCompanion(milestoneId: Value(milestoneId)));
    }

    await (_db.update(_db.tasks)..where((t) => t.milestoneId.equals(milestoneId)))
        .write(const TasksCompanion(milestoneId: Value(null)));

    if (taskIds.isNotEmpty) {
      await (_db.update(_db.tasks)
            ..where(
              (t) => t.projectId.equals(projectId) & t.id.isIn(taskIds),
            ))
          .write(TasksCompanion(milestoneId: Value(milestoneId)));
    }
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
            entityType: 'milestone',
            entityId: entityId,
            title: title,
            description: Value(description),
            occurredAt: occurredAt,
            createdAt: occurredAt,
            updatedAt: occurredAt,
          ),
        );
  }
}
