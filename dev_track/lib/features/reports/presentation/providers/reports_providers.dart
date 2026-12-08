import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/reports/data/repositories/reports_repository.dart';
import 'package:dev_track/features/reports/domain/entities/reports_entities.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(ref.watch(appDatabaseProvider));
});

enum ActivityGranularity {
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly');

  const ActivityGranularity(this.label);
  final String label;
}

@immutable
class ReportFilterState {
  const ReportFilterState({
    this.projectId,
    this.dateRange = ReportDateRange.last30Days,
    this.granularity = ActivityGranularity.daily,
  });

  final String? projectId;
  final ReportDateRange dateRange;
  final ActivityGranularity granularity;

  ReportFilterState copyWith({
    String? Function()? projectId,
    ReportDateRange? dateRange,
    ActivityGranularity? granularity,
  }) {
    return ReportFilterState(
      projectId: projectId != null ? projectId() : this.projectId,
      dateRange: dateRange ?? this.dateRange,
      granularity: granularity ?? this.granularity,
    );
  }
}

class ReportFilterNotifier extends StateNotifier<ReportFilterState> {
  ReportFilterNotifier() : super(const ReportFilterState());

  void setProjectId(String? projectId) {
    state = state.copyWith(projectId: () => projectId);
  }

  void setDateRange(ReportDateRange range) {
    state = state.copyWith(dateRange: range);
  }

  void setGranularity(ActivityGranularity granularity) {
    state = state.copyWith(granularity: granularity);
  }
}

final reportFilterProvider =
    StateNotifierProvider<ReportFilterNotifier, ReportFilterState>((ref) {
  return ReportFilterNotifier();
});

final workspaceReportProvider =
    FutureProvider<WorkspaceReportData>((ref) async {
  // Automatically refresh report when underlying projects stream updates
  ref.watch(allProjectsStreamProvider);
  final filter = ref.watch(reportFilterProvider);
  final repo = ref.watch(reportsRepositoryProvider);
  return repo.generateReport(
    projectId: filter.projectId,
    dateRange: filter.dateRange,
  );
});
