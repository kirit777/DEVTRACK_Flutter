import 'package:dev_track/features/releases/domain/entities/release_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

abstract class ReleaseRepository {
  Stream<List<ReleaseEntity>> watchProjectReleases(String projectId);
  Future<String> createRelease(ReleaseInput input);
  Future<void> updateRelease(String releaseId, ReleaseInput input);
  Future<void> updateReleaseStatus(String releaseId, ReleaseStatus status);
  Future<void> deleteRelease(String releaseId);
}
