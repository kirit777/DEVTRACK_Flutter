import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/developer_log/data/datasources/developer_log_local_datasource.dart';
import 'package:dev_track/features/developer_log/data/repositories/developer_log_repository_impl.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/features/developer_log/domain/repositories/developer_log_repository.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

final developerLogLocalDataSourceProvider =
    Provider<DeveloperLogLocalDataSource>((ref) {
  return DeveloperLogLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(uuidProvider),
  );
});

final developerLogRepositoryProvider = Provider<DeveloperLogRepository>((ref) {
  return DeveloperLogRepositoryImpl(
    localDataSource: ref.watch(developerLogLocalDataSourceProvider),
    remoteDataSource: ref.watch(remoteSyncDataSourceProvider),
  );
});

final allDeveloperLogsStreamProvider =
    StreamProvider<List<DeveloperLogEntity>>((ref) {
  return ref.watch(developerLogRepositoryProvider).watchAllLogs();
});

final globalActivityStreamProvider =
    StreamProvider<List<ActivityItemEntity>>((ref) {
  return ref.watch(developerLogRepositoryProvider).watchGlobalActivity();
});

@immutable
class DevLogFilterState {
  const DevLogFilterState({
    this.searchQuery = '',
    this.projectId,
    this.selectedDate,
    this.isCalendarView = false,
  });

  final String searchQuery;
  final String? projectId;
  final DateTime? selectedDate;
  final bool isCalendarView;

  DevLogFilterState copyWith({
    String? searchQuery,
    String? Function()? projectId,
    DateTime? Function()? selectedDate,
    bool? isCalendarView,
  }) {
    return DevLogFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      projectId: projectId != null ? projectId() : this.projectId,
      selectedDate: selectedDate != null ? selectedDate() : this.selectedDate,
      isCalendarView: isCalendarView ?? this.isCalendarView,
    );
  }
}

class DevLogFilterNotifier extends StateNotifier<DevLogFilterState> {
  DevLogFilterNotifier() : super(const DevLogFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setProjectId(String? projectId) {
    state = state.copyWith(projectId: () => projectId);
  }

  void setSelectedDate(DateTime? date) {
    state = state.copyWith(selectedDate: () => date);
  }

  void setCalendarView(bool isCalendar) {
    state = state.copyWith(
      isCalendarView: isCalendar,
      selectedDate: isCalendar ? null : () => null,
    );
  }

  void resetFilters() {
    state = DevLogFilterState(isCalendarView: state.isCalendarView);
  }
}

final devLogFilterProvider =
    StateNotifierProvider<DevLogFilterNotifier, DevLogFilterState>((ref) {
  return DevLogFilterNotifier();
});

final filteredDeveloperLogsProvider =
    Provider<AsyncValue<List<DeveloperLogEntity>>>((ref) {
  final logsAsync = ref.watch(allDeveloperLogsStreamProvider);
  final filter = ref.watch(devLogFilterProvider);

  return logsAsync.whenData((logs) {
    final q = filter.searchQuery.trim().toLowerCase();

    return logs.where((log) {
      if (filter.projectId != null && log.projectId != filter.projectId) {
        return false;
      }

      if (filter.selectedDate != null) {
        final d = filter.selectedDate!;
        if (log.logDate.year != d.year ||
            log.logDate.month != d.month ||
            log.logDate.day != d.day) {
          return false;
        }
      }

      if (q.isNotEmpty) {
        final haystack = [
          log.projectName,
          log.workSummary,
          log.completedWork,
          log.problemsEncountered,
          log.pendingWork,
          log.additionalNotes ?? '',
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }

      return true;
    }).toList();
  });
});

class DeveloperLogActionsController {
  DeveloperLogActionsController(this._repo);

  final DeveloperLogRepository _repo;

  Future<String> createLog(DeveloperLogInput input) => _repo.createLog(input);
  Future<void> updateLog(String logId, DeveloperLogInput input) =>
      _repo.updateLog(logId, input);
  Future<void> deleteLog(String logId) => _repo.deleteLog(logId);
}

final developerLogActionsProvider =
    Provider<DeveloperLogActionsController>((ref) {
  return DeveloperLogActionsController(
    ref.watch(developerLogRepositoryProvider),
  );
});
