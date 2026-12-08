import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/models/activity_item_entity.dart';

abstract class FeatureRepository {
  Stream<List<FeatureEntity>> watchProjectFeatures(String projectId);
  Stream<List<ActivityItemEntity>> watchFeatureHistory(String featureId);
  Future<String> createFeature(FeatureInput input);
  Future<void> updateFeature(String featureId, FeatureInput input);
  Future<void> updateFeatureStatus(String featureId, FeatureStatus status);
  Future<void> deleteFeature(String featureId);
}
