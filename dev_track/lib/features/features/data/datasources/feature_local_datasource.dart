import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

typedef FeatureStringMap = Map<String, String>;

class FeatureLocalDataSource {
  FeatureLocalDataSource(this._db, this._uuid);

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<FeatureEntity>> watchProjectFeatures(String projectId) {
    final query = _db.select(_db.features)
      ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);

    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <FeatureEntity>[];

      final releaseMap = await _getReleaseMap(projectId);
      final milestoneMap = await _getMilestoneMap(projectId);
      final taskRows = await (_db.select(_db.tasks)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.isDeleted.equals(false) &
                  t.featureId.isNotNull(),
            ))
          .get();
      final noteRows = await (_db.select(_db.notes)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.isDeleted.equals(false) &
                  t.featureId.isNotNull(),
            ))
          .get();

      return rows.map((row) {
        final linkedTasks =
            taskRows.where((t) => t.featureId == row.id).toList();
        final completedTasks = linkedTasks
            .where((t) => t.status == TaskStatus.completed.value)
            .length;
        final linkedNotes =
            noteRows.where((n) => n.featureId == row.id).length;

        return FeatureEntity(
          id: row.id,
          projectId: row.projectId,
          releaseId: row.releaseId,
          releaseVersion:
              row.releaseId != null ? releaseMap[row.releaseId!] : null,
          milestoneId: row.milestoneId,
          milestoneTitle:
              row.milestoneId != null ? milestoneMap[row.milestoneId!] : null,
          title: row.title,
          description: row.description,
          status: FeatureStatus.fromValue(row.status),
          priority: ProjectPriority.fromValue(row.priority),
          estimatedEffortHours: row.estimatedEffortHours,
          actualEffortHours: row.actualEffortHours,
          startDate: row.startDate,
          dueDate: row.dueDate,
          completedAt: row.completedAt,
          sortOrder: row.sortOrder,
          linkedTasksCount: linkedTasks.length,
          completedTasksCount: completedTasks,
          linkedNotesCount: linkedNotes,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
        );
      }).toList();
    });
  }

  Stream<List<ActivityItemEntity>> watchFeatureHistory(String featureId) {
    final query = _db.select(_db.activityHistory)
      ..where(
        (t) =>
            t.entityType.equals('feature') &
            t.entityId.equals(featureId) &
            t.isDeleted.equals(false),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => ActivityItemEntity(
                  id: row.id,
                  projectId: row.projectId,
                  activityType: ActivityType.fromValue(row.activityType),
                  entityType: row.entityType,
                  entityId: row.entityId,
                  title: row.title,
                  description: row.description,
                  occurredAt: row.occurredAt,
                ),
              )
              .toList(),
        );
  }

  Future<String> createFeature(FeatureInput input) async {
    final featureId = _uuid.v4();
    final now = DateTime.now();
    final isCompleted = input.status == FeatureStatus.completed;

    await _db.transaction(() async {
      await _db.into(_db.features).insert(
            FeaturesCompanion.insert(
              id: featureId,
              projectId: input.projectId,
              releaseId: Value(input.releaseId),
              milestoneId: Value(input.milestoneId),
              title: input.title.trim(),
              description: Value(input.description.trim()),
              status: Value(input.status.value),
              priority: Value(input.priority.value),
              estimatedEffortHours: Value(input.estimatedEffortHours),
              actualEffortHours: Value(input.actualEffortHours),
              startDate: Value(input.startDate),
              dueDate: Value(input.dueDate),
              completedAt: Value(
                isCompleted ? (input.completedAt ?? now) : input.completedAt,
              ),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _touchProject(input.projectId, now);

      await _insertActivity(
        projectId: input.projectId,
        type: isCompleted
            ? ActivityType.featureCompleted
            : ActivityType.featureAdded,
        entityId: featureId,
        title: isCompleted
            ? 'Completed feature "${input.title.trim()}"'
            : 'Added feature "${input.title.trim()}"',
        description:
            'Status: ${input.status.label} • Priority: ${input.priority.label}',
        occurredAt: now,
      );
    });

    return featureId;
  }

  Future<void> updateFeature(String featureId, FeatureInput input) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.features)
            ..where((t) => t.id.equals(featureId)))
          .getSingleOrNull();
      if (existing == null) return;

      final wasCompleted = existing.status == FeatureStatus.completed.value;
      final isNowCompleted = input.status == FeatureStatus.completed;
      final DateTime? resolvedCompletedAt = isNowCompleted
          ? (input.completedAt ?? existing.completedAt ?? now)
          : null;

      await (_db.update(_db.features)..where((t) => t.id.equals(featureId)))
          .write(
        FeaturesCompanion(
          releaseId: Value(input.releaseId),
          milestoneId: Value(input.milestoneId),
          title: Value(input.title.trim()),
          description: Value(input.description.trim()),
          status: Value(input.status.value),
          priority: Value(input.priority.value),
          estimatedEffortHours: Value(input.estimatedEffortHours),
          actualEffortHours: Value(input.actualEffortHours),
          startDate: Value(input.startDate),
          dueDate: Value(input.dueDate),
          completedAt: Value(resolvedCompletedAt),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _touchProject(existing.projectId, now);

      final newlyCompleted = !wasCompleted && isNowCompleted;
      await _insertActivity(
        projectId: existing.projectId,
        type: newlyCompleted
            ? ActivityType.featureCompleted
            : ActivityType.projectUpdated,
        entityId: featureId,
        title: newlyCompleted
            ? 'Completed feature "${input.title.trim()}"'
            : 'Updated feature "${input.title.trim()}"',
        description:
            'Status: ${input.status.label} • Priority: ${input.priority.label}',
        occurredAt: now,
      );
    });
  }

  Future<void> updateFeatureStatus(
    String featureId,
    FeatureStatus status,
  ) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.features)
            ..where((t) => t.id.equals(featureId)))
          .getSingleOrNull();
      if (existing == null) return;

      final isCompleted = status == FeatureStatus.completed;
      await (_db.update(_db.features)..where((t) => t.id.equals(featureId)))
          .write(
        FeaturesCompanion(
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
            ? ActivityType.featureCompleted
            : ActivityType.projectUpdated,
        entityId: featureId,
        title: isCompleted
            ? 'Completed feature "${existing.title}"'
            : 'Moved feature "${existing.title}" to ${status.label}',
        description: 'Feature status changed to ${status.label}.',
        occurredAt: now,
      );
    });
  }

  Future<void> deleteFeature(String featureId) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.features)
            ..where((t) => t.id.equals(featureId)))
          .getSingleOrNull();
      if (existing == null) return;

      // Safely unlink related tasks and notes before deletion
      await (_db.update(_db.tasks)
            ..where((t) => t.featureId.equals(featureId)))
          .write(const TasksCompanion(featureId: Value(null)));

      await (_db.update(_db.notes)
            ..where((t) => t.featureId.equals(featureId)))
          .write(const NotesCompanion(featureId: Value(null)));

      await (_db.delete(_db.features)..where((t) => t.id.equals(featureId)))
          .go();

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: ActivityType.projectUpdated,
        entityId: featureId,
        title: 'Deleted feature "${existing.title}"',
        description: 'Removed feature from project.',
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
            entityType: 'feature',
            entityId: entityId,
            title: title,
            description: Value(description),
            occurredAt: occurredAt,
            createdAt: occurredAt,
            updatedAt: occurredAt,
          ),
        );
  }

  Future<FeatureStringMap> _getReleaseMap(String projectId) async {
    final rows = await (_db.select(_db.releases)
          ..where((t) => t.projectId.equals(projectId)))
        .get();
    return {for (final r in rows) r.id: r.versionNumber};
  }

  Future<FeatureStringMap> _getMilestoneMap(String projectId) async {
    final rows = await (_db.select(_db.milestones)
          ..where((t) => t.projectId.equals(projectId)))
        .get();
    return {for (final m in rows) m.id: m.title};
  }
}
