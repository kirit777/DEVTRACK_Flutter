import 'package:flutter/foundation.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

@immutable
class NoteAttachmentItem {
  const NoteAttachmentItem({
    required this.id,
    required this.fileName,
    required this.filePath,
    this.mimeType,
    required this.fileSizeBytes,
    required this.createdAt,
  });

  final String id;
  final String fileName;
  final String filePath;
  final String? mimeType;
  final int fileSizeBytes;
  final DateTime createdAt;
}

@immutable
class NoteEntity {
  const NoteEntity({
    required this.id,
    required this.projectId,
    this.projectName,
    this.featureId,
    this.featureTitle,
    required this.title,
    required this.content,
    required this.category,
    required this.tags,
    this.codeLanguage,
    required this.isPinned,
    required this.attachments,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String? projectName;
  final String? featureId;
  final String? featureTitle;
  final String title;
  final String content;
  final NoteCategory category;
  final List<String> tags;
  final String? codeLanguage;
  final bool isPinned;
  final List<NoteAttachmentItem> attachments;
  final DateTime createdAt;
  final DateTime updatedAt;
}

@immutable
class NoteInput {
  const NoteInput({
    required this.projectId,
    required this.title,
    required this.content,
    required this.category,
    this.featureId,
    this.tags = const <String>[],
    this.codeLanguage,
    this.isPinned = false,
    this.pendingAttachmentPaths = const <String>[],
  });

  final String projectId;
  final String title;
  final String content;
  final NoteCategory category;
  final String? featureId;
  final List<String> tags;
  final String? codeLanguage;
  final bool isPinned;
  final List<String> pendingAttachmentPaths;
}
