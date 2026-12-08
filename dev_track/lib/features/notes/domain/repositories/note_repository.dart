import 'package:dev_track/features/notes/domain/entities/note_entity.dart';

abstract class NoteRepository {
  Stream<List<NoteEntity>> watchProjectNotes(String projectId);
  Future<NoteEntity?> getNoteById(String noteId);
  Future<String> createNote(NoteInput input);
  Future<void> updateNote(
    String noteId,
    NoteInput input, {
    bool recordActivity = true,
  });
  Future<void> togglePin(String noteId);
  Future<void> addAttachments(String noteId, List<String> sourcePaths);
  Future<void> removeAttachment(String attachmentId);
  Future<void> deleteNote(String noteId);
}
