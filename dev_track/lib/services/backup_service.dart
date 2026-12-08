import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

typedef JsonObject = Map<String, dynamic>;
typedef JsonObjectList = List<JsonObject>;
typedef BackupTablesMap = Map<String, JsonObjectList>;
typedef TableCountMap = Map<String, int>;
typedef AttachmentPathMap = Map<String, String>;

enum BackupRestoreMode {
  mergeSkipDuplicates(
    'Merge Safely (Keep Existing)',
    'Adds new records from the backup while preserving existing local records with matching IDs.',
  ),
  replaceWorkspace(
    'Replace Workspace',
    'Clears current local workspace records and restores the exact state from the backup file.',
  );

  const BackupRestoreMode(this.label, this.description);
  final String label;
  final String description;
}

@immutable
class BackupValidationResult {
  const BackupValidationResult({
    required this.isValid,
    this.errorMessage,
    this.exportedAt,
    this.schemaVersion,
    this.appVersion,
    this.tableCounts = const <String, int>{},
    this.payload,
    this.archiveBytes,
  });

  final bool isValid;
  final String? errorMessage;
  final DateTime? exportedAt;
  final int? schemaVersion;
  final String? appVersion;
  final TableCountMap tableCounts;
  final JsonObject? payload;
  final Uint8List? archiveBytes;

  int get totalRecords =>
      tableCounts.values.fold<int>(0, (sum, count) => sum + count);
}

@immutable
class BackupRestoreSummary {
  const BackupRestoreSummary({
    required this.insertedRecords,
    required this.skippedDuplicates,
    required this.restoredAttachments,
  });

  final int insertedRecords;
  final int skippedDuplicates;
  final int restoredAttachments;
}

@immutable
class WorkspaceStorageInfo {
  const WorkspaceStorageInfo({
    required this.databaseBytes,
    required this.attachmentsBytes,
    required this.attachmentFilesCount,
    required this.totalProjects,
    required this.totalFeatures,
    required this.totalBugs,
    required this.totalTasks,
    required this.totalNotes,
    required this.totalLogs,
    required this.totalMilestones,
    required this.totalReleases,
  });

  final int databaseBytes;
  final int attachmentsBytes;
  final int attachmentFilesCount;
  final int totalProjects;
  final int totalFeatures;
  final int totalBugs;
  final int totalTasks;
  final int totalNotes;
  final int totalLogs;
  final int totalMilestones;
  final int totalReleases;

  int get totalStorageBytes => databaseBytes + attachmentsBytes;

  int get totalWorkItems =>
      totalProjects +
      totalFeatures +
      totalBugs +
      totalTasks +
      totalNotes +
      totalLogs +
      totalMilestones +
      totalReleases;
}

class BackupService {
  BackupService(this._db, this._uuid);

  final AppDatabase _db;
  final Uuid _uuid;

  static const String backupFormatMagic = 'devtrack_workspace_backup_v1';
  static const String manifestFileName = 'devtrack_backup.json';

  Future<JsonObject> buildWorkspacePayload() async {
    final categories = await _db.select(_db.projectCategories).get();
    final projects = await _db.select(_db.projects).get();
    final technologies = await _db.select(_db.projectTechnologies).get();
    final features = await _db.select(_db.features).get();
    final bugs = await _db.select(_db.bugs).get();
    final tasks = await _db.select(_db.tasks).get();
    final notes = await _db.select(_db.notes).get();
    final milestones = await _db.select(_db.milestones).get();
    final logs = await _db.select(_db.developerLogs).get();
    final releases = await _db.select(_db.releases).get();
    final attachments = await _db.select(_db.attachments).get();
    final activities = await _db.select(_db.activityHistory).get();

    final BackupTablesMap tables = {
      'project_categories': categories.map((e) => e.toJson()).toList(),
      'projects': projects.map((e) => e.toJson()).toList(),
      'project_technologies': technologies.map((e) => e.toJson()).toList(),
      'features': features.map((e) => e.toJson()).toList(),
      'bugs': bugs.map((e) => e.toJson()).toList(),
      'tasks': tasks.map((e) => e.toJson()).toList(),
      'notes': notes.map((e) => e.toJson()).toList(),
      'milestones': milestones.map((e) => e.toJson()).toList(),
      'developer_logs': logs.map((e) => e.toJson()).toList(),
      'releases': releases.map((e) => e.toJson()).toList(),
      'attachments': attachments.map((e) => e.toJson()).toList(),
      'activity_history': activities.map((e) => e.toJson()).toList(),
    };

    return <String, dynamic>{
      'format': backupFormatMagic,
      'appName': AppConstants.appName,
      'appVersion': AppConstants.appVersion,
      'schemaVersion': AppConstants.databaseSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'counts': {
        for (final entry in tables.entries) entry.key: entry.value.length,
      },
      'tables': tables,
    };
  }

  Future<File> createFullBackupZip({Directory? outputDirectory}) async {
    final payload = await buildWorkspacePayload();
    final archive = Archive();

    final manifestBytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
    archive.addFile(
      ArchiveFile(manifestFileName, manifestBytes.length, manifestBytes),
    );

    final attachmentRows = await (_db.select(_db.attachments)
          ..where((t) => t.isDeleted.equals(false)))
        .get();
    for (final att in attachmentRows) {
      final file = File(att.filePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final entryName = 'attachments/${att.id}_${p.basename(att.fileName)}';
        archive.addFile(ArchiveFile(entryName, bytes.length, bytes));
      }
    }

    final zipBytes = ZipEncoder().encode(archive);
    if (zipBytes == null) {
      throw StateError('Failed to encode backup ZIP archive.');
    }

    final dir = outputDirectory ?? await _resolveExportsDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final outFile = File(p.join(dir.path, 'devtrack_backup_$stamp.zip'));
    await outFile.writeAsBytes(zipBytes, flush: true);
    return outFile;
  }

  Future<BackupValidationResult> validateBackupFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return const BackupValidationResult(
          isValid: false,
          errorMessage: 'Selected backup file does not exist.',
        );
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return const BackupValidationResult(
          isValid: false,
          errorMessage: 'Selected backup file is empty.',
        );
      }

      String manifestJson;
      Uint8List? archiveBytes;

      if (filePath.toLowerCase().endsWith('.json')) {
        manifestJson = utf8.decode(bytes);
      } else {
        archiveBytes = bytes;
        final decodedArchive = ZipDecoder().decodeBytes(bytes);
        final manifestEntry = decodedArchive.files
            .where((f) => f.isFile && f.name == manifestFileName)
            .firstOrNull;
        if (manifestEntry == null) {
          return const BackupValidationResult(
            isValid: false,
            errorMessage:
                'Invalid backup archive: missing devtrack_backup.json manifest.',
          );
        }
        manifestJson = utf8.decode(manifestEntry.content as List<int>);
      }

      final dynamic rawDecoded = jsonDecode(manifestJson);
      if (rawDecoded is! JsonObject) {
        return const BackupValidationResult(
          isValid: false,
          errorMessage: 'Backup manifest is not a valid JSON object.',
        );
      }

      if (rawDecoded['format'] != backupFormatMagic) {
        return const BackupValidationResult(
          isValid: false,
          errorMessage:
              'Unrecognized backup format. Please select a valid DevTrack backup file.',
        );
      }

      final schemaVersion = rawDecoded['schemaVersion'] as int? ?? 0;
      if (schemaVersion < 1 ||
          schemaVersion > AppConstants.databaseSchemaVersion) {
        return BackupValidationResult(
          isValid: false,
          errorMessage:
              'Incompatible backup schema version ($schemaVersion). Current app supports v${AppConstants.databaseSchemaVersion}.',
        );
      }

      final tables = rawDecoded['tables'];
      if (tables is! JsonObject || !tables.containsKey('projects')) {
        return const BackupValidationResult(
          isValid: false,
          errorMessage: 'Backup manifest is missing required workspace tables.',
        );
      }

      final TableCountMap counts = {};
      for (final entry in tables.entries) {
        if (entry.value is List) {
          counts[entry.key] = (entry.value as List).length;
        }
      }

      final exportedAtRaw = rawDecoded['exportedAt'] as String?;
      final exportedAt =
          exportedAtRaw != null ? DateTime.tryParse(exportedAtRaw) : null;

      return BackupValidationResult(
        isValid: true,
        exportedAt: exportedAt,
        schemaVersion: schemaVersion,
        appVersion: rawDecoded['appVersion'] as String?,
        tableCounts: counts,
        payload: rawDecoded,
        archiveBytes: archiveBytes,
      );
    } catch (error) {
      return BackupValidationResult(
        isValid: false,
        errorMessage: 'Backup validation failed: $error',
      );
    }
  }

  JsonObjectList _extractTableRows(JsonObject tables, String key) {
    final raw = tables[key];
    if (raw is! List) return const <JsonObject>[];
    return raw.whereType<JsonObject>().toList();
  }

  Future<BackupRestoreSummary> restoreBackup(
    BackupValidationResult validated, {
    required BackupRestoreMode mode,
    Directory? attachmentsRootDir,
  }) async {
    if (!validated.isValid || validated.payload == null) {
      throw ArgumentError('Cannot restore an unvalidated or invalid backup.');
    }

    final tables = validated.payload!['tables'] as JsonObject;

    final AttachmentPathMap extractedFilesByAttachmentId = {};
    if (validated.archiveBytes != null) {
      final decodedArchive = ZipDecoder().decodeBytes(validated.archiveBytes!);
      final rootDir =
          attachmentsRootDir ?? await _resolveAttachmentsDirectory();
      if (!await rootDir.exists()) {
        await rootDir.create(recursive: true);
      }

      for (final entry in decodedArchive.files) {
        if (!entry.isFile || !entry.name.startsWith('attachments/')) continue;
        final base = p.basename(entry.name);
        final sepIndex = base.indexOf('_');
        if (sepIndex <= 0) continue;
        final attId = base.substring(0, sepIndex);
        final destFile = File(p.join(rootDir.path, base));
        await destFile.writeAsBytes(entry.content as List<int>, flush: true);
        extractedFilesByAttachmentId[attId] = destFile.path;
      }
    }

    int inserted = 0;
    int skipped = 0;
    int restoredFiles = 0;

    await _db.transaction(() async {
      if (mode == BackupRestoreMode.replaceWorkspace) {
        await _db.delete(_db.activityHistory).go();
        await _db.delete(_db.attachments).go();
        await _db.delete(_db.developerLogs).go();
        await _db.delete(_db.notes).go();
        await _db.delete(_db.tasks).go();
        await _db.delete(_db.bugs).go();
        await _db.delete(_db.features).go();
        await _db.delete(_db.releases).go();
        await _db.delete(_db.milestones).go();
        await _db.delete(_db.projectTechnologies).go();
        await _db.delete(_db.projects).go();
        await _db.delete(_db.projectCategories).go();
      }

      // 1. Project Categories
      final existingCategoryIds = (await _db.select(_db.projectCategories).get())
          .map((e) => e.id)
          .toSet();
      for (final json in _extractTableRows(tables, 'project_categories')) {
        final item = ProjectCategory.fromJson(json);
        if (existingCategoryIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.projectCategories).insert(item);
        existingCategoryIds.add(item.id);
        inserted++;
      }

      // 2. Projects
      final existingProjectIds =
          (await _db.select(_db.projects).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'projects')) {
        var item = Project.fromJson(json);
        if (item.categoryId != null &&
            !existingCategoryIds.contains(item.categoryId)) {
          item = item.copyWith(categoryId: const Value(null));
        }
        if (existingProjectIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.projects).insert(item);
        existingProjectIds.add(item.id);
        inserted++;
      }

      // 3. Project Technologies
      final existingTechIds = (await _db.select(_db.projectTechnologies).get())
          .map((e) => e.id)
          .toSet();
      for (final json in _extractTableRows(tables, 'project_technologies')) {
        final item = ProjectTechnology.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (existingTechIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.projectTechnologies).insert(item);
        existingTechIds.add(item.id);
        inserted++;
      }

      // 4. Milestones
      final existingMilestoneIds =
          (await _db.select(_db.milestones).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'milestones')) {
        final item = Milestone.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (existingMilestoneIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.milestones).insert(item);
        existingMilestoneIds.add(item.id);
        inserted++;
      }

      // 5. Releases
      final existingReleaseIds =
          (await _db.select(_db.releases).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'releases')) {
        final item = Release.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (existingReleaseIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.releases).insert(item);
        existingReleaseIds.add(item.id);
        inserted++;
      }

      // 6. Features
      final existingFeatureIds =
          (await _db.select(_db.features).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'features')) {
        var item = Feature.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (item.milestoneId != null &&
            !existingMilestoneIds.contains(item.milestoneId)) {
          item = item.copyWith(milestoneId: const Value(null));
        }
        if (item.releaseId != null &&
            !existingReleaseIds.contains(item.releaseId)) {
          item = item.copyWith(releaseId: const Value(null));
        }
        if (existingFeatureIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.features).insert(item);
        existingFeatureIds.add(item.id);
        inserted++;
      }

      // 7. Bugs
      final existingBugIds =
          (await _db.select(_db.bugs).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'bugs')) {
        var item = Bug.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (item.featureId != null &&
            !existingFeatureIds.contains(item.featureId)) {
          item = item.copyWith(featureId: const Value(null));
        }
        if (item.releaseId != null &&
            !existingReleaseIds.contains(item.releaseId)) {
          item = item.copyWith(releaseId: const Value(null));
        }
        if (existingBugIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.bugs).insert(item);
        existingBugIds.add(item.id);
        inserted++;
      }

      // 8. Tasks
      final existingTaskIds =
          (await _db.select(_db.tasks).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'tasks')) {
        var item = Task.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (item.featureId != null &&
            !existingFeatureIds.contains(item.featureId)) {
          item = item.copyWith(featureId: const Value(null));
        }
        if (item.bugId != null && !existingBugIds.contains(item.bugId)) {
          item = item.copyWith(bugId: const Value(null));
        }
        if (item.milestoneId != null &&
            !existingMilestoneIds.contains(item.milestoneId)) {
          item = item.copyWith(milestoneId: const Value(null));
        }
        if (existingTaskIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.tasks).insert(item);
        existingTaskIds.add(item.id);
        inserted++;
      }

      // 9. Notes
      final existingNoteIds =
          (await _db.select(_db.notes).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'notes')) {
        var item = Note.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (item.featureId != null &&
            !existingFeatureIds.contains(item.featureId)) {
          item = item.copyWith(featureId: const Value(null));
        }
        if (existingNoteIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.notes).insert(item);
        existingNoteIds.add(item.id);
        inserted++;
      }

      // 10. Developer Logs
      final existingLogIds =
          (await _db.select(_db.developerLogs).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'developer_logs')) {
        final item = DeveloperLog.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (existingLogIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.developerLogs).insert(item);
        existingLogIds.add(item.id);
        inserted++;
      }

      // 11. Attachments
      final existingAttachmentIds =
          (await _db.select(_db.attachments).get()).map((e) => e.id).toSet();
      for (final json in _extractTableRows(tables, 'attachments')) {
        var item = Attachment.fromJson(json);
        if (!existingProjectIds.contains(item.projectId)) continue;
        if (existingAttachmentIds.contains(item.id)) {
          skipped++;
          continue;
        }
        final extractedPath = extractedFilesByAttachmentId[item.id];
        if (extractedPath != null) {
          item = item.copyWith(filePath: extractedPath);
          restoredFiles++;
        }
        await _db.into(_db.attachments).insert(item);
        existingAttachmentIds.add(item.id);
        inserted++;
      }

      // 12. Activity History
      final existingActivityIds = (await _db.select(_db.activityHistory).get())
          .map((e) => e.id)
          .toSet();
      for (final json in _extractTableRows(tables, 'activity_history')) {
        var item = ActivityHistoryData.fromJson(json);
        if (item.projectId != null &&
            !existingProjectIds.contains(item.projectId)) {
          item = item.copyWith(projectId: const Value(null));
        }
        if (existingActivityIds.contains(item.id)) {
          skipped++;
          continue;
        }
        await _db.into(_db.activityHistory).insert(item);
        existingActivityIds.add(item.id);
        inserted++;
      }

      final now = DateTime.now();
      await _db.into(_db.activityHistory).insert(
            ActivityHistoryCompanion.insert(
              id: _uuid.v4(),
              projectId: const Value(null),
              activityType: ActivityType.projectUpdated.value,
              entityType: 'backup',
              entityId: 'restore',
              title: 'Restored workspace backup (${mode.label})',
              description: Value(
                'Imported $inserted records ($skipped duplicates skipped).',
              ),
              occurredAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          );
    });

    return BackupRestoreSummary(
      insertedRecords: inserted,
      skippedDuplicates: skipped,
      restoredAttachments: restoredFiles,
    );
  }

  Future<WorkspaceStorageInfo> getStorageInfo({
    Directory? documentsDirectory,
  }) async {
    int dbBytes = 0;
    int attBytes = 0;
    int attCount = 0;

    try {
      final docsDir =
          documentsDirectory ?? await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(docsDir.path, AppConstants.databaseFileName));
      if (await dbFile.exists()) {
        dbBytes = await dbFile.length();
      }
      final walFile =
          File(p.join(docsDir.path, '${AppConstants.databaseFileName}-wal'));
      if (await walFile.exists()) {
        dbBytes += await walFile.length();
      }

      final attDir = Directory(p.join(docsDir.path, 'devtrack_attachments'));
      if (await attDir.exists()) {
        await for (final entity in attDir.list(recursive: true)) {
          if (entity is File) {
            attCount++;
            attBytes += await entity.length();
          }
        }
      }
    } catch (_) {
      // Safe fallback for in-memory test databases
    }

    final projectsCount = await _db.projects
        .count(where: (t) => t.isDeleted.equals(false))
        .getSingle();
    final featuresCount = await _db.features
        .count(where: (t) => t.isDeleted.equals(false))
        .getSingle();
    final bugsCount = await _db.bugs
        .count(where: (t) => t.isDeleted.equals(false))
        .getSingle();
    final tasksCount = await _db.tasks
        .count(where: (t) => t.isDeleted.equals(false))
        .getSingle();
    final notesCount = await _db.notes
        .count(where: (t) => t.isDeleted.equals(false))
        .getSingle();
    final logsCount = await _db.developerLogs
        .count(where: (t) => t.isDeleted.equals(false))
        .getSingle();
    final milestonesCount = await _db.milestones
        .count(where: (t) => t.isDeleted.equals(false))
        .getSingle();
    final releasesCount = await _db.releases
        .count(where: (t) => t.isDeleted.equals(false))
        .getSingle();

    return WorkspaceStorageInfo(
      databaseBytes: dbBytes,
      attachmentsBytes: attBytes,
      attachmentFilesCount: attCount,
      totalProjects: projectsCount,
      totalFeatures: featuresCount,
      totalBugs: bugsCount,
      totalTasks: tasksCount,
      totalNotes: notesCount,
      totalLogs: logsCount,
      totalMilestones: milestonesCount,
      totalReleases: releasesCount,
    );
  }

  Future<Directory> _resolveExportsDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'devtrack_exports'));
  }

  Future<Directory> _resolveAttachmentsDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'devtrack_attachments', 'restored'));
  }
}
