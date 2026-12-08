import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/notes/domain/entities/note_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

typedef NoteLookupMap = Map<String, String>;

class NoteLocalDataSource {
  NoteLocalDataSource(this._db, this._uuid);

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<NoteEntity>> watchProjectNotes(String projectId) {
    final query = _db.select(_db.notes)
      ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.desc(t.isPinned),
        (t) => OrderingTerm.desc(t.updatedAt),
      ]);

    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <NoteEntity>[];

      final featureMap = await _getFeatureMap(projectId);
      final attachmentRows = await (_db.select(_db.attachments)
            ..where(
              (t) =>
                  t.projectId.equals(projectId) &
                  t.entityType.equals('note') &
                  t.isDeleted.equals(false),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

      return rows
          .map(
            (row) => _mapRow(
              row,
              featureTitle:
                  row.featureId != null ? featureMap[row.featureId!] : null,
              attachments: attachmentRows
                  .where((a) => a.entityId == row.id)
                  .map(
                    (a) => NoteAttachmentItem(
                      id: a.id,
                      fileName: a.fileName,
                      filePath: a.filePath,
                      mimeType: a.mimeType,
                      fileSizeBytes: a.fileSizeBytes,
                      createdAt: a.createdAt,
                    ),
                  )
                  .toList(),
            ),
          )
          .toList();
    });
  }

  Future<NoteEntity?> getNoteById(String noteId) async {
    final row = await (_db.select(_db.notes)
          ..where((t) => t.id.equals(noteId) & t.isDeleted.equals(false)))
        .getSingleOrNull();
    if (row == null) return null;

    final featureMap = await _getFeatureMap(row.projectId);
    final projectRow = await (_db.select(_db.projects)
          ..where((t) => t.id.equals(row.projectId)))
        .getSingleOrNull();

    final attachmentRows = await (_db.select(_db.attachments)
          ..where(
            (t) =>
                t.entityType.equals('note') &
                t.entityId.equals(noteId) &
                t.isDeleted.equals(false),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();

    return _mapRow(
      row,
      projectName: projectRow?.name,
      featureTitle: row.featureId != null ? featureMap[row.featureId!] : null,
      attachments: attachmentRows
          .map(
            (a) => NoteAttachmentItem(
              id: a.id,
              fileName: a.fileName,
              filePath: a.filePath,
              mimeType: a.mimeType,
              fileSizeBytes: a.fileSizeBytes,
              createdAt: a.createdAt,
            ),
          )
          .toList(),
    );
  }

  Future<String> createNote(NoteInput input) async {
    final noteId = _uuid.v4();
    final now = DateTime.now();
    final normalizedTags = _deduplicateStrings(input.tags);

    final persistedPaths = await _persistAttachments(
      noteId: noteId,
      sourcePaths: input.pendingAttachmentPaths,
    );

    await _db.transaction(() async {
      await _db.into(_db.notes).insert(
            NotesCompanion.insert(
              id: noteId,
              projectId: input.projectId,
              featureId: Value(input.featureId),
              title: input.title.trim(),
              content: Value(input.content),
              category: Value(input.category.value),
              tags: Value(jsonEncode(normalizedTags)),
              codeLanguage: Value(_trimOrNull(input.codeLanguage)),
              isPinned: Value(input.isPinned),
              createdAt: now,
              updatedAt: now,
            ),
          );

      for (final item in persistedPaths) {
        await _db.into(_db.attachments).insert(
              AttachmentsCompanion.insert(
                id: _uuid.v4(),
                projectId: input.projectId,
                entityType: 'note',
                entityId: noteId,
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
        type: ActivityType.noteAdded,
        entityId: noteId,
        title: 'Created ${input.category.label.toLowerCase()} "${input.title.trim()}"',
        description: normalizedTags.isNotEmpty
            ? 'Tags: ${normalizedTags.join(', ')}'
            : 'Category: ${input.category.label}',
        occurredAt: now,
      );
    });

    return noteId;
  }

  Future<void> updateNote(
    String noteId,
    NoteInput input, {
    bool recordActivity = true,
  }) async {
    final now = DateTime.now();
    final normalizedTags = _deduplicateStrings(input.tags);

    final persistedPaths = await _persistAttachments(
      noteId: noteId,
      sourcePaths: input.pendingAttachmentPaths,
    );

    await _db.transaction(() async {
      final existing = await (_db.select(_db.notes)
            ..where((t) => t.id.equals(noteId)))
          .getSingleOrNull();
      if (existing == null) return;

      await (_db.update(_db.notes)..where((t) => t.id.equals(noteId))).write(
        NotesCompanion(
          projectId: Value(input.projectId),
          featureId: Value(input.featureId),
          title: Value(input.title.trim()),
          content: Value(input.content),
          category: Value(input.category.value),
          tags: Value(jsonEncode(normalizedTags)),
          codeLanguage: Value(_trimOrNull(input.codeLanguage)),
          isPinned: Value(input.isPinned),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      for (final item in persistedPaths) {
        await _db.into(_db.attachments).insert(
              AttachmentsCompanion.insert(
                id: _uuid.v4(),
                projectId: input.projectId,
                entityType: 'note',
                entityId: noteId,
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

      if (recordActivity) {
        await _insertActivity(
          projectId: input.projectId,
          type: ActivityType.projectUpdated,
          entityId: noteId,
          title: 'Updated note "${input.title.trim()}"',
          description: 'Category: ${input.category.label}',
          occurredAt: now,
        );
      }
    });
  }

  Future<void> togglePin(String noteId) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.notes)
            ..where((t) => t.id.equals(noteId)))
          .getSingleOrNull();
      if (existing == null) return;

      final nextPinned = !existing.isPinned;
      await (_db.update(_db.notes)..where((t) => t.id.equals(noteId))).write(
        NotesCompanion(
          isPinned: Value(nextPinned),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _touchProject(existing.projectId, now);
    });
  }

  Future<void> addAttachments(String noteId, List<String> sourcePaths) async {
    if (sourcePaths.isEmpty) return;
    final now = DateTime.now();
    final persisted = await _persistAttachments(
      noteId: noteId,
      sourcePaths: sourcePaths,
    );
    if (persisted.isEmpty) return;

    await _db.transaction(() async {
      final existing = await (_db.select(_db.notes)
            ..where((t) => t.id.equals(noteId)))
          .getSingleOrNull();
      if (existing == null) return;

      for (final item in persisted) {
        await _db.into(_db.attachments).insert(
              AttachmentsCompanion.insert(
                id: _uuid.v4(),
                projectId: existing.projectId,
                entityType: 'note',
                entityId: noteId,
                fileName: item.$1,
                filePath: item.$2,
                mimeType: Value(item.$3),
                fileSizeBytes: Value(item.$4),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      await _touchProject(existing.projectId, now);
    });
  }

  Future<void> removeAttachment(String attachmentId) async {
    await (_db.delete(_db.attachments)..where((t) => t.id.equals(attachmentId)))
        .go();
  }

  Future<void> deleteNote(String noteId) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.notes)
            ..where((t) => t.id.equals(noteId)))
          .getSingleOrNull();
      if (existing == null) return;

      await (_db.delete(_db.attachments)
            ..where(
              (t) => t.entityType.equals('note') & t.entityId.equals(noteId),
            ))
          .go();

      await (_db.delete(_db.notes)..where((t) => t.id.equals(noteId))).go();

      await _touchProject(existing.projectId, now);

      await _insertActivity(
        projectId: existing.projectId,
        type: ActivityType.projectUpdated,
        entityId: noteId,
        title: 'Deleted note "${existing.title}"',
        description: 'Removed technical note from project.',
        occurredAt: now,
      );
    });
  }

  NoteEntity _mapRow(
    Note row, {
    String? projectName,
    String? featureTitle,
    required List<NoteAttachmentItem> attachments,
  }) {
    return NoteEntity(
      id: row.id,
      projectId: row.projectId,
      projectName: projectName,
      featureId: row.featureId,
      featureTitle: featureTitle,
      title: row.title,
      content: row.content,
      category: NoteCategory.fromValue(row.category),
      tags: _decodeStringList(row.tags),
      codeLanguage: row.codeLanguage,
      isPinned: row.isPinned,
      attachments: attachments,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Future<List<(String fileName, String filePath, String mimeType, int size)>>
      _persistAttachments({
    required String noteId,
    required List<String> sourcePaths,
  }) async {
    if (sourcePaths.isEmpty) return const [];

    Directory? targetDir;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      targetDir =
          Directory(p.join(docsDir.path, 'devtrack_attachments', 'notes', noteId));
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
    } catch (_) {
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
        '.pdf' => 'application/pdf',
        '.md' => 'text/markdown',
        '.json' => 'application/json',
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
            entityType: 'note',
            entityId: entityId,
            title: title,
            description: Value(description),
            occurredAt: occurredAt,
            createdAt: occurredAt,
            updatedAt: occurredAt,
          ),
        );
  }

  Future<NoteLookupMap> _getFeatureMap(String projectId) async {
    final rows = await (_db.select(_db.features)
          ..where((t) => t.projectId.equals(projectId)))
        .get();
    return {for (final f in rows) f.id: f.title};
  }

  List<String> _decodeStringList(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const <String>[];
  }

  List<String> _deduplicateStrings(List<String> values) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in values) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final key = trimmed.toLowerCase();
      if (seen.add(key)) {
        result.add(trimmed);
      }
    }
    return result;
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
