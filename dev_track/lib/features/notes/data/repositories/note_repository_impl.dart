import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/notes/data/datasources/note_local_datasource.dart';
import 'package:dev_track/features/notes/domain/entities/note_entity.dart';
import 'package:dev_track/features/notes/domain/repositories/note_repository.dart';

class NoteRepositoryImpl implements NoteRepository {
  NoteRepositoryImpl({
    required NoteLocalDataSource localDataSource,
    required RemoteSyncDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final NoteLocalDataSource _localDataSource;
  final RemoteSyncDataSource _remoteDataSource;

  @override
  Stream<List<NoteEntity>> watchProjectNotes(String projectId) {
    return _localDataSource.watchProjectNotes(projectId);
  }

  @override
  Future<NoteEntity?> getNoteById(String noteId) {
    return _localDataSource.getNoteById(noteId);
  }

  @override
  Future<String> createNote(NoteInput input) async {
    final id = await _localDataSource.createNote(input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
    return id;
  }

  @override
  Future<void> updateNote(
    String noteId,
    NoteInput input, {
    bool recordActivity = true,
  }) async {
    await _localDataSource.updateNote(
      noteId,
      input,
      recordActivity: recordActivity,
    );
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> togglePin(String noteId) async {
    await _localDataSource.togglePin(noteId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> addAttachments(String noteId, List<String> sourcePaths) async {
    await _localDataSource.addAttachments(noteId, sourcePaths);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> removeAttachment(String attachmentId) async {
    await _localDataSource.removeAttachment(attachmentId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> deleteNote(String noteId) async {
    await _localDataSource.deleteNote(noteId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }
}
