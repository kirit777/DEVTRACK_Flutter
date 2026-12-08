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
import 'package:dev_track/features/bugs/data/datasources/bug_local_datasource.dart';
import 'package:dev_track/features/bugs/data/repositories/bug_repository_impl.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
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
      'Bug lifecycle calculates resolution time, preserves reopen history, and unlinks tasks safely',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    const uuid = Uuid();
    const remote = NoOpRemoteSyncDataSource();

    final projectRepo = ProjectRepositoryImpl(
      localDataSource: ProjectLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final bugRepo = BugRepositoryImpl(
      localDataSource: BugLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final taskRepo = TaskRepositoryImpl(
      localDataSource: TaskLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'DriveReady India',
        description: 'RTO Learner Licence test prep app',
        iconName: 'smartphone',
        colorHex: '#2563EB',
        platform: ProjectPlatform.flutter,
        languages: ['Dart'],
        technologies: ['Riverpod', 'Drift'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
      ),
    );

    final reportedTime = DateTime.now().subtract(const Duration(hours: 3));
    final bugId = await bugRepo.createBug(
      BugInput(
        projectId: projectId,
        title: 'Timer resets on screen rotation during mock RTO test',
        description: 'State not preserved across orientation change',
        stepsToReproduce: '1. Start mock test\n2. Rotate device to landscape',
        expectedResult: 'Countdown timer continues seamlessly',
        actualResult: 'Timer jumps back to 15:00',
        severity: BugSeverity.high,
        priority: BugPriority.urgent,
        status: BugStatus.open,
        affectedVersion: '1.0.2',
        reportedAt: reportedTime,
      ),
    );

    // Link a fix task to the bug
    final fixTaskId = await taskRepo.createTask(
      TaskInput(
        projectId: projectId,
        bugId: bugId,
        title: 'Move mock test timer state into Riverpod provider',
        description: '',
        status: TaskStatus.inProgress,
        priority: ProjectPriority.high,
      ),
    );

    // Mark bug as Fixed
    await bugRepo.updateBugStatus(
      bugId,
      BugStatus.fixed,
      resolutionNotes: 'Hoisted timer controller into StateNotifier.',
    );

    var bugs = await bugRepo.watchProjectBugs(projectId).first;
    expect(bugs.length, 1);
    expect(bugs.first.status, BugStatus.fixed);
    expect(bugs.first.fixedAt, isNotNull);
    expect(bugs.first.resolutionDuration, isNotNull);
    expect(bugs.first.resolutionDuration!.inHours >= 2, isTrue);

    // Verify fix
    await bugRepo.updateBugStatus(bugId, BugStatus.verified);
    bugs = await bugRepo.watchProjectBugs(projectId).first;
    expect(bugs.first.status, BugStatus.verified);
    expect(bugs.first.verifiedAt, isNotNull);

    // Reopen bug and verify history is preserved
    await bugRepo.updateBugStatus(
      bugId,
      BugStatus.reopened,
      reopenReason: 'Still occurs on split-screen resize',
    );
    bugs = await bugRepo.watchProjectBugs(projectId).first;
    expect(bugs.first.status, BugStatus.reopened);
    expect(bugs.first.reopenedCount, 1);
    expect(bugs.first.fixedAt, isNotNull);

    final history = await bugRepo.watchBugHistory(bugId).first;
    expect(history.length, 4); // Reported -> Fixed -> Verified -> Reopened

    // Delete bug and confirm linked task survives unlinked
    await bugRepo.deleteBug(bugId);
    final remainingTasks = await taskRepo.watchProjectTasks(projectId).first;
    expect(remainingTasks.length, 1);
    expect(remainingTasks.first.id, fixTaskId);
    expect(remainingTasks.first.bugId, isNull);

    await db.close();
  });

  testWidgets('ProjectDetailScreen Bugs tab renders stats, filters, and Date History view',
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
    final bugRepo = BugRepositoryImpl(
      localDataSource: BugLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'Wow Pose',
        description: 'Photography pose guide & camera overlay',
        iconName: 'smartphone',
        colorHex: '#059669',
        platform: ProjectPlatform.flutter,
        languages: ['Dart', 'Kotlin'],
        technologies: ['CameraX', 'Pexels API'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.normal,
      ),
    );

    await bugRepo.createBug(
      const BugInput(
        projectId: 'temp',
        title: 'Placeholder',
        description: '',
        stepsToReproduce: '',
        expectedResult: '',
        actualResult: '',
        severity: BugSeverity.low,
        priority: BugPriority.low,
        status: BugStatus.open,
      )._withProject(projectId),
    );

    final bugs = await bugRepo.watchProjectBugs(projectId).first;
    await bugRepo.updateBug(
      bugs.first.id,
      BugInput(
        projectId: projectId,
        title: 'Camera opacity slider lags on 4K preview',
        description: 'Frame drop when dragging slider rapidly',
        stepsToReproduce: 'Open live overlay and drag slider',
        expectedResult: '60fps smooth opacity change',
        actualResult: 'Stutters below 25fps',
        severity: BugSeverity.critical,
        priority: BugPriority.urgent,
        status: BugStatus.open,
        affectedVersion: '2.1.0',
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

    await tester.tap(find.text('Wow Pose').first);
    await tester.pumpAndSettle();

    // Open Bugs tab
    await tester.tap(find.text('Bugs (1)'));
    await tester.pumpAndSettle();

    expect(
      find.text('Camera opacity slider lags on 4K preview'),
      findsOneWidget,
    );
    expect(find.text('Avg Resolution'), findsOneWidget);

    // Switch to Date History view
    await tester.tap(find.byIcon(Icons.history_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Bugs Reported Today'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}

extension on BugInput {
  BugInput _withProject(String id) {
    return BugInput(
      projectId: id,
      title: title,
      description: description,
      stepsToReproduce: stepsToReproduce,
      expectedResult: expectedResult,
      actualResult: actualResult,
      severity: severity,
      priority: priority,
      status: status,
      featureId: featureId,
      releaseId: releaseId,
      affectedVersion: affectedVersion,
      resolutionNotes: resolutionNotes,
      reportedAt: reportedAt,
      pendingAttachmentPaths: pendingAttachmentPaths,
    );
  }
}
