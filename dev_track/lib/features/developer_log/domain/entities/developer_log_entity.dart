import 'package:flutter/foundation.dart';

@immutable
class DeveloperLogEntity {
  const DeveloperLogEntity({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.projectColorHex,
    required this.logDate,
    required this.workSummary,
    required this.completedWork,
    required this.problemsEncountered,
    required this.pendingWork,
    required this.timeSpentMinutes,
    this.additionalNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String projectName;
  final String projectColorHex;
  final DateTime logDate;
  final String workSummary;
  final String completedWork;
  final String problemsEncountered;
  final String pendingWork;
  final int timeSpentMinutes;
  final String? additionalNotes;
  final DateTime createdAt;
  final DateTime updatedAt;
}

@immutable
class DeveloperLogInput {
  const DeveloperLogInput({
    required this.projectId,
    required this.logDate,
    required this.workSummary,
    required this.completedWork,
    required this.problemsEncountered,
    required this.pendingWork,
    required this.timeSpentMinutes,
    this.additionalNotes,
  });

  final String projectId;
  final DateTime logDate;
  final String workSummary;
  final String completedWork;
  final String problemsEncountered;
  final String pendingWork;
  final int timeSpentMinutes;
  final String? additionalNotes;
}
