import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/projects/domain/usecases/calculate_project_progress.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

typedef CategoryNameMap = Map<String, String>;

class ProjectLocalDataSource {
  ProjectLocalDataSource(
    this._db,
    this._uuid, {
    CalculateProjectProgress progressCalculator = const CalculateProjectProgress(),
  }) : _progressCalculator = progressCalculator;

  final AppDatabase _db;
  final Uuid _uuid;
  final CalculateProjectProgress _progressCalculator;

  Stream<List<ProjectWithStats>> watchAllProjects({bool includeArchived = true}) {
    final query = _db.select(_db.projects)
      ..where((t) {
        final notDeleted = t.isDeleted.equals(false);
        if (includeArchived) return notDeleted;
        return notDeleted & t.status.isNotValue(ProjectStatus.archived.value);
      })
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);

    return query.watch().asyncMap((rows) async {
      final categories = await _getCategoryMap();
      final results = <ProjectWithStats>[];
      for (final row in rows) {
        results.add(await _hydrateProjectWithStats(row, categories));
      }
      return results;
    });
  }

  Stream<ProjectWithStats?> watchProjectById(String projectId) {
    final query = _db.select(_db.projects)
      ..where((t) => t.id.equals(projectId) & t.isDeleted.equals(false));

    return query.watchSingleOrNull().asyncMap((row) async {
      if (row == null) return null;
      final categories = await _getCategoryMap();
      return _hydrateProjectWithStats(row, categories);
    });
  }

  Future<ProjectEntity?> getProjectById(String projectId) async {
    final row = await (_db.select(_db.projects)
          ..where((t) => t.id.equals(projectId) & t.isDeleted.equals(false)))
        .getSingleOrNull();
    if (row == null) return null;
    final categories = await _getCategoryMap();
    final hydrated = await _hydrateProjectWithStats(row, categories);
    return hydrated.project;
  }

  Future<List<ProjectCategoryEntity>> getCategories() async {
    final rows = await (_db.select(_db.projectCategories)
          ..where((t) => t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();

    return rows
        .map(
          (row) => ProjectCategoryEntity(
            id: row.id,
            name: row.name,
            slug: row.slug,
            iconName: row.iconName,
            colorHex: row.colorHex,
            sortOrder: row.sortOrder,
          ),
        )
        .toList();
  }

  Stream<List<ActivityItemEntity>> watchProjectActivity(
    String projectId, {
    int limit = 50,
  }) {
    final query = _db.select(_db.activityHistory)
      ..where((t) => t.projectId.equals(projectId) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
      ..limit(limit);

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => ActivityItemEntity(
                  id: row.id,
                  projectId: row.projectId,
                  activityType: ActivityType.fromValue(row.activityType),
                  entityType: row.entityType,
                  entityId: row.entityId,
                  title: row.title,
                  description: row.description,
                  occurredAt: row.occurredAt,
                ),
              )
              .toList(),
        );
  }

  Future<String> createProject(ProjectInput input) async {
    final projectId = _uuid.v4();
    final now = DateTime.now();

    final normalizedLanguages = _deduplicateStrings(input.languages);
    final normalizedTechs = _deduplicateStrings(input.technologies);

    final actualCompletion = input.status == ProjectStatus.completed
        ? (input.actualCompletionDate ?? now)
        : input.actualCompletionDate;

    await _db.transaction(() async {
      await _db.into(_db.projects).insert(
            ProjectsCompanion.insert(
              id: projectId,
              categoryId: Value(input.categoryId),
              name: input.name.trim(),
              description: Value(input.description.trim()),
              iconName: Value(input.iconName),
              colorHex: Value(input.colorHex),
              platform: Value(input.platform.value),
              languages: Value(jsonEncode(normalizedLanguages)),
              status: Value(input.status.value),
              priority: Value(input.priority.value),
              startDate: Value(input.startDate),
              expectedCompletionDate: Value(input.expectedCompletionDate),
              actualCompletionDate: Value(actualCompletion),
              githubUrl: Value(_trimOrNull(input.githubUrl)),
              liveUrl: Value(_trimOrNull(input.liveUrl)),
              clientName: Value(_trimOrNull(input.clientName)),
              additionalInfo: Value(_trimOrNull(input.additionalInfo)),
              progressStrategy: Value(input.progressStrategy.value),
              manualProgress: Value(input.manualProgress),
              milestoneWeight: Value(input.milestoneWeight),
              featureWeight: Value(input.featureWeight),
              taskWeight: Value(input.taskWeight),
              createdAt: now,
              updatedAt: now,
              archivedAt: Value(
                input.status == ProjectStatus.archived ? now : null,
              ),
            ),
          );

      for (final techName in normalizedTechs) {
        await _db.into(_db.projectTechnologies).insert(
              ProjectTechnologiesCompanion.insert(
                id: _uuid.v4(),
                projectId: projectId,
                name: techName,
                isCustom: const Value(true),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      await _insertActivity(
        projectId: projectId,
        type: ActivityType.projectCreated,
        entityType: 'project',
        entityId: projectId,
        title: 'Created project "${input.name.trim()}"',
        description:
            'Platform: ${input.platform.label} • Status: ${input.status.label}',
        occurredAt: now,
      );
    });

    return projectId;
  }

  Future<void> updateProject(String projectId, ProjectInput input) async {
    final now = DateTime.now();
    final normalizedLanguages = _deduplicateStrings(input.languages);
    final normalizedTechs = _deduplicateStrings(input.technologies);

    final actualCompletion = input.status == ProjectStatus.completed
        ? (input.actualCompletionDate ?? now)
        : input.actualCompletionDate;

    await _db.transaction(() async {
      await (_db.update(_db.projects)..where((t) => t.id.equals(projectId)))
          .write(
        ProjectsCompanion(
          categoryId: Value(input.categoryId),
          name: Value(input.name.trim()),
          description: Value(input.description.trim()),
          iconName: Value(input.iconName),
          colorHex: Value(input.colorHex),
          platform: Value(input.platform.value),
          languages: Value(jsonEncode(normalizedLanguages)),
          status: Value(input.status.value),
          priority: Value(input.priority.value),
          startDate: Value(input.startDate),
          expectedCompletionDate: Value(input.expectedCompletionDate),
          actualCompletionDate: Value(actualCompletion),
          githubUrl: Value(_trimOrNull(input.githubUrl)),
          liveUrl: Value(_trimOrNull(input.liveUrl)),
          clientName: Value(_trimOrNull(input.clientName)),
          additionalInfo: Value(_trimOrNull(input.additionalInfo)),
          progressStrategy: Value(input.progressStrategy.value),
          manualProgress: Value(input.manualProgress),
          milestoneWeight: Value(input.milestoneWeight),
          featureWeight: Value(input.featureWeight),
          taskWeight: Value(input.taskWeight),
          updatedAt: Value(now),
          archivedAt: Value(
            input.status == ProjectStatus.archived ? now : null,
          ),
          syncStatus: const Value('pending'),
        ),
      );

      await (_db.delete(_db.projectTechnologies)
            ..where((t) => t.projectId.equals(projectId)))
          .go();

      for (final techName in normalizedTechs) {
        await _db.into(_db.projectTechnologies).insert(
              ProjectTechnologiesCompanion.insert(
                id: _uuid.v4(),
                projectId: projectId,
                name: techName,
                isCustom: const Value(true),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      await _insertActivity(
        projectId: projectId,
        type: ActivityType.projectUpdated,
        entityType: 'project',
        entityId: projectId,
        title: 'Updated project "${input.name.trim()}"',
        description:
            'Status: ${input.status.label} • Priority: ${input.priority.label}',
        occurredAt: now,
      );
    });
  }

  Future<void> archiveProject(String projectId) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final project = await (_db.select(_db.projects)
            ..where((t) => t.id.equals(projectId)))
          .getSingleOrNull();
      if (project == null) return;

      await (_db.update(_db.projects)..where((t) => t.id.equals(projectId)))
          .write(
        ProjectsCompanion(
          status: Value(ProjectStatus.archived.value),
          archivedAt: Value(now),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _insertActivity(
        projectId: projectId,
        type: ActivityType.projectUpdated,
        entityType: 'project',
        entityId: projectId,
        title: 'Archived project "${project.name}"',
        description: 'Moved project to archive.',
        occurredAt: now,
      );
    });
  }

  Future<void> unarchiveProject(String projectId) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final project = await (_db.select(_db.projects)
            ..where((t) => t.id.equals(projectId)))
          .getSingleOrNull();
      if (project == null) return;

      await (_db.update(_db.projects)..where((t) => t.id.equals(projectId)))
          .write(
        ProjectsCompanion(
          status: Value(ProjectStatus.inProgress.value),
          archivedAt: const Value(null),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      await _insertActivity(
        projectId: projectId,
        type: ActivityType.projectUpdated,
        entityType: 'project',
        entityId: projectId,
        title: 'Restored project "${project.name}"',
        description: 'Restored project from archive to In Progress.',
        occurredAt: now,
      );
    });
  }

  Future<void> deleteProject(String projectId) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final project = await (_db.select(_db.projects)
            ..where((t) => t.id.equals(projectId)))
          .getSingleOrNull();
      if (project == null) return;

      await _insertActivity(
        projectId: null,
        type: ActivityType.projectUpdated,
        entityType: 'project',
        entityId: projectId,
        title: 'Deleted project "${project.name}"',
        description: 'Permanently removed project and related workspace items.',
        occurredAt: now,
      );

      await (_db.delete(_db.projects)..where((t) => t.id.equals(projectId)))
          .go();
    });
  }

  Future<void> _insertActivity({
    required String? projectId,
    required ActivityType type,
    required String entityType,
    required String entityId,
    required String title,
    required String description,
    required DateTime occurredAt,
  }) async {
    await _db.into(_db.activityHistory).insert(
          ActivityHistoryCompanion.insert(
            id: _uuid.v4(),
            projectId: Value(projectId),
            activityType: type.value,
            entityType: entityType,
            entityId: entityId,
            title: title,
            description: Value(description),
            occurredAt: occurredAt,
            createdAt: occurredAt,
            updatedAt: occurredAt,
          ),
        );
  }

  Future<CategoryNameMap> _getCategoryMap() async {
    final rows = await _db.select(_db.projectCategories).get();
    return {for (final r in rows) r.id: r.name};
  }

  Future<ProjectWithStats> _hydrateProjectWithStats(
    Project row,
    CategoryNameMap categories,
  ) async {
    final techRows = await (_db.select(_db.projectTechnologies)
          ..where((t) => t.projectId.equals(row.id) & t.isDeleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();

    final milestoneRows = await (_db.select(_db.milestones)
          ..where((t) => t.projectId.equals(row.id) & t.isDeleted.equals(false)))
        .get();

    final featureRows = await (_db.select(_db.features)
          ..where(
            (t) =>
                t.projectId.equals(row.id) &
                t.isDeleted.equals(false) &
                t.status.isNotValue(FeatureStatus.cancelled.value),
          ))
        .get();

    final taskRows = await (_db.select(_db.tasks)
          ..where(
            (t) =>
                t.projectId.equals(row.id) &
                t.isDeleted.equals(false) &
                t.status.isNotValue(TaskStatus.cancelled.value),
          ))
        .get();

    final bugRows = await (_db.select(_db.bugs)
          ..where(
            (t) =>
                t.projectId.equals(row.id) &
                t.isDeleted.equals(false) &
                t.status.isNotValue(BugStatus.archived.value),
          ))
        .get();

    final notesCount = await _db.notes
        .count(
          where: (t) => t.projectId.equals(row.id) & t.isDeleted.equals(false),
        )
        .getSingle();

    final releasesCount = await _db.releases
        .count(
          where: (t) => t.projectId.equals(row.id) & t.isDeleted.equals(false),
        )
        .getSingle();

    final completedMilestones = milestoneRows
        .where((m) => m.status == MilestoneStatus.completed.value)
        .length;
    final completedFeatures = featureRows
        .where((f) => f.status == FeatureStatus.completed.value)
        .length;
    final completedTasks =
        taskRows.where((t) => t.status == TaskStatus.completed.value).length;
    final remainingTasks = taskRows.length - completedTasks;
    final openBugs = bugRows
        .where(
          (b) =>
              b.status == BugStatus.open.value ||
              b.status == BugStatus.inProgress.value ||
              b.status == BugStatus.reopened.value,
        )
        .length;

    final status = ProjectStatus.fromValue(row.status);
    final strategy = ProgressStrategy.fromValue(row.progressStrategy);

    final percentage = _progressCalculator.calculate(
      strategy: strategy,
      status: status,
      manualProgress: row.manualProgress,
      completedMilestones: completedMilestones,
      totalMilestones: milestoneRows.length,
      completedFeatures: completedFeatures,
      totalFeatures: featureRows.length,
      completedTasks: completedTasks,
      totalTasks: taskRows.length,
      milestoneWeight: row.milestoneWeight,
      featureWeight: row.featureWeight,
      taskWeight: row.taskWeight,
    );

    final devDays = _progressCalculator.computeDevelopmentDays(
      createdAt: row.createdAt,
      startDate: row.startDate,
      actualCompletionDate: row.actualCompletionDate,
    );

    final entity = ProjectEntity(
      id: row.id,
      categoryId: row.categoryId,
      categoryName: row.categoryId != null ? categories[row.categoryId!] : null,
      name: row.name,
      description: row.description,
      iconName: row.iconName,
      colorHex: row.colorHex,
      platform: ProjectPlatform.fromValue(row.platform),
      languages: _decodeStringList(row.languages),
      technologies: techRows
          .map(
            (t) => ProjectTechItem(
              id: t.id,
              name: t.name,
              category: t.category,
              version: t.version,
              isCustom: t.isCustom,
            ),
          )
          .toList(),
      status: status,
      priority: ProjectPriority.fromValue(row.priority),
      startDate: row.startDate,
      expectedCompletionDate: row.expectedCompletionDate,
      actualCompletionDate: row.actualCompletionDate,
      githubUrl: row.githubUrl,
      liveUrl: row.liveUrl,
      clientName: row.clientName,
      additionalInfo: row.additionalInfo,
      progressStrategy: strategy,
      manualProgress: row.manualProgress,
      milestoneWeight: row.milestoneWeight,
      featureWeight: row.featureWeight,
      taskWeight: row.taskWeight,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      archivedAt: row.archivedAt,
    );

    final metrics = ProjectProgressMetrics(
      percentage: percentage,
      completedMilestones: completedMilestones,
      totalMilestones: milestoneRows.length,
      completedFeatures: completedFeatures,
      totalFeatures: featureRows.length,
      completedTasks: completedTasks,
      remainingTasks: remainingTasks,
      totalTasks: taskRows.length,
      openBugs: openBugs,
      totalBugs: bugRows.length,
      notesCount: notesCount,
      releasesCount: releasesCount,
      totalDevelopmentDays: devDays,
    );

    return ProjectWithStats(project: entity, metrics: metrics);
  }

  List<String> _decodeStringList(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const <String>[];
  }

  List<String> _deduplicateStrings(List<String> values) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in values) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final key = trimmed.toLowerCase();
      if (seen.add(key)) {
        result.add(trimmed);
      }
    }
    return result;
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
