import 'package:flutter/foundation.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

@immutable
class BugAttachmentItem {
  const BugAttachmentItem({
    required this.id,
    required this.fileName,
    required this.filePath,
    this.mimeType,
    required this.fileSizeBytes,
    required this.createdAt,
  });

  final String id;
  final String fileName;
  final String filePath;
  final String? mimeType;
  final int fileSizeBytes;
  final DateTime createdAt;
}

@immutable
class BugEntity {
  const BugEntity({
    required this.id,
    required this.projectId,
    this.featureId,
    this.featureTitle,
    this.releaseId,
    this.releaseVersion,
    required this.title,
    required this.description,
    required this.stepsToReproduce,
    required this.expectedResult,
    required this.actualResult,
    required this.severity,
    required this.priority,
    required this.status,
    this.affectedVersion,
    this.resolutionNotes,
    required this.reportedAt,
    this.fixedAt,
    this.verifiedAt,
    required this.reopenedCount,
    required this.attachments,
    required this.linkedTasksCount,
    required this.createdAt,
    required this.updatedAt,
    this.archivedAt,
  });

  final String id;
  final String projectId;
  final String? featureId;
  final String? featureTitle;
  final String? releaseId;
  final String? releaseVersion;
  final String title;
  final String description;
  final String stepsToReproduce;
  final String expectedResult;
  final String actualResult;
  final BugSeverity severity;
  final BugPriority priority;
  final BugStatus status;
  final String? affectedVersion;
  final String? resolutionNotes;
  final DateTime reportedAt;
  final DateTime? fixedAt;
  final DateTime? verifiedAt;
  final int reopenedCount;
  final List<BugAttachmentItem> attachments;
  final int linkedTasksCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? archivedAt;

  bool get isOpenState =>
      status == BugStatus.open ||
      status == BugStatus.inProgress ||
      status == BugStatus.reopened;

  bool get isResolved => status.isResolved;

  Duration? get resolutionDuration {
    if (fixedAt == null) return null;
    final diff = fixedAt!.difference(reportedAt);
    return diff.isNegative ? Duration.zero : diff;
  }

  String? get formattedResolutionTime {
    final duration = resolutionDuration;
    if (duration == null) return null;
    if (duration.inMinutes < 1) return '< 1m';
    if (duration.inHours < 1) return '${duration.inMinutes}m';
    if (duration.inDays < 1) {
      final mins = duration.inMinutes % 60;
      return mins == 0 ? '${duration.inHours}h' : '${duration.inHours}h ${mins}m';
    }
    final hours = duration.inHours % 24;
    return hours == 0 ? '${duration.inDays}d' : '${duration.inDays}d ${hours}h';
  }
}

@immutable
class ProjectBugStats {
  const ProjectBugStats({
    required this.totalBugs,
    required this.openBugs,
    required this.inProgressBugs,
    required this.fixedBugs,
    required this.verifiedBugs,
    required this.reopenedBugs,
    required this.criticalBugs,
    this.averageResolutionDuration,
  });

  final int totalBugs;
  final int openBugs;
  final int inProgressBugs;
  final int fixedBugs;
  final int verifiedBugs;
  final int reopenedBugs;
  final int criticalBugs;
  final Duration? averageResolutionDuration;

  int get totalResolvedCount => fixedBugs + verifiedBugs;

  String get formattedAverageResolutionTime {
    final d = averageResolutionDuration;
    if (d == null) return '—';
    if (d.inMinutes < 1) return '< 1m';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) {
      final mins = d.inMinutes % 60;
      return mins == 0 ? '${d.inHours}h' : '${d.inHours}h ${mins}m';
    }
    final hours = d.inHours % 24;
    return hours == 0 ? '${d.inDays}d' : '${d.inDays}d ${hours}h';
  }
}

enum BugHistoryCategory {
  reportedToday('Bugs Reported Today'),
  fixedToday('Bugs Fixed Today'),
  fixedThisWeek('Bugs Fixed This Week'),
  fixedThisMonth('Bugs Fixed This Month'),
  previouslyFixed('Previously Fixed Bugs'),
  reopened('Reopened Bugs');

  const BugHistoryCategory(this.label);
  final String label;
}

@immutable
class BugDateHistoryGroup {
  const BugDateHistoryGroup({
    required this.category,
    required this.bugs,
  });

  final BugHistoryCategory category;
  final List<BugEntity> bugs;
}

@immutable
class BugInput {
  const BugInput({
    required this.projectId,
    required this.title,
    required this.description,
    required this.stepsToReproduce,
    required this.expectedResult,
    required this.actualResult,
    required this.severity,
    required this.priority,
    required this.status,
    this.featureId,
    this.releaseId,
    this.affectedVersion,
    this.resolutionNotes,
    this.reportedAt,
    this.pendingAttachmentPaths = const <String>[],
  });

  final String projectId;
  final String title;
  final String description;
  final String stepsToReproduce;
  final String expectedResult;
  final String actualResult;
  final BugSeverity severity;
  final BugPriority priority;
  final BugStatus status;
  final String? featureId;
  final String? releaseId;
  final String? affectedVersion;
  final String? resolutionNotes;
  final DateTime? reportedAt;
  final List<String> pendingAttachmentPaths;
}
