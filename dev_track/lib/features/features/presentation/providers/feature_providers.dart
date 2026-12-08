import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/features/data/datasources/feature_local_datasource.dart';
import 'package:dev_track/features/features/data/repositories/feature_repository_impl.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/features/domain/repositories/feature_repository.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

final featureLocalDataSourceProvider = Provider<FeatureLocalDataSource>((ref) {
  return FeatureLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(uuidProvider),
  );
});

final featureRepositoryProvider = Provider<FeatureRepository>((ref) {
  return FeatureRepositoryImpl(
    localDataSource: ref.watch(featureLocalDataSourceProvider),
    remoteDataSource: ref.watch(remoteSyncDataSourceProvider),
  );
});

final projectFeaturesStreamProvider =
    StreamProvider.family<List<FeatureEntity>, String>((ref, projectId) {
  return ref.watch(featureRepositoryProvider).watchProjectFeatures(projectId);
});

final featureHistoryStreamProvider =
    StreamProvider.family<List<ActivityItemEntity>, String>((ref, featureId) {
  return ref.watch(featureRepositoryProvider).watchFeatureHistory(featureId);
});

enum FeatureSortOption {
  createdDesc('Newest'),
  dueDateAsc('Due Date'),
  priorityDesc('Priority'),
  titleAsc('Title A–Z');

  const FeatureSortOption(this.label);
  final String label;
}

@immutable
class FeatureFilterState {
  const FeatureFilterState({
    this.searchQuery = '',
    this.priority,
    this.status,
    this.sort = FeatureSortOption.createdDesc,
    this.isKanbanView = false,
  });

  final String searchQuery;
  final ProjectPriority? priority;
  final FeatureStatus? status;
  final FeatureSortOption sort;
  final bool isKanbanView;

  FeatureFilterState copyWith({
    String? searchQuery,
    ProjectPriority? Function()? priority,
    FeatureStatus? Function()? status,
    FeatureSortOption? sort,
    bool? isKanbanView,
  }) {
    return FeatureFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      priority: priority != null ? priority() : this.priority,
      status: status != null ? status() : this.status,
      sort: sort ?? this.sort,
      isKanbanView: isKanbanView ?? this.isKanbanView,
    );
  }
}

class FeatureFilterNotifier extends StateNotifier<FeatureFilterState> {
  FeatureFilterNotifier() : super(const FeatureFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setPriority(ProjectPriority? priority) {
    state = state.copyWith(priority: () => priority);
  }

  void setStatus(FeatureStatus? status) {
    state = state.copyWith(status: () => status);
  }

  void setSort(FeatureSortOption sort) {
    state = state.copyWith(sort: sort);
  }

  void setKanbanView(bool isKanban) {
    state = state.copyWith(isKanbanView: isKanban);
  }

  void resetFilters() {
    state = FeatureFilterState(isKanbanView: state.isKanbanView);
  }
}

final featureFilterProvider = StateNotifierProvider.family<
    FeatureFilterNotifier, FeatureFilterState, String>((ref, projectId) {
  return FeatureFilterNotifier();
});

final filteredProjectFeaturesProvider = Provider.family<
    AsyncValue<List<FeatureEntity>>, String>((ref, projectId) {
  final featuresAsync = ref.watch(projectFeaturesStreamProvider(projectId));
  final filter = ref.watch(featureFilterProvider(projectId));

  return featuresAsync.whenData((features) {
    final q = filter.searchQuery.trim().toLowerCase();

    final list = features.where((f) {
      if (filter.priority != null && f.priority != filter.priority) {
        return false;
      }
      if (!filter.isKanbanView &&
          filter.status != null &&
          f.status != filter.status) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          f.title,
          f.description,
          f.releaseVersion ?? '',
          f.milestoneTitle ?? '',
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      return switch (filter.sort) {
        FeatureSortOption.createdDesc => b.createdAt.compareTo(a.createdAt),
        FeatureSortOption.dueDateAsc => _compareNullableDates(a.dueDate, b.dueDate),
        FeatureSortOption.priorityDesc =>
          b.priority.weight.compareTo(a.priority.weight),
        FeatureSortOption.titleAsc =>
          a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      };
    });

    return list;
  });
});

int _compareNullableDates(DateTime? a, DateTime? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return a.compareTo(b);
}

class FeatureActionsController {
  FeatureActionsController(this._repo);

  final FeatureRepository _repo;

  Future<String> createFeature(FeatureInput input) => _repo.createFeature(input);
  Future<void> updateFeature(String id, FeatureInput input) =>
      _repo.updateFeature(id, input);
  Future<void> updateStatus(String id, FeatureStatus status) =>
      _repo.updateFeatureStatus(id, status);
  Future<void> deleteFeature(String id) => _repo.deleteFeature(id);
}

final featureActionsProvider = Provider<FeatureActionsController>((ref) {
  return FeatureActionsController(ref.watch(featureRepositoryProvider));
});
