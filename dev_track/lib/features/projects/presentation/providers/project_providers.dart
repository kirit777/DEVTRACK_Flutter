import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/projects/data/datasources/project_local_datasource.dart';
import 'package:dev_track/features/projects/data/repositories/project_repository_impl.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/projects/domain/repositories/project_repository.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

final remoteSyncDataSourceProvider = Provider<RemoteSyncDataSource>((ref) {
  return const NoOpRemoteSyncDataSource();
});

final projectLocalDataSourceProvider = Provider<ProjectLocalDataSource>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final uuid = ref.watch(uuidProvider);
  return ProjectLocalDataSource(db, uuid);
});

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepositoryImpl(
    localDataSource: ref.watch(projectLocalDataSourceProvider),
    remoteDataSource: ref.watch(remoteSyncDataSourceProvider),
  );
});

final allProjectsStreamProvider = StreamProvider<List<ProjectWithStats>>((ref) {
  final repo = ref.watch(projectRepositoryProvider);
  return repo.watchAllProjects(includeArchived: true);
});

final projectByIdStreamProvider =
    StreamProvider.family<ProjectWithStats?, String>((ref, projectId) {
  final repo = ref.watch(projectRepositoryProvider);
  return repo.watchProjectById(projectId);
});

final projectCategoriesProvider =
    FutureProvider<List<ProjectCategoryEntity>>((ref) {
  final repo = ref.watch(projectRepositoryProvider);
  return repo.getCategories();
});

final projectActivityStreamProvider =
    StreamProvider.family<List<ActivityItemEntity>, String>((ref, projectId) {
  final repo = ref.watch(projectRepositoryProvider);
  return repo.watchProjectActivity(projectId);
});

enum ProjectSortOption {
  updatedDesc('updated_desc', 'Recently Updated'),
  createdDesc('created_desc', 'Newest Created'),
  nameAsc('name_asc', 'Name (A–Z)'),
  priorityDesc('priority_desc', 'Priority (High–Low)'),
  progressDesc('progress_desc', 'Progress (High–Low)');

  const ProjectSortOption(this.value, this.label);
  final String value;
  final String label;

  static ProjectSortOption fromValue(String value) {
    return ProjectSortOption.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ProjectSortOption.updatedDesc,
    );
  }
}

@immutable
class ProjectFilterState {
  const ProjectFilterState({
    this.searchQuery = '',
    this.status,
    this.includeArchived = false,
    this.platform,
    this.priority,
    this.categoryId,
    this.sort = ProjectSortOption.updatedDesc,
  });

  final String searchQuery;
  final ProjectStatus? status;
  final bool includeArchived;
  final ProjectPlatform? platform;
  final ProjectPriority? priority;
  final String? categoryId;
  final ProjectSortOption sort;

  int get activeFilterCount {
    int count = 0;
    if (platform != null) count++;
    if (priority != null) count++;
    if (categoryId != null) count++;
    return count;
  }

  ProjectFilterState copyWith({
    String? searchQuery,
    ProjectStatus? Function()? status,
    bool? includeArchived,
    ProjectPlatform? Function()? platform,
    ProjectPriority? Function()? priority,
    String? Function()? categoryId,
    ProjectSortOption? sort,
  }) {
    return ProjectFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      status: status != null ? status() : this.status,
      includeArchived: includeArchived ?? this.includeArchived,
      platform: platform != null ? platform() : this.platform,
      priority: priority != null ? priority() : this.priority,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      sort: sort ?? this.sort,
    );
  }
}

class ProjectFilterNotifier extends StateNotifier<ProjectFilterState> {
  ProjectFilterNotifier(String initialSortValue)
      : super(
          ProjectFilterState(
            sort: ProjectSortOption.fromValue(initialSortValue),
          ),
        );

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setStatusFilter(ProjectStatus? status, {bool includeArchived = false}) {
    state = state.copyWith(
      status: () => status,
      includeArchived: includeArchived || status == ProjectStatus.archived,
    );
  }

  void setPlatform(ProjectPlatform? platform) {
    state = state.copyWith(platform: () => platform);
  }

  void setPriority(ProjectPriority? priority) {
    state = state.copyWith(priority: () => priority);
  }

  void setCategoryId(String? categoryId) {
    state = state.copyWith(categoryId: () => categoryId);
  }

  void setSort(ProjectSortOption sort) {
    state = state.copyWith(sort: sort);
  }

  void resetAdvancedFilters() {
    state = state.copyWith(
      platform: () => null,
      priority: () => null,
      categoryId: () => null,
    );
  }
}

final projectFilterProvider =
    StateNotifierProvider<ProjectFilterNotifier, ProjectFilterState>((ref) {
  final defaultSort = ref.read(appPreferencesProvider).defaultProjectSort;
  return ProjectFilterNotifier(defaultSort);
});

final filteredProjectsProvider = Provider<AsyncValue<List<ProjectWithStats>>>((ref) {
  final projectsAsync = ref.watch(allProjectsStreamProvider);
  final filter = ref.watch(projectFilterProvider);

  return projectsAsync.whenData((items) {
    final query = filter.searchQuery.trim().toLowerCase();

    final filtered = items.where((item) {
      final p = item.project;

      if (filter.status != null) {
        if (p.status != filter.status) return false;
      } else if (!filter.includeArchived && p.isArchived) {
        return false;
      }

      if (filter.platform != null && p.platform != filter.platform) {
        return false;
      }
      if (filter.priority != null && p.priority != filter.priority) {
        return false;
      }
      if (filter.categoryId != null && p.categoryId != filter.categoryId) {
        return false;
      }

      if (query.isNotEmpty) {
        final haystack = [
          p.name,
          p.description,
          p.platform.label,
          p.categoryName ?? '',
          p.clientName ?? '',
          ...p.languages,
          ...p.technologies.map((t) => t.name),
        ].join(' ').toLowerCase();

        if (!haystack.contains(query)) return false;
      }

      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (filter.sort) {
        ProjectSortOption.updatedDesc =>
          b.project.updatedAt.compareTo(a.project.updatedAt),
        ProjectSortOption.createdDesc =>
          b.project.createdAt.compareTo(a.project.createdAt),
        ProjectSortOption.nameAsc =>
          a.project.name.toLowerCase().compareTo(b.project.name.toLowerCase()),
        ProjectSortOption.priorityDesc =>
          b.project.priority.weight.compareTo(a.project.priority.weight),
        ProjectSortOption.progressDesc =>
          b.metrics.percentage.compareTo(a.metrics.percentage),
      };
    });

    return filtered;
  });
});

class ProjectActionsController {
  ProjectActionsController(this._repo);

  final ProjectRepository _repo;

  Future<String> createProject(ProjectInput input) => _repo.createProject(input);
  Future<void> updateProject(String id, ProjectInput input) =>
      _repo.updateProject(id, input);
  Future<void> archiveProject(String id) => _repo.archiveProject(id);
  Future<void> unarchiveProject(String id) => _repo.unarchiveProject(id);
  Future<void> deleteProject(String id) => _repo.deleteProject(id);
}

final projectActionsProvider = Provider<ProjectActionsController>((ref) {
  return ProjectActionsController(ref.watch(projectRepositoryProvider));
});
