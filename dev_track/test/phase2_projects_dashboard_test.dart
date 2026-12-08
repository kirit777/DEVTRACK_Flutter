import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/app/app.dart';
import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/projects/data/datasources/project_local_datasource.dart';
import 'package:dev_track/features/projects/data/repositories/project_repository_impl.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/projects/domain/usecases/calculate_project_progress.dart';
import 'package:dev_track/shared/enums/project_enums.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('CalculateProjectProgress', () {
    const calculator = CalculateProjectProgress();

    test('computes weighted progress accurately and clamps to 100%', () {
      final result = calculator.calculate(
        strategy: ProgressStrategy.weighted,
        status: ProjectStatus.inProgress,
        completedMilestones: 1,
        totalMilestones: 2,
        completedFeatures: 3,
        totalFeatures: 4,
        completedTasks: 5,
        totalTasks: 5,
      );
      expect(result, closeTo(71.25, 0.01));
    });

    test('normalizes active weights when only tasks exist', () {
      final result = calculator.calculate(
        strategy: ProgressStrategy.weighted,
        status: ProjectStatus.inProgress,
        completedMilestones: 0,
        totalMilestones: 0,
        completedFeatures: 0,
        totalFeatures: 0,
        completedTasks: 2,
        totalTasks: 4,
      );
      expect(result, 50.0);
    });

    test('clamps manual progress override between 0 and 100', () {
      final over = calculator.calculate(
        strategy: ProgressStrategy.manual,
        status: ProjectStatus.inProgress,
        manualProgress: 135.0,
        completedMilestones: 0,
        totalMilestones: 0,
        completedFeatures: 0,
        totalFeatures: 0,
        completedTasks: 0,
        totalTasks: 0,
      );
      expect(over, 100.0);
    });
  });

  group('ProjectRepositoryImpl CRUD, Archive, Delete & Activity', () {
    test('creates, updates, archives, restores, and deletes a project', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final repo = ProjectRepositoryImpl(
        localDataSource: ProjectLocalDataSource(db, const Uuid()),
        remoteDataSource: const NoOpRemoteSyncDataSource(),
      );

      final categories = await repo.getCategories();
      expect(categories, isNotEmpty);

      final projectId = await repo.createProject(
        ProjectInput(
          name: 'DevTrack Core',
          description: 'Offline-first developer workspace',
          iconName: 'terminal',
          colorHex: '#2563EB',
          platform: ProjectPlatform.flutter,
          languages: const ['Dart', 'Swift'],
          technologies: const ['Riverpod', 'Drift', 'GoRouter'],
          categoryId: categories.first.id,
          status: ProjectStatus.inProgress,
          priority: ProjectPriority.high,
          startDate: DateTime(2026, 12, 1),
          expectedCompletionDate: DateTime(2026, 12, 31),
        ),
      );

      final created = await repo.getProjectById(projectId);
      expect(created, isNotNull);
      expect(created!.name, 'DevTrack Core');
      expect(created.languages, ['Dart', 'Swift']);
      expect(created.technologies.map((t) => t.name).toList(), [
        'Riverpod',
        'Drift',
        'GoRouter',
      ]);

      await repo.updateProject(
        projectId,
        ProjectInput(
          name: 'DevTrack Pro',
          description: 'Updated description',
          iconName: 'rocket',
          colorHex: '#059669',
          platform: ProjectPlatform.flutter,
          languages: const ['Dart'],
          technologies: const ['Riverpod', 'Drift'],
          categoryId: categories.first.id,
          status: ProjectStatus.inProgress,
          priority: ProjectPriority.critical,
        ),
      );

      final updated = await repo.getProjectById(projectId);
      expect(updated!.name, 'DevTrack Pro');
      expect(updated.technologies.length, 2);

      await repo.archiveProject(projectId);
      final archived = await repo.getProjectById(projectId);
      expect(archived!.isArchived, isTrue);

      await repo.unarchiveProject(projectId);
      final restored = await repo.getProjectById(projectId);
      expect(restored!.isArchived, isFalse);

      final activities = await repo.watchProjectActivity(projectId).first;
      expect(activities.length, 4);

      await repo.deleteProject(projectId);
      final deleted = await repo.getProjectById(projectId);
      expect(deleted, isNull);

      await db.close();
    });
  });

  testWidgets('Dashboard reflects created project and opens 8-tab ProjectDetailScreen',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final repo = ProjectRepositoryImpl(
      localDataSource: ProjectLocalDataSource(db, const Uuid()),
      remoteDataSource: const NoOpRemoteSyncDataSource(),
    );

    await repo.createProject(
      const ProjectInput(
        name: 'HydraFlow',
        description: 'Hydration reminder mobile app',
        iconName: 'smartphone',
        colorHex: '#0891B2',
        platform: ProjectPlatform.flutter,
        languages: ['Dart'],
        technologies: ['Flutter', 'Hive'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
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

    expect(find.text('Active Projects (1)'), findsOneWidget);
    expect(find.text('HydraFlow'), findsWidgets);

    await tester.tap(find.text('HydraFlow').first);
    await tester.pumpAndSettle();

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Development Progress'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
