import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/reports/presentation/providers/reports_providers.dart';
import 'package:dev_track/services/backup_service.dart';
import 'package:dev_track/services/export_service.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    ref.watch(appDatabaseProvider),
    ref.watch(uuidProvider),
  );
});

final exportServiceProvider = Provider<ExportService>((ref) {
  return ExportService(
    database: ref.watch(appDatabaseProvider),
    backupService: ref.watch(backupServiceProvider),
    projectRepository: ref.watch(projectRepositoryProvider),
    reportsRepository: ref.watch(reportsRepositoryProvider),
  );
});

final workspaceStorageInfoProvider =
    FutureProvider<WorkspaceStorageInfo>((ref) async {
  // Refresh storage counts when workspace data changes
  ref.watch(allProjectsStreamProvider);
  return ref.watch(backupServiceProvider).getStorageInfo();
});
