import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

abstract class BugRepository {
  Stream<List<BugEntity>> watchProjectBugs(String projectId);
  Stream<List<ActivityItemEntity>> watchBugHistory(String bugId);

  Future<String> createBug(BugInput input);
  Future<void> updateBug(String bugId, BugInput input);
  Future<void> updateBugStatus(
    String bugId,
    BugStatus status, {
    String? resolutionNotes,
    String? reopenReason,
  });
  Future<void> addAttachment(String bugId, String sourceFilePath);
  Future<void> removeAttachment(String attachmentId);
  Future<void> deleteBug(String bugId);
}
