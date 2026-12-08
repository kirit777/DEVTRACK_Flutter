import 'package:dev_track/features/milestones/domain/entities/milestone_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

abstract class MilestoneRepository {
  Stream<List<MilestoneEntity>> watchProjectMilestones(String projectId);
  Future<String> createMilestone(MilestoneInput input);
  Future<void> updateMilestone(String milestoneId, MilestoneInput input);
  Future<void> updateMilestoneStatus(
    String milestoneId,
    MilestoneStatus status,
  );
  Future<void> deleteMilestone(String milestoneId);
}
