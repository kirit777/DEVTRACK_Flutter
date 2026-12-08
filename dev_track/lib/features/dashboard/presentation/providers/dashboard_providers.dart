import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:dev_track/features/dashboard/domain/entities/dashboard_entities.dart';
import 'package:dev_track/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(
    database: ref.watch(appDatabaseProvider),
    projectRepository: ref.watch(projectRepositoryProvider),
  );
});

final dashboardDataProvider = StreamProvider<DashboardData>((ref) {
  // Re-evaluate dashboard whenever projects stream updates
  ref.watch(allProjectsStreamProvider);
  final repo = ref.watch(dashboardRepositoryProvider);
  return repo.watchDashboardData();
});
