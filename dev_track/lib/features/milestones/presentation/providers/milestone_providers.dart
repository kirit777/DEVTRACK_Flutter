import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/milestones/data/datasources/milestone_local_datasource.dart';
import 'package:dev_track/features/milestones/data/repositories/milestone_repository_impl.dart';
import 'package:dev_track/features/milestones/domain/entities/milestone_entity.dart';
import 'package:dev_track/features/milestones/domain/repositories/milestone_repository.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

final milestoneLocalDataSourceProvider =
    Provider<MilestoneLocalDataSource>((ref) {
  return MilestoneLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(uuidProvider),
  );
});

final milestoneRepositoryProvider = Provider<MilestoneRepository>((ref) {
  return MilestoneRepositoryImpl(
    localDataSource: ref.watch(milestoneLocalDataSourceProvider),
    remoteDataSource: ref.watch(remoteSyncDataSourceProvider),
  );
});

final projectMilestonesStreamProvider =
    StreamProvider.family<List<MilestoneEntity>, String>((ref, projectId) {
  return ref
      .watch(milestoneRepositoryProvider)
      .watchProjectMilestones(projectId);
});

class MilestoneActionsController {
  MilestoneActionsController(this._repo);

  final MilestoneRepository _repo;

  Future<String> createMilestone(MilestoneInput input) =>
      _repo.createMilestone(input);
  Future<void> updateMilestone(String id, MilestoneInput input) =>
      _repo.updateMilestone(id, input);
  Future<void> updateStatus(String id, MilestoneStatus status) =>
      _repo.updateMilestoneStatus(id, status);
  Future<void> deleteMilestone(String id) => _repo.deleteMilestone(id);
}

final milestoneActionsProvider = Provider<MilestoneActionsController>((ref) {
  return MilestoneActionsController(ref.watch(milestoneRepositoryProvider));
});
