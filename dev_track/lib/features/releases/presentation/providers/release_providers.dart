import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/releases/data/datasources/release_local_datasource.dart';
import 'package:dev_track/features/releases/data/repositories/release_repository_impl.dart';
import 'package:dev_track/features/releases/domain/entities/release_entity.dart';
import 'package:dev_track/features/releases/domain/repositories/release_repository.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

final releaseLocalDataSourceProvider = Provider<ReleaseLocalDataSource>((ref) {
  return ReleaseLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(uuidProvider),
  );
});

final releaseRepositoryProvider = Provider<ReleaseRepository>((ref) {
  return ReleaseRepositoryImpl(
    localDataSource: ref.watch(releaseLocalDataSourceProvider),
    remoteDataSource: ref.watch(remoteSyncDataSourceProvider),
  );
});

final projectReleasesStreamProvider =
    StreamProvider.family<List<ReleaseEntity>, String>((ref, projectId) {
  return ref.watch(releaseRepositoryProvider).watchProjectReleases(projectId);
});

class ReleaseActionsController {
  ReleaseActionsController(this._repo);

  final ReleaseRepository _repo;

  Future<String> createRelease(ReleaseInput input) => _repo.createRelease(input);
  Future<void> updateRelease(String id, ReleaseInput input) =>
      _repo.updateRelease(id, input);
  Future<void> updateStatus(String id, ReleaseStatus status) =>
      _repo.updateReleaseStatus(id, status);
  Future<void> deleteRelease(String id) => _repo.deleteRelease(id);
}

final releaseActionsProvider = Provider<ReleaseActionsController>((ref) {
  return ReleaseActionsController(ref.watch(releaseRepositoryProvider));
});
