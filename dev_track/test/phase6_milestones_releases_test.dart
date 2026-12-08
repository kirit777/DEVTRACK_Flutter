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
import 'package:dev_track/features/features/data/datasources/feature_local_datasource.dart';
import 'package:dev_track/features/features/data/repositories/feature_repository_impl.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/milestones/data/datasources/milestone_local_datasource.dart';
import 'package:dev_track/features/milestones/data/repositories/milestone_repository_impl.dart';
import 'package:dev_track/features/milestones/domain/entities/milestone_entity.dart';
import 'package:dev_track/features/projects/data/datasources/project_local_datasource.dart';
import 'package:dev_track/features/projects/data/repositories/project_repository_impl.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/releases/data/datasources/release_local_datasource.dart';
import 'package:dev_track/features/releases/data/repositories/release_repository_impl.dart';
import 'package:dev_track/features/releases/domain/entities/release_entity.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
      'Milestones and Releases associate features/bugs and contribute to project progress',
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
    final bugRepo = BugRepositoryImpl(
      localDataSource: BugLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final milestoneRepo = MilestoneRepositoryImpl(
      localDataSource: MilestoneLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final releaseRepo = ReleaseRepositoryImpl(
      localDataSource: ReleaseLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'Snap Card',
        description: 'Business card OCR scanner & contact deduplicator',
        iconName: 'smartphone',
        colorHex: '#2563EB',
        platform: ProjectPlatform.flutter,
        languages: ['Dart'],
        technologies: ['ML Kit', 'Riverpod'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
        progressStrategy: ProgressStrategy.milestonesOnly,
      ),
    );

    final featureId = await featureRepo.createFeature(
      FeatureInput(
        projectId: projectId,
        title: 'Edge-detection Card Cropper',
        description: 'Perspective transform cropper',
        status: FeatureStatus.completed,
        priority: ProjectPriority.high,
      ),
    );

    final bugId = await bugRepo.createBug(
      BugInput(
        projectId: projectId,
        title: 'Duplicate phone normalization on +91 prefix',
        description: '',
        stepsToReproduce: '',
        expectedResult: '',
        actualResult: '',
        severity: BugSeverity.medium,
        priority: BugPriority.normal,
        status: BugStatus.fixed,
      ),
    );

    // Create 2 milestones (1 completed, 1 planned -> 50% milestonesOnly progress)
    final m1Id = await milestoneRepo.createMilestone(
      MilestoneInput(
        projectId: projectId,
        title: 'OCR & Cropper Ready',
        description: 'Core scan pipeline complete',
        status: MilestoneStatus.completed,
        priority: ProjectPriority.high,
        featureIds: [featureId],
      ),
    );

    await milestoneRepo.createMilestone(
      MilestoneInput(
        projectId: projectId,
        title: 'Beta Release',
        description: 'TestFlight & internal track',
        status: MilestoneStatus.planned,
        priority: ProjectPriority.normal,
      ),
    );

    final stats = await projectRepo.watchProjectById(projectId).first;
    expect(stats!.metrics.totalMilestones, 2);
    expect(stats.metrics.completedMilestones, 1);
    expect(stats.metrics.percentage, closeTo(50.0, 0.01));

    // Create Release v1.0.0 associating completed feature and fixed bug
    final releaseId = await releaseRepo.createRelease(
      ReleaseInput(
        projectId: projectId,
        versionNumber: '1.0.0',
        buildNumber: '10',
        title: 'Initial Public Release',
        status: ReleaseStatus.released,
        newFeatures: '- Edge-detection Card Cropper',
        bugFixes: '- Duplicate phone normalization on +91 prefix',
        improvements: '- Fast batch vCard export',
        breakingChanges: '',
        releaseNotes: 'Production v1.0.0 launch.',
        featureIds: [featureId],
        bugIds: [bugId],
      ),
    );

    final releases = await releaseRepo.watchProjectReleases(projectId).first;
    expect(releases.length, 1);
    expect(releases.first.formattedVersionLabel, 'v1.0.0 (10)');
    expect(releases.first.associatedFeatureTitles, [
      'Edge-detection Card Cropper',
    ]);
    expect(releases.first.associatedBugTitles, [
      'Duplicate phone normalization on +91 prefix',
    ]);

    // Delete milestone & release and verify feature/bug remain intact
    await milestoneRepo.deleteMilestone(m1Id);
    await releaseRepo.deleteRelease(releaseId);

    final featuresAfter = await featureRepo.watchProjectFeatures(projectId).first;
    expect(featuresAfter.length, 1);
    expect(featuresAfter.first.milestoneId, isNull);
    expect(featuresAfter.first.releaseId, isNull);

    await db.close();
  });

  testWidgets('ProjectDetailScreen Milestones and Releases tabs render cleanly',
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
    final milestoneRepo = MilestoneRepositoryImpl(
      localDataSource: MilestoneLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );
    final releaseRepo = ReleaseRepositoryImpl(
      localDataSource: ReleaseLocalDataSource(db, uuid),
      remoteDataSource: remote,
    );

    final projectId = await projectRepo.createProject(
      const ProjectInput(
        name: 'CalcVerse',
        description: 'Scientific & developer unit calculator',
        iconName: 'terminal',
        colorHex: '#0891B2',
        platform: ProjectPlatform.ios,
        languages: ['Swift'],
        technologies: ['SwiftUI'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.normal,
      ),
    );

    await milestoneRepo.createMilestone(
      MilestoneInput(
        projectId: projectId,
        title: 'Production Release',
        description: 'App Store submission',
        status: MilestoneStatus.inProgress,
        priority: ProjectPriority.high,
        targetDate: DateTime(2026, 12, 25),
      ),
    );

    await releaseRepo.createRelease(
      ReleaseInput(
        projectId: projectId,
        versionNumber: '1.1.0',
        buildNumber: '14',
        title: 'Hex & Bitwise Mode',
        status: ReleaseStatus.beta,
        newFeatures: '- Added 64-bit programmer calculator',
        bugFixes: '',
        improvements: '',
        breakingChanges: '',
        releaseNotes: 'TestFlight build 14.',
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

    await tester.tap(find.text('CalcVerse').first);
    await tester.pumpAndSettle();

    // Open Milestones tab
    final milestonesTab = find.text('Milestones (1)');
    await tester.ensureVisible(milestonesTab);
    await tester.pumpAndSettle();
    await tester.tap(milestonesTab);
    await tester.pumpAndSettle();
    expect(find.text('Production Release'), findsOneWidget);

    // Open Releases tab
    final releasesTab = find.text('Releases (1)');
    await tester.ensureVisible(releasesTab);
    await tester.pumpAndSettle();
    await tester.tap(releasesTab);
    await tester.pumpAndSettle();
    expect(find.text('Hex & Bitwise Mode'), findsOneWidget);
    expect(find.text('v1.1.0 (14)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
