import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/app/app.dart';
import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/developer_log/data/datasources/developer_log_local_datasource.dart';
import 'package:dev_track/features/developer_log/data/repositories/developer_log_repository_impl.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/features/notes/data/datasources/note_local_datasource.dart';
import 'package:dev_track/features/notes/data/repositories/note_repository_impl.dart';
import 'package:dev_track/features/notes/domain/entities/note_entity.dart';
import 'package:dev_track/features/projects/data/datasources/project_local_datasource.dart';
import 'package:dev_track/features/projects/data/repositories/project_repository_impl.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('Notes repository supports CRUD, pinning, tags, and code snippets',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    const uuid = Uuid();
    const remote = NoOpRemoteSyncDataSource();

    final projectRepo = ProjectRepositoryImpl(
      localDataSource: ProjectLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final noteRepo = NoteRepositoryImpl(
      localDataSource: NoteLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'TalkTime Clock',
        description: 'Talking clock & watch face suite',
        iconName: 'smartphone',
        colorHex: '#2563EB',
        platform: ProjectPlatform.flutter,
        languages: ['Dart', 'Kotlin'],
        technologies: ['Riverpod', 'TTS'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
      ),
    );

    final noteId = await noteRepo.createNote(
      NoteInput(
        projectId: projectId,
        title: 'TTS Engine Initialization Snippet',
        content:
            '```dart\nfinal tts = FlutterTts();\nawait tts.speak("10:30 AM");\n```',
        category: NoteCategory.codeSnippets,
        tags: const ['tts', 'audio'],
        codeLanguage: 'dart',
        isPinned: false,
      ),
    );

    await noteRepo.togglePin(noteId);
    final fetched = await noteRepo.getNoteById(noteId);
    expect(fetched, isNotNull);
    expect(fetched!.isPinned, isTrue);
    expect(fetched.category, NoteCategory.codeSnippets);
    expect(fetched.tags, ['tts', 'audio']);

    await noteRepo.updateNote(
      noteId,
      NoteInput(
        projectId: projectId,
        title: 'TTS Engine & Background Queue',
        content: fetched.content,
        category: NoteCategory.codeSnippets,
        tags: const ['tts', 'audio', 'background'],
        codeLanguage: 'dart',
        isPinned: true,
      ),
      recordActivity: false,
    );

    final updated = await noteRepo.getNoteById(noteId);
    expect(updated!.title, 'TTS Engine & Background Queue');
    expect(updated.tags.length, 3);

    await noteRepo.deleteNote(noteId);
    final deleted = await noteRepo.getNoteById(noteId);
    expect(deleted, isNull);

    await db.close();
  });

  testWidgets('Project Notes tab and Activity Developer Journal render cleanly',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    const uuid = Uuid();
    const remote = NoOpRemoteSyncDataSource();

    final projectRepo = ProjectRepositoryImpl(
      localDataSource: ProjectLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final noteRepo = NoteRepositoryImpl(
      localDataSource: NoteLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final logRepo = DeveloperLogRepositoryImpl(
      localDataSource: DeveloperLogLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'Infinite Realms',
        description: '2D open-world survival adventure',
        iconName: 'gamepad',
        colorHex: '#059669',
        platform: ProjectPlatform.gameDevelopment,
        languages: ['Dart'],
        technologies: ['Flame'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
      ),
    );

    await noteRepo.createNote(
      NoteInput(
        projectId: projectId,
        title: 'Chunk Generation Seed Formula',
        content: 'Deterministic Perlin noise octaves for biomes.',
        category: NoteCategory.technical,
        tags: const ['worldgen'],
        isPinned: true,
      ),
    );

    await logRepo.createLog(
      DeveloperLogInput(
        projectId: projectId,
        logDate: DateTime.now(),
        workSummary: 'Implemented campfire night-light shader & hotbar slots',
        completedWork: 'Campfire light radius + 8 hotbar slots',
        problemsEncountered: 'Frame dip when rendering 20+ torches',
        pendingWork: 'Batch light sprites into single canvas layer',
        timeSpentMinutes: 150,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const DevTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open project and scroll Notes tab into view before tapping
    await tester.tap(find.text('Infinite Realms').first);
    await tester.pumpAndSettle();

    final notesTab = find.text('Notes (1)');
    await tester.ensureVisible(notesTab);
    await tester.pumpAndSettle();
    await tester.tap(notesTab);
    await tester.pumpAndSettle();
    expect(find.text('Chunk Generation Seed Formula'), findsOneWidget);

    // Navigate to Activity & Journal destination
    await tester.tap(find.byIcon(Icons.history_toggle_off_rounded));
    await tester.pumpAndSettle();

    expect(
      find.text('Implemented campfire night-light shader & hotbar slots'),
      findsOneWidget,
    );
    expect(find.text('Total Time: 2h 30m'), findsOneWidget);

    // Switch to Calendar View in Developer Journal
    await tester.tap(find.byTooltip('Calendar View'));
    await tester.pumpAndSettle();
    expect(find.text('Mon'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
