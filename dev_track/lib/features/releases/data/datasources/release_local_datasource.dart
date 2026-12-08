import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/releases/domain/entities/release_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ReleaseLocalDataSource {
  ReleaseLocalDataSource(this._db, this._uuid);

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<ReleaseEntity>> watchProjectReleases(String projectId) {
    final query = _db.select(_db.releases)
      ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.desc(t.releaseDate),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);

    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <ReleaseEntity>[];

      final featureRows = await (_db.select(_db.features)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.isDeleted.equals(false) &
                  t.releaseId.isNotNull(),
            ))
          .get();

      final bugRows = await (_db.select(_db.bugs)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.isDeleted.equals(false) &
                  t.releaseId.isNotNull(),
            ))
          .get();

      return rows.map((row) {
        final linkedFeatures =
            featureRows.where((f) => f.releaseId == row.id).toList();
        final linkedBugs = bugRows.where((b) => b.releaseId == row.id).toList();

        return ReleaseEntity(
          id: row.id,
          projectId: row.projectId,
          versionNumber: row.versionNumber,
          buildNumber: row.buildNumber,
          title: row.title,
          releaseDate: row.releaseDate,
          status: ReleaseStatus.fromValue(row.status),
          newFeatures: row.newFeatures,
          bugFixes: row.bugFixes,
          improvements: row.improvements,
          breakingChanges: row.breakingChanges,
          releaseNotes: row.releaseNotes,
          associatedFeatureIds: linkedFeatures.map((f) => f.id).toList(),
          associatedFeatureTitles: linkedFeatures.map((f) => f.title).toList(),
          associatedBugIds: linkedBugs.map((b) => b.id).toList(),
          associatedBugTitles: linkedBugs.map((b) => b.title).toList(),
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
        );
      }).toList();
    });
  }

  Future<String> createRelease(ReleaseInput input) async {
    final releaseId = _uuid.v4();
    final now = DateTime.now();
    final normalizedVersion = input.versionNumber.trim().replaceFirst('v', '');
    final effectiveReleaseDate = input.status == ReleaseStatus.released
        ? (input.releaseDate ?? now)
        : input.releaseDate;

    await _db.transaction(() async {
      await _db.into(_db.releases).insert(
            ReleasesCompanion.insert(
              id: releaseId,
              projectId: input.projectId,
              versionNumber: normalizedVersion,
              buildNumber: Value(_trimOrNull(input.buildNumber)),
              title: input.title.trim(),
              releaseDate: Value(effectiveReleaseDate),
              status: Value(input.status.value),
              newFeatures: Value(input.newFeatures.trim()),
              bugFixes: Value(input.bugFixes.trim()),
              improvements: Value(input.improvements.trim()),
              breakingChanges: Value(input.breakingChanges.trim()),
              releaseNotes: Value(input.releaseNotes.trim()),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _syncAssociations(
        projectId: input.projectId,
        releaseId: releaseId,
        featureIds: input.featureIds,
        bugIds: input.bugIds,
      );

      await _touchProject(input.projectId, now);

      await _insertActivity(
        projectId: input.projectId,
        type: ActivityType.releaseCreated,
        entityId: releaseId,
        title: 'Created release v$normalizedVersion (${input.title.trim()})',
        description: 'Status: ${input.status.label}',
        occurredAt: now,
      );
    });

    return releaseId;
  }

  Future<void> updateRelease(String releaseId, ReleaseInput input) async {
    final now = DateTime.now();
    final normalizedVersion = input.versionNumber.trim().replaceFirst('v', '');

    await _db.transaction(() async {
      final existing = await (_db.select(_db.releases)
            ..where((t) => t.id.equals(releaseId)))
          .getSingleOrNull();
      if (existing == null) return;

      final effectiveReleaseDate = input.status == ReleaseStatus.released
          ? (input.releaseDate ?? existing.releaseDate ?? now)
          : input.releaseDate;

      await (_db.update(_db.releases)..where((t) => t.id.equals(releaseId)))
          .write(
        ReleasesCompanion(
          versionNumber: Value(normalizedVersion),
          buildNumber: Value(_trimOrNull(input.buildNumber)),
          title: Value(input.title.trim()),
          releaseDate: Value(effectiveReleaseDate),
          status: Value(input.status.value),
          newFeatures: Value(input.newFeatures.trim()),
          bugFixes: Value(input.bugFixes.trim()),
          improvements: Value(input.improvements.trim()),
          breakingChanges: Value(input.breakingChanges.trim()),
          releaseNotes: Value(input.releaseNotes.trim()),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _syncAssociations(
        projectId: existing.projectId,
        releaseId: releaseId,
        featureIds: input.featureIds,
        bugIds: input.bugIds,
      );

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: ActivityType.projectUpdated,
        entityId: releaseId,
        title: 'Updated release v$normalizedVersion',
        description:
            'Title: ${input.title.trim()} • Status: ${input.status.label}',
        occurredAt: now,
      );
    });
  }

  Future<void> updateReleaseStatus(
    String releaseId,
    ReleaseStatus status,
  ) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.releases)
            ..where((t) => t.id.equals(releaseId)))
          .getSingleOrNull();
      if (existing == null) return;

      await (_db.update(_db.releases)..where((t) => t.id.equals(releaseId)))
          .write(
        ReleasesCompanion(
          status: Value(status.value),
          releaseDate: Value(
            status == ReleaseStatus.released
                ? (existing.releaseDate ?? now)
                : existing.releaseDate,
          ),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: status == ReleaseStatus.released
            ? ActivityType.releaseCreated
            : ActivityType.projectUpdated,
        entityId: releaseId,
        title: status == ReleaseStatus.released
            ? 'Published release v${existing.versionNumber}'
            : 'Updated release v${existing.versionNumber} to ${status.label}',
        description: existing.title,
        occurredAt: now,
      );
    });
  }

  Future<void> deleteRelease(String releaseId) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.releases)
            ..where((t) => t.id.equals(releaseId)))
          .getSingleOrNull();
      if (existing == null) return;

      await (_db.update(_db.features)
            ..where((t) => t.releaseId.equals(releaseId)))
          .write(const FeaturesCompanion(releaseId: Value(null)));

      await (_db.update(_db.bugs)..where((t) => t.releaseId.equals(releaseId)))
          .write(const BugsCompanion(releaseId: Value(null)));

      await (_db.delete(_db.releases)..where((t) => t.id.equals(releaseId)))
          .go();

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: ActivityType.projectUpdated,
        entityId: releaseId,
        title: 'Deleted release v${existing.versionNumber}',
        description: 'Removed release record from project.',
        occurredAt: now,
      );
    });
  }

  Future<void> _syncAssociations({
    required String projectId,
    required String releaseId,
    required List<String> featureIds,
    required List<String> bugIds,
  }) async {
    await (_db.update(_db.features)
          ..where((t) => t.releaseId.equals(releaseId)))
        .write(const FeaturesCompanion(releaseId: Value(null)));

    if (featureIds.isNotEmpty) {
      await (_db.update(_db.features)
            ..where(
              (t) => t.projectId.equals(projectId) & t.id.isIn(featureIds),
            ))
          .write(FeaturesCompanion(releaseId: Value(releaseId)));
    }

    await (_db.update(_db.bugs)..where((t) => t.releaseId.equals(releaseId)))
        .write(const BugsCompanion(releaseId: Value(null)));

    if (bugIds.isNotEmpty) {
      await (_db.update(_db.bugs)
            ..where((t) => t.projectId.equals(projectId) & t.id.isIn(bugIds)))
          .write(BugsCompanion(releaseId: Value(releaseId)));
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
            entityType: 'release',
            entityId: entityId,
            title: title,
            description: Value(description),
            occurredAt: occurredAt,
            createdAt: occurredAt,
            updatedAt: occurredAt,
          ),
        );
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
