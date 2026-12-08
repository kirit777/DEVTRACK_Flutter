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
import 'package:dev_track/features/features/data/datasources/feature_local_datasource.dart';
import 'package:dev_track/features/features/data/repositories/feature_repository_impl.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/projects/data/datasources/project_local_datasource.dart';
import 'package:dev_track/features/projects/data/repositories/project_repository_impl.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:dev_track/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
      'Features and Tasks update project progress automatically and unlink safely on delete',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    const uuid = Uuid();
    const remote = NoOpRemoteSyncDataSource();

    final projectRepo = ProjectRepositoryImpl(
      localDataSource: ProjectLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final featureRepo = FeatureRepositoryImpl(
      localDataSource: FeatureLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final taskRepo = TaskRepositoryImpl(
      localDataSource: TaskLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'Musix Player',
        description: 'Offline & streaming audio player',
        iconName: 'code',
        colorHex: '#2563EB',
        platform: ProjectPlatform.flutter,
        languages: ['Dart'],
        technologies: ['Riverpod', 'Drift'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
      ),
    );

    // Create 2 features (1 completed, 1 upcoming -> 50% feature completion)
    final feature1Id = await featureRepo.createFeature(
      const FeatureInput(
        projectId: 'placeholder',
        title: 'Ignored',
        description: '',
        status: FeatureStatus.upcoming,
        priority: ProjectPriority.low,
      )._withProject(projectId),
    );
    await featureRepo.updateFeature(
      feature1Id,
      FeatureInput(
        projectId: projectId,
        title: 'Synced Lyrics Engine',
        description: 'LRC parser & live scroll',
        status: FeatureStatus.completed,
        priority: ProjectPriority.high,
        estimatedEffortHours: 8,
      ),
    );

    final feature2Id = await featureRepo.createFeature(
      FeatureInput(
        projectId: projectId,
        title: 'DJ Mashup Mode',
        description: 'Dual deck crossfade',
        status: FeatureStatus.upcoming,
        priority: ProjectPriority.normal,
        estimatedEffortHours: 12,
      ),
    );

    // Create 2 tasks linked to feature2 (1 completed, 1 todo -> 50% task completion)
    final task1Id = await taskRepo.createTask(
      TaskInput(
        projectId: projectId,
        featureId: feature2Id,
        title: 'Implement crossfader audio curve',
        description: 'Equal power crossfade',
        status: TaskStatus.completed,
        priority: ProjectPriority.high,
        estimatedMinutes: 90,
        actualMinutes: 75,
      ),
    );

    final task2Id = await taskRepo.createTask(
      TaskInput(
        projectId: projectId,
        featureId: feature2Id,
        title: 'Build BPM sync toggle',
        description: '',
        status: TaskStatus.todo,
        priority: ProjectPriority.normal,
        dueDate: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );

    // Both features (50%) and tasks (50%) -> project progress = 50%
    final stats = await projectRepo.watchProjectById(projectId).first;
    expect(stats, isNotNull);
    expect(stats!.metrics.totalFeatures, 2);
    expect(stats.metrics.completedFeatures, 1);
    expect(stats.metrics.totalTasks, 2);
    expect(stats.metrics.remainingTasks, 1);
    expect(stats.metrics.percentage, closeTo(50.0, 0.01));

    // Verify overdue detection and linked task counts on feature2
    final features = await featureRepo.watchProjectFeatures(projectId).first;
    final f2 = features.firstWhere((f) => f.id == feature2Id);
    expect(f2.linkedTasksCount, 2);
    expect(f2.completedTasksCount, 1);

    final tasks = await taskRepo.watchProjectTasks(projectId).first;
    final t2 = tasks.firstWhere((t) => t.id == task2Id);
    expect(t2.isOverdue, isTrue);
    expect(t2.featureTitle, 'DJ Mashup Mode');

    // Delete feature2 and verify linked tasks survive with featureId unlinked
    await featureRepo.deleteFeature(feature2Id);
    final tasksAfterDelete = await taskRepo.watchProjectTasks(projectId).first;
    expect(tasksAfterDelete.length, 2);
    expect(
      tasksAfterDelete.firstWhere((t) => t.id == task1Id).featureId,
      isNull,
    );

    await db.close();
  });

  testWidgets('ProjectDetailScreen Features & Tasks tabs render and toggle Kanban',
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
    final featureRepo = FeatureRepositoryImpl(
      localDataSource: FeatureLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final taskRepo = TaskRepositoryImpl(
      localDataSource: TaskLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'PG Manager',
        description: 'Property & tenant management app',
        iconName: 'smartphone',
        colorHex: '#7C3AED',
        platform: ProjectPlatform.flutter,
        languages: ['Dart'],
        technologies: ['Riverpod', 'Hive'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
      ),
    );

    await featureRepo.createFeature(
      FeatureInput(
        projectId: projectId,
        title: '14-Language Localization',
        description: 'Support multi-language UI strings',
        status: FeatureStatus.inProgress,
        priority: ProjectPriority.high,
      ),
    );

    await taskRepo.createTask(
      TaskInput(
        projectId: projectId,
        title: 'Verify Gujarati translation keys',
        description: '',
        status: TaskStatus.todo,
        priority: ProjectPriority.normal,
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

    // Open project
    await tester.tap(find.text('PG Manager').first);
    await tester.pumpAndSettle();

    // Switch to Features tab
    await tester.tap(find.text('Features (1)'));
    await tester.pumpAndSettle();
    expect(find.text('14-Language Localization'), findsOneWidget);

    // Switch to Kanban view
    await tester.tap(find.byIcon(Icons.view_kanban_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('In Progress'), findsOneWidget);

    // Switch to Tasks tab
    await tester.tap(find.text('Tasks (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Verify Gujarati translation keys'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}

extension on FeatureInput {
  FeatureInput _withProject(String id) {
    return FeatureInput(
      projectId: id,
      title: title,
      description: description,
      status: status,
      priority: priority,
      releaseId: releaseId,
      milestoneId: milestoneId,
      estimatedEffortHours: estimatedEffortHours,
      actualEffortHours: actualEffortHours,
      startDate: startDate,
      dueDate: dueDate,
      completedAt: completedAt,
    );
  }
}
