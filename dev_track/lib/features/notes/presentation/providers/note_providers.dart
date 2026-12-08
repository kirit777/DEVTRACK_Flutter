import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/notes/data/datasources/note_local_datasource.dart';
import 'package:dev_track/features/notes/data/repositories/note_repository_impl.dart';
import 'package:dev_track/features/notes/domain/entities/note_entity.dart';
import 'package:dev_track/features/notes/domain/repositories/note_repository.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

final noteLocalDataSourceProvider = Provider<NoteLocalDataSource>((ref) {
  return NoteLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(uuidProvider),
  );
});

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl(
    localDataSource: ref.watch(noteLocalDataSourceProvider),
    remoteDataSource: ref.watch(remoteSyncDataSourceProvider),
  );
});

final projectNotesStreamProvider =
    StreamProvider.family<List<NoteEntity>, String>((ref, projectId) {
  return ref.watch(noteRepositoryProvider).watchProjectNotes(projectId);
});

@immutable
class NoteFilterState {
  const NoteFilterState({
    this.searchQuery = '',
    this.category,
    this.pinnedOnly = false,
  });

  final String searchQuery;
  final NoteCategory? category;
  final bool pinnedOnly;

  NoteFilterState copyWith({
    String? searchQuery,
    NoteCategory? Function()? category,
    bool? pinnedOnly,
  }) {
    return NoteFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      category: category != null ? category() : this.category,
      pinnedOnly: pinnedOnly ?? this.pinnedOnly,
    );
  }
}

class NoteFilterNotifier extends StateNotifier<NoteFilterState> {
  NoteFilterNotifier() : super(const NoteFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setCategory(NoteCategory? category) {
    state = state.copyWith(category: () => category);
  }

  void setPinnedOnly(bool pinnedOnly) {
    state = state.copyWith(pinnedOnly: pinnedOnly);
  }

  void resetFilters() {
    state = const NoteFilterState();
  }
}

final noteFilterProvider =
    StateNotifierProvider.family<NoteFilterNotifier, NoteFilterState, String>(
        (ref, projectId) {
  return NoteFilterNotifier();
});

final filteredProjectNotesProvider =
    Provider.family<AsyncValue<List<NoteEntity>>, String>((ref, projectId) {
  final notesAsync = ref.watch(projectNotesStreamProvider(projectId));
  final filter = ref.watch(noteFilterProvider(projectId));

  return notesAsync.whenData((notes) {
    final q = filter.searchQuery.trim().toLowerCase();

    return notes.where((note) {
      if (filter.pinnedOnly && !note.isPinned) return false;
      if (filter.category != null && note.category != filter.category) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          note.title,
          note.content,
          note.category.label,
          note.codeLanguage ?? '',
          note.featureTitle ?? '',
          ...note.tags,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  });
});

class NoteActionsController {
  NoteActionsController(this._repo);

  final NoteRepository _repo;

  Future<String> createNote(NoteInput input) => _repo.createNote(input);
  Future<void> updateNote(
    String noteId,
    NoteInput input, {
    bool recordActivity = true,
  }) =>
      _repo.updateNote(noteId, input, recordActivity: recordActivity);
  Future<void> togglePin(String noteId) => _repo.togglePin(noteId);
  Future<void> addAttachments(String noteId, List<String> paths) =>
      _repo.addAttachments(noteId, paths);
  Future<void> removeAttachment(String attachmentId) =>
      _repo.removeAttachment(attachmentId);
  Future<void> deleteNote(String noteId) => _repo.deleteNote(noteId);
}

final noteActionsProvider = Provider<NoteActionsController>((ref) {
  return NoteActionsController(ref.watch(noteRepositoryProvider));
});
