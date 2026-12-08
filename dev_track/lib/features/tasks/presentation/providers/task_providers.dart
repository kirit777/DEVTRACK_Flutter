import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:dev_track/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/features/tasks/domain/repositories/task_repository.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

final taskLocalDataSourceProvider = Provider<TaskLocalDataSource>((ref) {
  return TaskLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(uuidProvider),
  );
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepositoryImpl(
    localDataSource: ref.watch(taskLocalDataSourceProvider),
    remoteDataSource: ref.watch(remoteSyncDataSourceProvider),
  );
});

final projectTasksStreamProvider =
    StreamProvider.family<List<TaskEntity>, String>((ref, projectId) {
  return ref.watch(taskRepositoryProvider).watchProjectTasks(projectId);
});

enum TaskDueFilter {
  all('All'),
  overdue('Overdue'),
  dueToday('Due Today'),
  upcoming('Upcoming'),
  noDueDate('No Date');

  const TaskDueFilter(this.label);
  final String label;
}

@immutable
class TaskFilterState {
  const TaskFilterState({
    this.searchQuery = '',
    this.dueFilter = TaskDueFilter.all,
    this.priority,
    this.isKanbanView = false,
  });

  final String searchQuery;
  final TaskDueFilter dueFilter;
  final ProjectPriority? priority;
  final bool isKanbanView;

  TaskFilterState copyWith({
    String? searchQuery,
    TaskDueFilter? dueFilter,
    ProjectPriority? Function()? priority,
    bool? isKanbanView,
  }) {
    return TaskFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      dueFilter: dueFilter ?? this.dueFilter,
      priority: priority != null ? priority() : this.priority,
      isKanbanView: isKanbanView ?? this.isKanbanView,
    );
  }
}

class TaskFilterNotifier extends StateNotifier<TaskFilterState> {
  TaskFilterNotifier() : super(const TaskFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setDueFilter(TaskDueFilter dueFilter) {
    state = state.copyWith(dueFilter: dueFilter);
  }

  void setPriority(ProjectPriority? priority) {
    state = state.copyWith(priority: () => priority);
  }

  void setKanbanView(bool isKanban) {
    state = state.copyWith(isKanbanView: isKanban);
  }

  void resetFilters() {
    state = TaskFilterState(isKanbanView: state.isKanbanView);
  }
}

final taskFilterProvider =
    StateNotifierProvider.family<TaskFilterNotifier, TaskFilterState, String>(
        (ref, projectId) {
  return TaskFilterNotifier();
});

final filteredProjectTasksProvider =
    Provider.family<AsyncValue<List<TaskEntity>>, String>((ref, projectId) {
  final tasksAsync = ref.watch(projectTasksStreamProvider(projectId));
  final filter = ref.watch(taskFilterProvider(projectId));

  return tasksAsync.whenData((tasks) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));
    final query = filter.searchQuery.trim().toLowerCase();

    final filtered = tasks.where((task) {
      if (filter.priority != null && task.priority != filter.priority) {
        return false;
      }

      switch (filter.dueFilter) {
        case TaskDueFilter.all:
          break;
        case TaskDueFilter.overdue:
          if (!task.isOverdue) return false;
        case TaskDueFilter.dueToday:
          if (task.dueDate == null) return false;
          final d = DateTime(
            task.dueDate!.year,
            task.dueDate!.month,
            task.dueDate!.day,
          );
          if (d != todayStart) return false;
        case TaskDueFilter.upcoming:
          if (task.dueDate == null || task.isCompleted) return false;
          if (task.dueDate!.isBefore(tomorrowStart)) return false;
        case TaskDueFilter.noDueDate:
          if (task.dueDate != null) return false;
      }

      if (query.isNotEmpty) {
        final haystack = [
          task.title,
          task.description,
          task.featureTitle ?? '',
          task.bugTitle ?? '',
          task.notes ?? '',
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }

      return true;
    }).toList();

    filtered.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      if (a.isOverdue != b.isOverdue) {
        return a.isOverdue ? -1 : 1;
      }
      final priorityCompare = b.priority.weight.compareTo(a.priority.weight);
      if (priorityCompare != 0) return priorityCompare;
      return b.createdAt.compareTo(a.createdAt);
    });

    return filtered;
  });
});

class TaskActionsController {
  TaskActionsController(this._repo);

  final TaskRepository _repo;

  Future<String> createTask(TaskInput input) => _repo.createTask(input);
  Future<void> updateTask(String id, TaskInput input) =>
      _repo.updateTask(id, input);
  Future<void> updateStatus(String id, TaskStatus status) =>
      _repo.updateTaskStatus(id, status);
  Future<void> deleteTask(String id) => _repo.deleteTask(id);
}

final taskActionsProvider = Provider<TaskActionsController>((ref) {
  return TaskActionsController(ref.watch(taskRepositoryProvider));
});
