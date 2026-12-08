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
import 'package:dev_track/features/calendar/data/repositories/calendar_repository.dart';
import 'package:dev_track/features/developer_log/data/datasources/developer_log_local_datasource.dart';
import 'package:dev_track/features/developer_log/data/repositories/developer_log_repository_impl.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/features/features/data/datasources/feature_local_datasource.dart';
import 'package:dev_track/features/features/data/repositories/feature_repository_impl.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/notes/data/datasources/note_local_datasource.dart';
import 'package:dev_track/features/notes/data/repositories/note_repository_impl.dart';
import 'package:dev_track/features/notes/domain/entities/note_entity.dart';
import 'package:dev_track/features/projects/data/datasources/project_local_datasource.dart';
import 'package:dev_track/features/projects/data/repositories/project_repository_impl.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/reports/data/repositories/reports_repository.dart';
import 'package:dev_track/features/reports/domain/entities/reports_entities.dart';
import 'package:dev_track/features/search/data/repositories/global_search_repository.dart';
import 'package:dev_track/features/search/domain/entities/search_result_entity.dart';
import 'package:dev_track/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:dev_track/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/services/notification_service.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
      'GlobalSearchRepository, CalendarRepository, and ReportsRepository compute real SQLite telemetry',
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
    final taskRepo = TaskRepositoryImpl(
      localDataSource: TaskLocalDataSource(db, uuid),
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

    final today = DateTime.now();
    final projectId = await projectRepo.createProject(
      ProjectInput(
        name: 'SakiRead',
        description: 'Developer publishing & resource hub',
        iconName: 'globe',
        colorHex: '#2563EB',
        platform: ProjectPlatform.web,
        languages: const ['TypeScript'],
        technologies: const ['Next.js'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.high,
        expectedCompletionDate: today.add(const Duration(days: 5)),
      ),
    );

    await featureRepo.createFeature(
      FeatureInput(
        projectId: projectId,
        title: 'Syntax Highlighting Pipeline',
        description: 'PrismJS static rendering',
        status: FeatureStatus.completed,
        priority: ProjectPriority.high,
        dueDate: today,
      ),
    );

    await bugRepo.createBug(
      BugInput(
        projectId: projectId,
        title: 'RSS feed XML escape bug',
        description: '',
        stepsToReproduce: '',
        expectedResult: '',
        actualResult: '',
        severity: BugSeverity.critical,
        priority: BugPriority.urgent,
        status: BugStatus.open,
      ),
    );

    await taskRepo.createTask(
      TaskInput(
        projectId: projectId,
        title: 'Audit Lighthouse accessibility score',
        description: '',
        status: TaskStatus.completed,
        priority: ProjectPriority.normal,
        dueDate: today,
      ),
    );

    await noteRepo.createNote(
      NoteInput(
        projectId: projectId,
        title: 'Edge Caching Headers',
        content: 'Cache-Control: s-maxage=3600',
        category: NoteCategory.technical,
        tags: const ['cdn'],
      ),
    );

    await logRepo.createLog(
      DeveloperLogInput(
        projectId: projectId,
        logDate: today,
        workSummary: 'Configured static MDX pipeline',
        completedWork: 'MDX compiler + RSS route',
        problemsEncountered: '',
        pendingWork: '',
        timeSpentMinutes: 120,
      ),
    );

    // 1. Global Search verification
    final searchRepo = GlobalSearchRepository(db);
    final rssResults = await searchRepo.search('RSS');
    expect(rssResults.length, 2); // Bug + DevLog
    final noteResults = await searchRepo.search(
      'Edge',
      category: SearchResultCategory.notes,
    );
    expect(noteResults.length, 1);

    // 2. Calendar verification
    final calendarRepo = CalendarRepository(db);
    final events = await calendarRepo.getAllCalendarEvents();
    expect(events.length, 4); // Project target + Feature + Task + DevLog

    // 3. Reports & Analytics verification
    final reportsRepo = ReportsRepository(db);
    final report = await reportsRepo.generateReport(
      projectId: projectId,
      dateRange: ReportDateRange.last30Days,
    );
    expect(report.projectAnalytics.totalProjects, 1);
    expect(report.featureAnalytics.completedFeatures, 1);
    expect(report.bugAnalytics.totalReportedBugs, 1);
    expect(report.bugAnalytics.bugsBySeverity[BugSeverity.critical], 1);
    expect(report.developmentAnalytics.totalLoggedMinutes, 120);
    expect(report.developmentAnalytics.timeSpentPerProject.length, 1);

    await db.close();
  });

  testWidgets('ReportsScreen, CalendarScreen, and GlobalSearchScreen render cleanly',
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

    await projectRepo.createProject(
      const ProjectInput(
        name: 'Biomi BioMaker',
        description: 'Bio data generator app',
        iconName: 'smartphone',
        colorHex: '#7C3AED',
        platform: ProjectPlatform.flutter,
        languages: ['Dart'],
        technologies: ['PDF'],
        status: ProjectStatus.inProgress,
        priority: ProjectPriority.normal,
      ),
    );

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

    // Open Global Search from Dashboard
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Global Workspace Search'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Biomi');
    await tester.pumpAndSettle();
    expect(find.text('Biomi BioMaker'), findsOneWidget);

    // Navigate back and open Calendar
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Schedule & Reminders'), findsOneWidget);
    expect(find.text('Deadline Reminders'), findsOneWidget);

    // Switch Calendar to Week view
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    // Navigate back and switch to Reports destination
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.insights_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Project Analytics'), findsOneWidget);
    expect(find.text('Feature Analytics'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  });
}
