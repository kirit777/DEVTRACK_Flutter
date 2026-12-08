import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/releases/data/datasources/release_local_datasource.dart';
import 'package:dev_track/features/releases/domain/entities/release_entity.dart';
import 'package:dev_track/features/releases/domain/repositories/release_repository.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ReleaseRepositoryImpl implements ReleaseRepository {
  ReleaseRepositoryImpl({
    required ReleaseLocalDataSource localDataSource,
    required RemoteSyncDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final ReleaseLocalDataSource _localDataSource;
  final RemoteSyncDataSource _remoteDataSource;

  @override
  Stream<List<ReleaseEntity>> watchProjectReleases(String projectId) {
    return _localDataSource.watchProjectReleases(projectId);
  }

  @override
  Future<String> createRelease(ReleaseInput input) async {
    final id = await _localDataSource.createRelease(input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
    return id;
  }

  @override
  Future<void> updateRelease(String releaseId, ReleaseInput input) async {
    await _localDataSource.updateRelease(releaseId, input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> updateReleaseStatus(
    String releaseId,
    ReleaseStatus status,
  ) async {
    await _localDataSource.updateReleaseStatus(releaseId, status);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> deleteRelease(String releaseId) async {
    await _localDataSource.deleteRelease(releaseId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }
}
