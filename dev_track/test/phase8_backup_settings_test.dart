import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/app/app.dart';
import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/bugs/data/datasources/bug_local_datasource.dart';
import 'package:dev_track/features/bugs/data/repositories/bug_repository_impl.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/features/features/data/datasources/feature_local_datasource.dart';
import 'package:dev_track/features/features/data/repositories/feature_repository_impl.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/projects/data/datasources/project_local_datasource.dart';
import 'package:dev_track/features/projects/data/repositories/project_repository_impl.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/reports/data/repositories/reports_repository.dart';
import 'package:dev_track/services/backup_service.dart';
import 'package:dev_track/services/export_service.dart';
import 'package:dev_track/services/notification_service.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
      'BackupService creates validated ZIP backups and restores safely via Merge and Replace',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('devtrack_p8_test_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final sourceDb = AppDatabase.forTesting(NativeDatabase.memory());
    const uuid = Uuid();
    const remote = NoOpRemoteSyncDataSource();

    final projectRepo = ProjectRepositoryImpl(
      localDataSource: ProjectLocalDataSource(sourceDb, uuid),
      remoteDataSource: remote,
    );
    final featureRepo = FeatureRepositoryImpl(
      localDataSource: FeatureLocalDataSource(sourceDb, uuid),
      remoteDataSource: remote,
    );
    final bugRepo = BugRepositoryImpl(
      localDataSource: BugLocalDataSource(sourceDb, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'Maizu Sudoku',
        description: 'Minimalist logic puzzle mobile app',
        iconName: 'gamepad',
        colorHex: '#2563EB',
        platform: ProjectPlatform.ios,
        languages: ['Swift'],
        technologies: ['SwiftUI'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
      ),
    );

    await featureRepo.createFeature(
      FeatureInput(
        projectId: projectId,
        title: 'Daily Challenge Seed Generator',
        description: 'Deterministic puzzle board generator',
        status: FeatureStatus.completed,
        priority: ProjectPriority.high,
      ),
    );

    await bugRepo.createBug(
      BugInput(
        projectId: projectId,
        title: 'Pencil mark highlight contrast in dark mode',
        description: '',
        stepsToReproduce: '',
        expectedResult: '',
        actualResult: '',
        severity: BugSeverity.low,
        priority: BugPriority.normal,
        status: BugStatus.open,
      ),
    );

    final sourceBackupService = BackupService(sourceDb, uuid);
    final zipFile =
        await sourceBackupService.createFullBackupZip(outputDirectory: tempDir);
    expect(await zipFile.exists(), isTrue);

    // Reject corrupted/non-DevTrack file
    final badFile = File(p.join(tempDir.path, 'corrupt.json'));
    await badFile.writeAsString('{"hello": "world"}');
    final badValidation =
        await sourceBackupService.validateBackupFile(badFile.path);
    expect(badValidation.isValid, isFalse);

    // Restore into a second clean database
    final targetDb = AppDatabase.forTesting(NativeDatabase.memory());
    final targetBackupService = BackupService(targetDb, uuid);
    final validation = await targetBackupService.validateBackupFile(zipFile.path);
    expect(validation.isValid, isTrue);
    expect(validation.tableCounts['projects'], 1);

    final firstRestore = await targetBackupService.restoreBackup(
      validation,
      mode: BackupRestoreMode.mergeSkipDuplicates,
      attachmentsRootDir: Directory(p.join(tempDir.path, 'restored_att')),
    );
    expect(firstRestore.insertedRecords > 0, isTrue);

    // Re-running Merge should skip duplicate IDs without overwriting
    final duplicateMerge = await targetBackupService.restoreBackup(
      validation,
      mode: BackupRestoreMode.mergeSkipDuplicates,
      attachmentsRootDir: Directory(p.join(tempDir.path, 'restored_att')),
    );
    expect(duplicateMerge.insertedRecords, 0);
    expect(duplicateMerge.skippedDuplicates > 0, isTrue);

    // Replace mode clears and restores cleanly
    final replaceSummary = await targetBackupService.restoreBackup(
      validation,
      mode: BackupRestoreMode.replaceWorkspace,
      attachmentsRootDir: Directory(p.join(tempDir.path, 'restored_att')),
    );
    expect(replaceSummary.insertedRecords > 0, isTrue);

    // Test CSV, JSON & PDF exports
    final targetProjectRepo = ProjectRepositoryImpl(
      localDataSource: ProjectLocalDataSource(targetDb, uuid),
      remoteDataSource: remote,
    );
    final exportService = ExportService(
      database: targetDb,
      backupService: targetBackupService,
      projectRepository: targetProjectRepo,
      reportsRepository: ReportsRepository(targetDb),
    );

    final csvFile = await exportService.exportProjectsCsv(
      outputDirectory: tempDir,
    );
    expect(await csvFile.exists(), isTrue);
    expect(await csvFile.readAsString(), contains('Maizu Sudoku'));

    final projectJsonFile = await exportService.exportProjectJson(
      projectId,
      outputDirectory: tempDir,
    );
    expect(await projectJsonFile.exists(), isTrue);

    final pdfBytes = await exportService.generateWorkspaceReportPdf();
    expect(pdfBytes.isNotEmpty, isTrue);

    await sourceDb.close();
    await targetDb.close();
  });

  testWidgets('SettingsScreen updates theme & preferences and opens Backup Manager',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(
            NotificationService(enablePlatformCalls: false),
          ),
        ],
        child: const DevTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Settings destination
    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);

    // Switch Theme Mode to Light
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(prefs.getString('devtrack_theme_mode'), 'light');

    // Scroll Settings ListView down to Data Management section and open Backup Manager
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();

    final openManagerBtn = find.ancestor(
      of: find.text('Open Manager'),
      matching: find.byType(AppButton),
    );
    await tester.ensureVisible(openManagerBtn);
    await tester.pumpAndSettle();
    await tester.tap(openManagerBtn, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Backup, Restore & Export'), findsOneWidget);
    expect(find.text('Create Full Backup (.zip)'), findsOneWidget);
    expect(find.text('Restore From Backup'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
