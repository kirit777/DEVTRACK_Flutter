import 'package:dev_track/data/datasources/remote/remote_sync_datasource.dart';
import 'package:dev_track/features/milestones/data/datasources/milestone_local_datasource.dart';
import 'package:dev_track/features/milestones/domain/entities/milestone_entity.dart';
import 'package:dev_track/features/milestones/domain/repositories/milestone_repository.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class MilestoneRepositoryImpl implements MilestoneRepository {
  MilestoneRepositoryImpl({
    required MilestoneLocalDataSource localDataSource,
    required RemoteSyncDataSource remoteDataSource,
  })  : _localDataSource = localDataSource,
        _remoteDataSource = remoteDataSource;

  final MilestoneLocalDataSource _localDataSource;
  final RemoteSyncDataSource _remoteDataSource;

  @override
  Stream<List<MilestoneEntity>> watchProjectMilestones(String projectId) {
    return _localDataSource.watchProjectMilestones(projectId);
  }

  @override
  Future<String> createMilestone(MilestoneInput input) async {
    final id = await _localDataSource.createMilestone(input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
    return id;
  }

  @override
  Future<void> updateMilestone(
    String milestoneId,
    MilestoneInput input,
  ) async {
    await _localDataSource.updateMilestone(milestoneId, input);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> updateMilestoneStatus(
    String milestoneId,
    MilestoneStatus status,
  ) async {
    await _localDataSource.updateMilestoneStatus(milestoneId, status);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }

  @override
  Future<void> deleteMilestone(String milestoneId) async {
    await _localDataSource.deleteMilestone(milestoneId);
    if (_remoteDataSource.isEnabled) {
      await _remoteDataSource.pushPendingChanges();
    }
  }
}
