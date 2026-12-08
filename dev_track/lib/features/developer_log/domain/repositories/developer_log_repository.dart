import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

abstract class DeveloperLogRepository {
  Stream<List<DeveloperLogEntity>> watchAllLogs();
  Stream<List<ActivityItemEntity>> watchGlobalActivity({int limit = 100});
  Future<String> createLog(DeveloperLogInput input);
  Future<void> updateLog(String logId, DeveloperLogInput input);
  Future<void> deleteLog(String logId);
}
