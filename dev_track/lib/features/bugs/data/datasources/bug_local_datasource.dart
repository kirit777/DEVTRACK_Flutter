import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

typedef BugLookupMap = Map<String, String>;

class BugLocalDataSource {
  BugLocalDataSource(this._db, this._uuid);

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<BugEntity>> watchProjectBugs(String projectId) {
    final query = _db.select(_db.bugs)
      ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.reportedAt)]);

    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <BugEntity>[];

      final featureMap = await _getFeatureMap(projectId);
      final releaseMap = await _getReleaseMap(projectId);

      final attachmentRows = await (_db.select(_db.attachments)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.entityType.equals('bug') &
                  t.isDeleted.equals(false),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

      final taskRows = await (_db.select(_db.tasks)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.isDeleted.equals(false) &
                  t.bugId.isNotNull(),
            ))
          .get();

      return rows.map((row) {
        final bugAttachments = attachmentRows
            .where((a) => a.entityId == row.id)
            .map(
              (a) => BugAttachmentItem(
                id: a.id,
                fileName: a.fileName,
                filePath: a.filePath,
                mimeType: a.mimeType,
                fileSizeBytes: a.fileSizeBytes,
                createdAt: a.createdAt,
              ),
            )
            .toList();

        final linkedTasksCount =
            taskRows.where((t) => t.bugId == row.id).length;

        return BugEntity(
          id: row.id,
          projectId: row.projectId,
          featureId: row.featureId,
          featureTitle:
              row.featureId != null ? featureMap[row.featureId!] : null,
          releaseId: row.releaseId,
          releaseVersion:
              row.releaseId != null ? releaseMap[row.releaseId!] : null,
          title: row.title,
          description: row.description,
          stepsToReproduce: row.stepsToReproduce,
          expectedResult: row.expectedResult,
          actualResult: row.actualResult,
          severity: BugSeverity.fromValue(row.severity),
          priority: BugPriority.fromValue(row.priority),
          status: BugStatus.fromValue(row.status),
          affectedVersion: row.affectedVersion,
          resolutionNotes: row.resolutionNotes,
          reportedAt: row.reportedAt,
          fixedAt: row.fixedAt,
          verifiedAt: row.verifiedAt,
          reopenedCount: row.reopenedCount,
          attachments: bugAttachments,
          linkedTasksCount: linkedTasksCount,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
          archivedAt: row.archivedAt,
        );
      }).toList();
    });
  }

  Stream<List<ActivityItemEntity>> watchBugHistory(String bugId) {
    final query = _db.select(_db.activityHistory)
      ..where(
        (t) =>
            t.entityType.equals('bug') &
            t.entityId.equals(bugId) &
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

  Future<String> createBug(BugInput input) async {
    final bugId = _uuid.v4();
    final now = DateTime.now();
    final reportedAt = input.reportedAt ?? now;
    final isFixedOrVerified = input.status.isResolved;
    final isVerified = input.status == BugStatus.verified;

    final persistedPaths = await _persistAttachments(
      bugId: bugId,
      sourcePaths: input.pendingAttachmentPaths,
    );

    await _db.transaction(() async {
      await _db.into(_db.bugs).insert(
            BugsCompanion.insert(
              id: bugId,
              projectId: input.projectId,
              featureId: Value(input.featureId),
              releaseId: Value(input.releaseId),
              title: input.title.trim(),
              description: Value(input.description.trim()),
              stepsToReproduce: Value(input.stepsToReproduce.trim()),
              expectedResult: Value(input.expectedResult.trim()),
              actualResult: Value(input.actualResult.trim()),
              severity: Value(input.severity.value),
              priority: Value(input.priority.value),
              status: Value(input.status.value),
              affectedVersion: Value(_trimOrNull(input.affectedVersion)),
              resolutionNotes: Value(_trimOrNull(input.resolutionNotes)),
              reportedAt: reportedAt,
              fixedAt: Value(isFixedOrVerified ? now : null),
              verifiedAt: Value(isVerified ? now : null),
              reopenedCount: Value(input.status == BugStatus.reopened ? 1 : 0),
              createdAt: now,
              updatedAt: now,
              archivedAt: Value(
                input.status == BugStatus.archived ? now : null,
              ),
            ),
          );

      for (final item in persistedPaths) {
        await _db.into(_db.attachments).insert(
              AttachmentsCompanion.insert(
                id: _uuid.v4(),
                projectId: input.projectId,
                entityType: 'bug',
                entityId: bugId,
                fileName: item.$1,
                filePath: item.$2,
                mimeType: Value(item.$3),
                fileSizeBytes: Value(item.$4),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      await _touchProject(input.projectId, now);

      await _insertActivity(
        projectId: input.projectId,
        type: isFixedOrVerified
            ? ActivityType.bugFixed
            : ActivityType.bugReported,
        entityId: bugId,
        title: isFixedOrVerified
            ? 'Reported & fixed bug "${input.title.trim()}"'
            : 'Reported bug "${input.title.trim()}"',
        description:
            'Severity: ${input.severity.label} • Priority: ${input.priority.label}',
        occurredAt: now,
      );
    });

    return bugId;
  }

  Future<void> updateBug(String bugId, BugInput input) async {
    final now = DateTime.now();

    final persistedPaths = await _persistAttachments(
      bugId: bugId,
      sourcePaths: input.pendingAttachmentPaths,
    );

    await _db.transaction(() async {
      final existing = await (_db.select(_db.bugs)
            ..where((t) => t.id.equals(bugId)))
          .getSingleOrNull();
      if (existing == null) return;

      final previousStatus = BugStatus.fromValue(existing.status);
      final nextStatus = input.status;

      DateTime? fixedAt = existing.fixedAt;
      DateTime? verifiedAt = existing.verifiedAt;
      DateTime? archivedAt = existing.archivedAt;
      int reopenedCount = existing.reopenedCount;
      ActivityType activityType = ActivityType.projectUpdated;
      String activityTitle = 'Updated bug "${input.title.trim()}"';
      String activityDesc =
          'Severity: ${input.severity.label} • Status: ${nextStatus.label}';

      if (!previousStatus.isResolved && nextStatus.isResolved) {
        fixedAt = now;
        activityType = ActivityType.bugFixed;
        activityTitle = 'Fixed bug "${input.title.trim()}"';
        final notes = _trimOrNull(input.resolutionNotes);
        if (notes != null) {
          activityDesc = 'Resolution: $notes';
        }
      }

      if (nextStatus == BugStatus.verified &&
          previousStatus != BugStatus.verified) {
        fixedAt ??= now;
        verifiedAt = now;
        activityType = ActivityType.bugFixed;
        activityTitle = 'Verified fix for "${input.title.trim()}"';
      }

      if (nextStatus == BugStatus.reopened &&
          previousStatus != BugStatus.reopened) {
        reopenedCount += 1;
        verifiedAt = null;
        activityType = ActivityType.bugReopened;
        activityTitle =
            'Reopened bug "${input.title.trim()}" (Reopen #$reopenedCount)';
      }

      if (nextStatus == BugStatus.archived) {
        archivedAt ??= now;
      } else {
        archivedAt = null;
      }

      await (_db.update(_db.bugs)..where((t) => t.id.equals(bugId))).write(
        BugsCompanion(
          projectId: Value(input.projectId),
          featureId: Value(input.featureId),
          releaseId: Value(input.releaseId),
          title: Value(input.title.trim()),
          description: Value(input.description.trim()),
          stepsToReproduce: Value(input.stepsToReproduce.trim()),
          expectedResult: Value(input.expectedResult.trim()),
          actualResult: Value(input.actualResult.trim()),
          severity: Value(input.severity.value),
          priority: Value(input.priority.value),
          status: Value(nextStatus.value),
          affectedVersion: Value(_trimOrNull(input.affectedVersion)),
          resolutionNotes: Value(_trimOrNull(input.resolutionNotes)),
          fixedAt: Value(fixedAt),
          verifiedAt: Value(verifiedAt),
          reopenedCount: Value(reopenedCount),
          archivedAt: Value(archivedAt),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      for (final item in persistedPaths) {
        await _db.into(_db.attachments).insert(
              AttachmentsCompanion.insert(
                id: _uuid.v4(),
                projectId: input.projectId,
                entityType: 'bug',
                entityId: bugId,
                fileName: item.$1,
                filePath: item.$2,
                mimeType: Value(item.$3),
                fileSizeBytes: Value(item.$4),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      await _touchProject(input.projectId, now);

      await _insertActivity(
        projectId: input.projectId,
        type: activityType,
        entityId: bugId,
        title: activityTitle,
        description: activityDesc,
        occurredAt: now,
      );
    });
  }

  Future<void> updateBugStatus(
    String bugId,
    BugStatus status, {
    String? resolutionNotes,
    String? reopenReason,
  }) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.bugs)
            ..where((t) => t.id.equals(bugId)))
          .getSingleOrNull();
      if (existing == null) return;

      final previousStatus = BugStatus.fromValue(existing.status);
      DateTime? fixedAt = existing.fixedAt;
      DateTime? verifiedAt = existing.verifiedAt;
      DateTime? archivedAt = existing.archivedAt;
      int reopenedCount = existing.reopenedCount;
      String? nextResolutionNotes =
          _trimOrNull(resolutionNotes) ?? existing.resolutionNotes;

      ActivityType activityType = ActivityType.projectUpdated;
      String title = 'Changed bug "${existing.title}" to ${status.label}';
      String description = 'Status updated from ${previousStatus.label} to ${status.label}.';

      if (status == BugStatus.fixed) {
        fixedAt = now;
        activityType = ActivityType.bugFixed;
        title = 'Fixed bug "${existing.title}"';
        if (nextResolutionNotes != null && nextResolutionNotes.isNotEmpty) {
          description = 'Resolution: $nextResolutionNotes';
        }
      } else if (status == BugStatus.verified) {
        fixedAt ??= now;
        verifiedAt = now;
        activityType = ActivityType.bugFixed;
        title = 'Verified bug fix "${existing.title}"';
        description = 'Fix verified and confirmed.';
      } else if (status == BugStatus.reopened) {
        reopenedCount += 1;
        verifiedAt = null;
        activityType = ActivityType.bugReopened;
        title = 'Reopened bug "${existing.title}" (#$reopenedCount)';
        final reason = _trimOrNull(reopenReason);
        description = reason != null
            ? 'Reason: $reason'
            : 'Reopened issue while preserving prior fix history.';
      } else if (status == BugStatus.archived) {
        archivedAt = now;
        title = 'Archived bug "${existing.title}"';
      } else if (previousStatus == BugStatus.archived) {
        archivedAt = null;
      }

      await (_db.update(_db.bugs)..where((t) => t.id.equals(bugId))).write(
        BugsCompanion(
          status: Value(status.value),
          resolutionNotes: Value(nextResolutionNotes),
          fixedAt: Value(fixedAt),
          verifiedAt: Value(verifiedAt),
          reopenedCount: Value(reopenedCount),
          archivedAt: Value(archivedAt),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: activityType,
        entityId: bugId,
        title: title,
        description: description,
        occurredAt: now,
      );
    });
  }

  Future<void> addAttachment(String bugId, String sourceFilePath) async {
    final now = DateTime.now();
    final persisted = await _persistAttachments(
      bugId: bugId,
      sourcePaths: [sourceFilePath],
    );
    if (persisted.isEmpty) return;

    await _db.transaction(() async {
      final bug = await (_db.select(_db.bugs)
            ..where((t) => t.id.equals(bugId)))
          .getSingleOrNull();
      if (bug == null) return;

      final item = persisted.first;
      await _db.into(_db.attachments).insert(
            AttachmentsCompanion.insert(
              id: _uuid.v4(),
              projectId: bug.projectId,
              entityType: 'bug',
              entityId: bugId,
              fileName: item.$1,
              filePath: item.$2,
              mimeType: Value(item.$3),
              fileSizeBytes: Value(item.$4),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _touchProject(bug.projectId, now);

      await _insertActivity(
        projectId: bug.projectId,
        type: ActivityType.projectUpdated,
        entityId: bugId,
        title: 'Attached screenshot "${item.$1}" to bug "${bug.title}"',
        description: 'Added screenshot attachment.',
        occurredAt: now,
      );
    });
  }

  Future<void> removeAttachment(String attachmentId) async {
    await (_db.delete(_db.attachments)..where((t) => t.id.equals(attachmentId)))
        .go();
  }

  Future<void> deleteBug(String bugId) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      final existing = await (_db.select(_db.bugs)
            ..where((t) => t.id.equals(bugId)))
          .getSingleOrNull();
      if (existing == null) return;

      // Unlink related tasks safely
      await (_db.update(_db.tasks)..where((t) => t.bugId.equals(bugId)))
          .write(const TasksCompanion(bugId: Value(null)));

      // Delete attachment records for this bug
      await (_db.delete(_db.attachments)
            ..where(
              (t) => t.entityType.equals('bug') & t.entityId.equals(bugId),
            ))
          .go();

      await (_db.delete(_db.bugs)..where((t) => t.id.equals(bugId))).go();

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: ActivityType.projectUpdated,
        entityId: bugId,
        title: 'Deleted bug "${existing.title}"',
        description: 'Removed bug record from project.',
        occurredAt: now,
      );
    });
  }

  Future<List<(String fileName, String filePath, String mimeType, int size)>>
      _persistAttachments({
    required String bugId,
    required List<String> sourcePaths,
  }) async {
    if (sourcePaths.isEmpty) return const [];

    Directory? targetDir;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      targetDir = Directory(p.join(docsDir.path, 'devtrack_attachments', 'bugs', bugId));
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
    } catch (_) {
      // Fallback when path_provider is unavailable in unit tests
      targetDir = null;
    }

    final saved = <(String, String, String, int)>[];
    for (final srcPath in sourcePaths) {
      final trimmed = srcPath.trim();
      if (trimmed.isEmpty) continue;
      final fileName = p.basename(trimmed);
      final ext = p.extension(fileName).toLowerCase();
      final mime = switch (ext) {
        '.png' => 'image/png',
        '.jpg' || '.jpeg' => 'image/jpeg',
        '.webp' => 'image/webp',
        '.gif' => 'image/gif',
        _ => 'application/octet-stream',
      };

      final sourceFile = File(trimmed);
      if (await sourceFile.exists() && targetDir != null) {
        final destPath = p.join(targetDir.path, '${_uuid.v4()}_$fileName');
        final copied = await sourceFile.copy(destPath);
        final length = await copied.length();
        saved.add((fileName, copied.path, mime, length));
      } else {
        final size = await sourceFile.exists() ? await sourceFile.length() : 0;
        saved.add((fileName, trimmed, mime, size));
      }
    }
    return saved;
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
            entityType: 'bug',
            entityId: entityId,
            title: title,
            description: Value(description),
            occurredAt: occurredAt,
            createdAt: occurredAt,
            updatedAt: occurredAt,
          ),
        );
  }

  Future<BugLookupMap> _getFeatureMap(String projectId) async {
    final rows = await (_db.select(_db.features)
          ..where((t) => t.projectId.equals(projectId)))
        .get();
    return {for (final f in rows) f.id: f.title};
  }

  Future<BugLookupMap> _getReleaseMap(String projectId) async {
    final rows = await (_db.select(_db.releases)
          ..where((t) => t.projectId.equals(projectId)))
        .get();
    return {for (final r in rows) r.id: r.versionNumber};
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
