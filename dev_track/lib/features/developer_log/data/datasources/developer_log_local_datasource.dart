import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

typedef ProjectInfoMap = Map<String, (String name, String colorHex)>;
typedef ProjectNameLookup = Map<String, String>;

class DeveloperLogLocalDataSource {
  DeveloperLogLocalDataSource(this._db, this._uuid);

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<DeveloperLogEntity>> watchAllLogs() {
    final query = _db.select(_db.developerLogs)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.desc(t.logDate),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);

    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <DeveloperLogEntity>[];
      final projectMap = await _getProjectInfoMap();

      return rows.map((row) {
        final info = projectMap[row.projectId];
        return DeveloperLogEntity(
          id: row.id,
          projectId: row.projectId,
          projectName: info?.$1 ?? 'Project',
          projectColorHex: info?.$2 ?? '#2563EB',
          logDate: row.logDate,
          workSummary: row.workSummary,
          completedWork: row.completedWork,
          problemsEncountered: row.problemsEncountered,
          pendingWork: row.pendingWork,
          timeSpentMinutes: row.timeSpentMinutes,
          additionalNotes: row.additionalNotes,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
        );
      }).toList();
    });
  }

  Stream<List<ActivityItemEntity>> watchGlobalActivity({int limit = 100}) {
    final query = _db.select(_db.activityHistory)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
      ..limit(limit);

    return query.watch().asyncMap((rows) async {
      final projectNames = await _getProjectNameMap();
      return rows
          .map(
            (row) => ActivityItemEntity(
              id: row.id,
              projectId: row.projectId,
              projectName:
                  row.projectId != null ? projectNames[row.projectId!] : null,
              activityType: ActivityType.fromValue(row.activityType),
              entityType: row.entityType,
              entityId: row.entityId,
              title: row.title,
              description: row.description,
              occurredAt: row.occurredAt,
            ),
          )
          .toList();
    });
  }

  Future<String> createLog(DeveloperLogInput input) async {
    final logId = _uuid.v4();
    final now = DateTime.now();

    await _db.transaction(() async {
      await _db.into(_db.developerLogs).insert(
            DeveloperLogsCompanion.insert(
              id: logId,
              projectId: input.projectId,
              logDate: input.logDate,
              workSummary: input.workSummary.trim(),
              completedWork: Value(input.completedWork.trim()),
              problemsEncountered: Value(input.problemsEncountered.trim()),
              pendingWork: Value(input.pendingWork.trim()),
              timeSpentMinutes: Value(input.timeSpentMinutes),
              additionalNotes: Value(_trimOrNull(input.additionalNotes)),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _touchProject(input.projectId, now);

      await _insertActivity(
        projectId: input.projectId,
        type: ActivityType.logAdded,
        entityId: logId,
        title: 'Logged ${AppFormatUtils.formatDurationMinutes(input.timeSpentMinutes)} of work',
        description: input.workSummary.trim(),
        occurredAt: now,
      );
    });

    return logId;
  }

  Future<void> updateLog(String logId, DeveloperLogInput input) async {
    final now = DateTime.now();

    await _db.transaction(() async {
      await (_db.update(_db.developerLogs)..where((t) => t.id.equals(logId)))
          .write(
        DeveloperLogsCompanion(
          projectId: Value(input.projectId),
          logDate: Value(input.logDate),
          workSummary: Value(input.workSummary.trim()),
          completedWork: Value(input.completedWork.trim()),
          problemsEncountered: Value(input.problemsEncountered.trim()),
          pendingWork: Value(input.pendingWork.trim()),
          timeSpentMinutes: Value(input.timeSpentMinutes),
          additionalNotes: Value(_trimOrNull(input.additionalNotes)),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _touchProject(input.projectId, now);

      await _insertActivity(
        projectId: input.projectId,
        type: ActivityType.projectUpdated,
        entityId: logId,
        title: 'Updated developer log',
        description: input.workSummary.trim(),
        occurredAt: now,
      );
    });
  }

  Future<void> deleteLog(String logId) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.developerLogs)
            ..where((t) => t.id.equals(logId)))
          .getSingleOrNull();
      if (existing == null) return;

      await (_db.delete(_db.developerLogs)..where((t) => t.id.equals(logId)))
          .go();

      await _touchProject(existing.projectId, now);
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
            entityType: 'developer_log',
            entityId: entityId,
            title: title,
            description: Value(description),
            occurredAt: occurredAt,
            createdAt: occurredAt,
            updatedAt: occurredAt,
          ),
        );
  }

  Future<ProjectInfoMap> _getProjectInfoMap() async {
    final rows = await _db.select(_db.projects).get();
    return {for (final p in rows) p.id: (p.name, p.colorHex)};
  }

  Future<ProjectNameLookup> _getProjectNameMap() async {
    final rows = await _db.select(_db.projects).get();
    return {for (final p in rows) p.id: p.name};
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
