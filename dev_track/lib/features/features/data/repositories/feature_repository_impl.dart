import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/features/data/datasources/feature_local_datasource.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/features/domain/repositories/feature_repository.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

class FeatureRepositoryImpl implements FeatureRepository {
  FeatureRepositoryImpl({
    required FeatureLocalDataSource localDataSource,
    required RemoteSyncDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final FeatureLocalDataSource _localDataSource;
  final RemoteSyncDataSource _remoteDataSource;

  @override
  Stream<List<FeatureEntity>> watchProjectFeatures(String projectId) {
    return _localDataSource.watchProjectFeatures(projectId);
  }

  @override
  Stream<List<ActivityItemEntity>> watchFeatureHistory(String featureId) {
    return _localDataSource.watchFeatureHistory(featureId);
  }

  @override
  Future<String> createFeature(FeatureInput input) async {
    final id = await _localDataSource.createFeature(input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
    return id;
  }

  @override
  Future<void> updateFeature(String featureId, FeatureInput input) async {
    await _localDataSource.updateFeature(featureId, input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> updateFeatureStatus(
    String featureId,
    FeatureStatus status,
  ) async {
    await _localDataSource.updateFeatureStatus(featureId, status);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> deleteFeature(String featureId) async {
    await _localDataSource.deleteFeature(featureId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }
}
