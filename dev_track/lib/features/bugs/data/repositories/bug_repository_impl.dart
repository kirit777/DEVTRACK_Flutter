import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/bugs/data/datasources/bug_local_datasource.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/features/bugs/domain/repositories/bug_repository.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

class BugRepositoryImpl implements BugRepository {
  BugRepositoryImpl({
    required BugLocalDataSource localDataSource,
    required RemoteSyncDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final BugLocalDataSource _localDataSource;
  final RemoteSyncDataSource _remoteDataSource;

  @override
  Stream<List<BugEntity>> watchProjectBugs(String projectId) {
    return _localDataSource.watchProjectBugs(projectId);
  }

  @override
  Stream<List<ActivityItemEntity>> watchBugHistory(String bugId) {
    return _localDataSource.watchBugHistory(bugId);
  }

  @override
  Future<String> createBug(BugInput input) async {
    final id = await _localDataSource.createBug(input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
    return id;
  }

  @override
  Future<void> updateBug(String bugId, BugInput input) async {
    await _localDataSource.updateBug(bugId, input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> updateBugStatus(
    String bugId,
    BugStatus status, {
    String? resolutionNotes,
    String? reopenReason,
  }) async {
    await _localDataSource.updateBugStatus(
      bugId,
      status,
      resolutionNotes: resolutionNotes,
      reopenReason: reopenReason,
    );
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> addAttachment(String bugId, String sourceFilePath) async {
    await _localDataSource.addAttachment(bugId, sourceFilePath);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> removeAttachment(String attachmentId) async {
    await _localDataSource.removeAttachment(attachmentId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> deleteBug(String bugId) async {
    await _localDataSource.deleteBug(bugId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }
}
