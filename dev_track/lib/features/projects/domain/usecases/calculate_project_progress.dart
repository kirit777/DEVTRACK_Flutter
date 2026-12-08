import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/shared/enums/project_enums.dart';

class CalculateProjectProgress {
  const CalculateProjectProgress();

  double calculate({
    required ProgressStrategy strategy,
    required ProjectStatus status,
    double? manualProgress,
    required int completedMilestones,
    required int totalMilestones,
    required int completedFeatures,
    required int totalFeatures,
    required int completedTasks,
    required int totalTasks,
    double milestoneWeight = 0.4,
    double featureWeight = 0.35,
    double taskWeight = 0.25,
  }) {
    if (strategy == ProgressStrategy.manual) {
      return (manualProgress ?? (status == ProjectStatus.completed ? 100.0 : 0.0))
          .clamp(0.0, 100.0);
    }

    if (strategy == ProgressStrategy.milestonesOnly) {
      if (totalMilestones <= 0) {
        return status == ProjectStatus.completed ? 100.0 : 0.0;
      }
      return ((completedMilestones / totalMilestones) * 100.0).clamp(0.0, 100.0);
    }

    if (strategy == ProgressStrategy.featuresAndTasks) {
      return _weightedRatio(
        ratiosWithWeights: [
          if (totalFeatures > 0) (completedFeatures / totalFeatures, 0.5),
          if (totalTasks > 0) (completedTasks / totalTasks, 0.5),
        ],
        fallbackCompleted: status == ProjectStatus.completed,
      );
    }

    // Default: ProgressStrategy.weighted
    return _weightedRatio(
      ratiosWithWeights: [
        if (totalMilestones > 0)
          (completedMilestones / totalMilestones, milestoneWeight.clamp(0.0, 1.0)),
        if (totalFeatures > 0)
          (completedFeatures / totalFeatures, featureWeight.clamp(0.0, 1.0)),
        if (totalTasks > 0)
          (completedTasks / totalTasks, taskWeight.clamp(0.0, 1.0)),
      ],
      fallbackCompleted: status == ProjectStatus.completed,
    );
  }

  double _weightedRatio({
    required List<(double ratio, double weight)> ratiosWithWeights,
    required bool fallbackCompleted,
  }) {
    if (ratiosWithWeights.isEmpty) {
      return fallbackCompleted ? 100.0 : 0.0;
    }

    final totalWeight =
        ratiosWithWeights.fold<double>(0.0, (sum, entry) => sum + entry.$2);

    if (totalWeight <= 0) {
      final avg = ratiosWithWeights.fold<double>(0.0, (sum, e) => sum + e.$1) /
          ratiosWithWeights.length;
      return (avg * 100.0).clamp(0.0, 100.0);
    }

    final weightedSum = ratiosWithWeights.fold<double>(
      0.0,
      (sum, entry) => sum + (entry.$1 * (entry.$2 / totalWeight)),
    );

    return (weightedSum * 100.0).clamp(0.0, 100.0);
  }

  int computeDevelopmentDays({
    required DateTime createdAt,
    DateTime? startDate,
    DateTime? actualCompletionDate,
    DateTime? now,
  }) {
    final effectiveStart = startDate ?? createdAt;
    final effectiveEnd = actualCompletionDate ?? (now ?? DateTime.now());
    if (effectiveEnd.isBefore(effectiveStart)) return 1;
    return AppDateUtils.inclusiveDaysBetween(effectiveStart, effectiveEnd);
  }
}
