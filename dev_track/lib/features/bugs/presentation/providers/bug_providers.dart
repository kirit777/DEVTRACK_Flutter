import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/bugs/data/datasources/bug_local_datasource.dart';
import 'package:dev_track/features/bugs/data/repositories/bug_repository_impl.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/features/bugs/domain/repositories/bug_repository.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

final bugLocalDataSourceProvider = Provider<BugLocalDataSource>((ref) {
  return BugLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(uuidProvider),
  );
});

final bugRepositoryProvider = Provider<BugRepository>((ref) {
  return BugRepositoryImpl(
    localDataSource: ref.watch(bugLocalDataSourceProvider),
    remoteDataSource: ref.watch(remoteSyncDataSourceProvider),
  );
});

final projectBugsStreamProvider =
    StreamProvider.family<List<BugEntity>, String>((ref, projectId) {
  return ref.watch(bugRepositoryProvider).watchProjectBugs(projectId);
});

final bugHistoryStreamProvider =
    StreamProvider.family<List<ActivityItemEntity>, String>((ref, bugId) {
  return ref.watch(bugRepositoryProvider).watchBugHistory(bugId);
});

@immutable
class BugFilterState {
  const BugFilterState({
    this.searchQuery = '',
    this.status,
    this.severity,
    this.priority,
    this.isHistoryView = false,
  });

  final String searchQuery;
  final BugStatus? status;
  final BugSeverity? severity;
  final BugPriority? priority;
  final bool isHistoryView;

  BugFilterState copyWith({
    String? searchQuery,
    BugStatus? Function()? status,
    BugSeverity? Function()? severity,
    BugPriority? Function()? priority,
    bool? isHistoryView,
  }) {
    return BugFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      status: status != null ? status() : this.status,
      severity: severity != null ? severity() : this.severity,
      priority: priority != null ? priority() : this.priority,
      isHistoryView: isHistoryView ?? this.isHistoryView,
    );
  }
}

class BugFilterNotifier extends StateNotifier<BugFilterState> {
  BugFilterNotifier() : super(const BugFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setStatus(BugStatus? status) {
    state = state.copyWith(status: () => status);
  }

  void setSeverity(BugSeverity? severity) {
    state = state.copyWith(severity: () => severity);
  }

  void setPriority(BugPriority? priority) {
    state = state.copyWith(priority: () => priority);
  }

  void setHistoryView(bool isHistory) {
    state = state.copyWith(isHistoryView: isHistory);
  }

  void resetFilters() {
    state = BugFilterState(isHistoryView: state.isHistoryView);
  }
}

final bugFilterProvider =
    StateNotifierProvider.family<BugFilterNotifier, BugFilterState, String>(
        (ref, projectId) {
  return BugFilterNotifier();
});

final filteredProjectBugsProvider =
    Provider.family<AsyncValue<List<BugEntity>>, String>((ref, projectId) {
  final bugsAsync = ref.watch(projectBugsStreamProvider(projectId));
  final filter = ref.watch(bugFilterProvider(projectId));

  return bugsAsync.whenData((bugs) {
    final query = filter.searchQuery.trim().toLowerCase();

    final list = bugs.where((bug) {
      if (filter.status != null) {
        if (bug.status != filter.status) return false;
      } else if (bug.status == BugStatus.archived) {
        return false;
      }

      if (filter.severity != null && bug.severity != filter.severity) {
        return false;
      }
      if (filter.priority != null && bug.priority != filter.priority) {
        return false;
      }

      if (query.isNotEmpty) {
        final haystack = [
          bug.title,
          bug.description,
          bug.stepsToReproduce,
          bug.expectedResult,
          bug.actualResult,
          bug.affectedVersion ?? '',
          bug.resolutionNotes ?? '',
          bug.featureTitle ?? '',
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }

      return true;
    }).toList();

    list.sort((a, b) {
      if (a.isOpenState != b.isOpenState) {
        return a.isOpenState ? -1 : 1;
      }
      final sevCompare = b.severity.rank.compareTo(a.severity.rank);
      if (sevCompare != 0) return sevCompare;
      return b.reportedAt.compareTo(a.reportedAt);
    });

    return list;
  });
});

final projectBugStatsProvider =
    Provider.family<AsyncValue<ProjectBugStats>, String>((ref, projectId) {
  final bugsAsync = ref.watch(projectBugsStreamProvider(projectId));

  return bugsAsync.whenData((bugs) {
    final activeBugs =
        bugs.where((b) => b.status != BugStatus.archived).toList();
    final openCount =
        activeBugs.where((b) => b.status == BugStatus.open).length;
    final inProgressCount =
        activeBugs.where((b) => b.status == BugStatus.inProgress).length;
    final fixedCount =
        activeBugs.where((b) => b.status == BugStatus.fixed).length;
    final verifiedCount =
        activeBugs.where((b) => b.status == BugStatus.verified).length;
    final reopenedCount =
        activeBugs.where((b) => b.status == BugStatus.reopened).length;
    final criticalCount = activeBugs
        .where((b) => b.isOpenState && b.severity == BugSeverity.critical)
        .length;

    final resolvedDurations = activeBugs
        .map((b) => b.resolutionDuration)
        .whereType<Duration>()
        .toList();

    Duration? avgResolution;
    if (resolvedDurations.isNotEmpty) {
      final totalSeconds = resolvedDurations.fold<int>(
        0,
        (sum, d) => sum + d.inSeconds,
      );
      avgResolution = Duration(
        seconds: (totalSeconds / resolvedDurations.length).round(),
      );
    }

    return ProjectBugStats(
      totalBugs: activeBugs.length,
      openBugs: openCount,
      inProgressBugs: inProgressCount,
      fixedBugs: fixedCount,
      verifiedBugs: verifiedCount,
      reopenedBugs: reopenedCount,
      criticalBugs: criticalCount,
      averageResolutionDuration: avgResolution,
    );
  });
});

final bugDateHistoryGroupsProvider = Provider.family<
    AsyncValue<List<BugDateHistoryGroup>>, String>((ref, projectId) {
  final bugsAsync = ref.watch(projectBugsStreamProvider(projectId));
  final filter = ref.watch(bugFilterProvider(projectId));

  return bugsAsync.whenData((bugs) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);
    final query = filter.searchQuery.trim().toLowerCase();

    bool matchesSearch(BugEntity bug) {
      if (filter.severity != null && bug.severity != filter.severity) {
        return false;
      }
      if (filter.priority != null && bug.priority != filter.priority) {
        return false;
      }
      if (query.isEmpty) return true;
      final haystack = [
        bug.title,
        bug.description,
        bug.affectedVersion ?? '',
        bug.resolutionNotes ?? '',
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }

    final scoped = bugs.where(matchesSearch).toList();

    final reportedToday = scoped
        .where((b) => !b.reportedAt.isBefore(todayStart))
        .toList();

    final fixedToday = scoped
        .where((b) => b.fixedAt != null && !b.fixedAt!.isBefore(todayStart))
        .toList();

    final fixedThisWeek = scoped
        .where(
          (b) =>
              b.fixedAt != null &&
              b.fixedAt!.isBefore(todayStart) &&
              !b.fixedAt!.isBefore(weekStart),
        )
        .toList();

    final fixedThisMonth = scoped
        .where(
          (b) =>
              b.fixedAt != null &&
              b.fixedAt!.isBefore(weekStart) &&
              !b.fixedAt!.isBefore(monthStart),
        )
        .toList();

    final previouslyFixed = scoped
        .where((b) => b.fixedAt != null && b.fixedAt!.isBefore(monthStart))
        .toList();

    final reopened = scoped
        .where(
          (b) => b.status == BugStatus.reopened || b.reopenedCount > 0,
        )
        .toList();

    final allGroups = [
      BugDateHistoryGroup(
        category: BugHistoryCategory.reportedToday,
        bugs: reportedToday,
      ),
      BugDateHistoryGroup(
        category: BugHistoryCategory.fixedToday,
        bugs: fixedToday,
      ),
      BugDateHistoryGroup(
        category: BugHistoryCategory.fixedThisWeek,
        bugs: fixedThisWeek,
      ),
      BugDateHistoryGroup(
        category: BugHistoryCategory.fixedThisMonth,
        bugs: fixedThisMonth,
      ),
      BugDateHistoryGroup(
        category: BugHistoryCategory.previouslyFixed,
        bugs: previouslyFixed,
      ),
      BugDateHistoryGroup(
        category: BugHistoryCategory.reopened,
        bugs: reopened,
      ),
    ];

    return allGroups.where((g) => g.bugs.isNotEmpty).toList();
  });
});

class BugActionsController {
  BugActionsController(this._repo);

  final BugRepository _repo;

  Future<String> createBug(BugInput input) => _repo.createBug(input);
  Future<void> updateBug(String bugId, BugInput input) =>
      _repo.updateBug(bugId, input);
  Future<void> updateStatus(
    String bugId,
    BugStatus status, {
    String? resolutionNotes,
    String? reopenReason,
  }) =>
      _repo.updateBugStatus(
        bugId,
        status,
        resolutionNotes: resolutionNotes,
        reopenReason: reopenReason,
      );
  Future<void> addAttachment(String bugId, String sourceFilePath) =>
      _repo.addAttachment(bugId, sourceFilePath);
  Future<void> removeAttachment(String attachmentId) =>
      _repo.removeAttachment(attachmentId);
  Future<void> deleteBug(String bugId) => _repo.deleteBug(bugId);
}

final bugActionsProvider = Provider<BugActionsController>((ref) {
  return BugActionsController(ref.watch(bugRepositoryProvider));
});
