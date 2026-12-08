import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/developer_log/data/datasources/developer_log_local_datasource.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/features/developer_log/domain/repositories/developer_log_repository.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

class DeveloperLogRepositoryImpl implements DeveloperLogRepository {
  DeveloperLogRepositoryImpl({
    required DeveloperLogLocalDataSource localDataSource,
    required RemoteSyncDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final DeveloperLogLocalDataSource _localDataSource;
  final RemoteSyncDataSource _remoteDataSource;

  @override
  Stream<List<DeveloperLogEntity>> watchAllLogs() {
    return _localDataSource.watchAllLogs();
  }

  @override
  Stream<List<ActivityItemEntity>> watchGlobalActivity({int limit = 100}) {
    return _localDataSource.watchGlobalActivity(limit: limit);
  }

  @override
  Future<String> createLog(DeveloperLogInput input) async {
    final id = await _localDataSource.createLog(input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
    return id;
  }

  @override
  Future<void> updateLog(String logId, DeveloperLogInput input) async {
    await _localDataSource.updateLog(logId, input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> deleteLog(String logId) async {
    await _localDataSource.deleteLog(logId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }
}
