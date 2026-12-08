
import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/features/search/domain/entities/search_result_entity.dart';

class GlobalSearchRepository {
  GlobalSearchRepository(this._db);

  final AppDatabase _db;

  Future<List<GlobalSearchResult>> search(
    String rawQuery, {
    SearchResultCategory category = SearchResultCategory.all,
  }) async {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return const <GlobalSearchResult>[];

    final projectRows = await (_db.select(_db.projects)
          ..where((t) => t.isDeleted.equals(false)))
        .get();
    final projectNames = {for (final p in projectRows) p.id: p.name};

    final results = <GlobalSearchResult>[];

    // 1. Projects
    if (category == SearchResultCategory.all ||
        category == SearchResultCategory.projects) {
      for (final p in projectRows) {
        final haystack = [
          p.name,
          p.description,
          p.platform,
          p.languages,
          p.clientName ?? '',
        ].join(' ').toLowerCase();
        if (haystack.contains(query)) {
          results.add(
            GlobalSearchResult(
              id: p.id,
              category: SearchResultCategory.projects,
              title: p.name,
              subtitle: p.description.isNotEmpty
                  ? p.description
                  : 'Platform: ${p.platform} • Status: ${p.status}',
              projectId: p.id,
              projectName: p.name,
              routePath: '/projects/${p.id}',
              timestamp: p.updatedAt,
            ),
          );
        }
      }
    }

    // 2. Features
    if (category == SearchResultCategory.all ||
        category == SearchResultCategory.features) {
      final features = await (_db.select(_db.features)
            ..where((t) => t.isDeleted.equals(false)))
          .get();
      for (final f in features) {
        if ('${f.title} ${f.description}'.toLowerCase().contains(query)) {
          results.add(
            GlobalSearchResult(
              id: f.id,
              category: SearchResultCategory.features,
              title: f.title,
              subtitle: f.description.isNotEmpty
                  ? f.description
                  : 'Status: ${f.status} • Priority: ${f.priority}',
              projectId: f.projectId,
              projectName: projectNames[f.projectId] ?? 'Project',
              routePath: '/projects/${f.projectId}',
              timestamp: f.updatedAt,
            ),
          );
        }
      }
    }

    // 3. Bugs
    if (category == SearchResultCategory.all ||
        category == SearchResultCategory.bugs) {
      final bugs = await (_db.select(_db.bugs)
            ..where((t) => t.isDeleted.equals(false)))
          .get();
      for (final b in bugs) {
        final haystack = [
          b.title,
          b.description,
          b.stepsToReproduce,
          b.affectedVersion ?? '',
          b.resolutionNotes ?? '',
        ].join(' ').toLowerCase();
        if (haystack.contains(query)) {
          results.add(
            GlobalSearchResult(
              id: b.id,
              category: SearchResultCategory.bugs,
              title: b.title,
              subtitle:
                  'Severity: ${b.severity.toUpperCase()} • Status: ${b.status}',
              projectId: b.projectId,
              projectName: projectNames[b.projectId] ?? 'Project',
              routePath: '/projects/${b.projectId}',
              timestamp: b.updatedAt,
            ),
          );
        }
      }
    }

    // 4. Tasks
    if (category == SearchResultCategory.all ||
        category == SearchResultCategory.tasks) {
      final tasks = await (_db.select(_db.tasks)
            ..where((t) => t.isDeleted.equals(false)))
          .get();
      for (final t in tasks) {
        final haystack = '${t.title} ${t.description} ${t.notes ?? ''}'
            .toLowerCase();
        if (haystack.contains(query)) {
          results.add(
            GlobalSearchResult(
              id: t.id,
              category: SearchResultCategory.tasks,
              title: t.title,
              subtitle: 'Status: ${t.status} • Priority: ${t.priority}',
              projectId: t.projectId,
              projectName: projectNames[t.projectId] ?? 'Project',
              routePath: '/projects/${t.projectId}',
              timestamp: t.updatedAt,
            ),
          );
        }
      }
    }

    // 5. Notes
    if (category == SearchResultCategory.all ||
        category == SearchResultCategory.notes) {
      final notes = await (_db.select(_db.notes)
            ..where((t) => t.isDeleted.equals(false)))
          .get();
      for (final n in notes) {
        final haystack = '${n.title} ${n.content} ${n.tags}'.toLowerCase();
        if (haystack.contains(query)) {
          results.add(
            GlobalSearchResult(
              id: n.id,
              category: SearchResultCategory.notes,
              title: n.title,
              subtitle: 'Category: ${n.category}',
              projectId: n.projectId,
              projectName: projectNames[n.projectId] ?? 'Project',
              routePath: '/notes/${n.id}',
              timestamp: n.updatedAt,
            ),
          );
        }
      }
    }

    // 6. Developer Logs
    if (category == SearchResultCategory.all ||
        category == SearchResultCategory.developerLogs) {
      final logs = await (_db.select(_db.developerLogs)
            ..where((t) => t.isDeleted.equals(false)))
          .get();
      for (final l in logs) {
        final haystack = [
          l.workSummary,
          l.completedWork,
          l.problemsEncountered,
          l.pendingWork,
        ].join(' ').toLowerCase();
        if (haystack.contains(query)) {
          results.add(
            GlobalSearchResult(
              id: l.id,
              category: SearchResultCategory.developerLogs,
              title: l.workSummary,
              subtitle: l.completedWork.isNotEmpty
                  ? l.completedWork
                  : 'Developer Log Entry',
              projectId: l.projectId,
              projectName: projectNames[l.projectId] ?? 'Project',
              routePath: '/activity',
              timestamp: l.logDate,
            ),
          );
        }
      }
    }

    // 7. Releases
    if (category == SearchResultCategory.all ||
        category == SearchResultCategory.releases) {
      final releases = await (_db.select(_db.releases)
            ..where((t) => t.isDeleted.equals(false)))
          .get();
      for (final r in releases) {
        final haystack = [
          r.versionNumber,
          r.title,
          r.newFeatures,
          r.bugFixes,
          r.releaseNotes,
        ].join(' ').toLowerCase();
        if (haystack.contains(query)) {
          results.add(
            GlobalSearchResult(
              id: r.id,
              category: SearchResultCategory.releases,
              title: 'v${r.versionNumber} — ${r.title}',
              subtitle: 'Status: ${r.status}',
              projectId: r.projectId,
              projectName: projectNames[r.projectId] ?? 'Project',
              routePath: '/projects/${r.projectId}',
              timestamp: r.updatedAt,
            ),
          );
        }
      }
    }

    results.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return results;
  }
}
