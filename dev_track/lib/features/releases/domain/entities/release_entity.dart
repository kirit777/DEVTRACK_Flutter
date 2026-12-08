import 'package:flutter/foundation.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

@immutable
class ReleaseEntity {
  const ReleaseEntity({
    required this.id,
    required this.projectId,
    required this.versionNumber,
    this.buildNumber,
    required this.title,
    this.releaseDate,
    required this.status,
    required this.newFeatures,
    required this.bugFixes,
    required this.improvements,
    required this.breakingChanges,
    required this.releaseNotes,
    required this.associatedFeatureIds,
    required this.associatedFeatureTitles,
    required this.associatedBugIds,
    required this.associatedBugTitles,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String versionNumber;
  final String? buildNumber;
  final String title;
  final DateTime? releaseDate;
  final ReleaseStatus status;
  final String newFeatures;
  final String bugFixes;
  final String improvements;
  final String breakingChanges;
  final String releaseNotes;
  final List<String> associatedFeatureIds;
  final List<String> associatedFeatureTitles;
  final List<String> associatedBugIds;
  final List<String> associatedBugTitles;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get formattedVersionLabel =>
      (buildNumber != null && buildNumber!.trim().isNotEmpty)
          ? 'v$versionNumber ($buildNumber)'
          : 'v$versionNumber';
}

@immutable
class ReleaseInput {
  const ReleaseInput({
    required this.projectId,
    required this.versionNumber,
    this.buildNumber,
    required this.title,
    this.releaseDate,
    required this.status,
    required this.newFeatures,
    required this.bugFixes,
    required this.improvements,
    required this.breakingChanges,
    required this.releaseNotes,
    this.featureIds = const <String>[],
    this.bugIds = const <String>[],
  });

  final String projectId;
  final String versionNumber;
  final String? buildNumber;
  final String title;
  final DateTime? releaseDate;
  final ReleaseStatus status;
  final String newFeatures;
  final String bugFixes;
  final String improvements;
  final String breakingChanges;
  final String releaseNotes;
  final List<String> featureIds;
  final List<String> bugIds;
}
