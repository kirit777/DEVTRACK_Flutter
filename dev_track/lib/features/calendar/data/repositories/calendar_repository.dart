import 'package:drift/drift.dart';

import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/features/calendar/domain/entities/calendar_event_entity.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class CalendarRepository {
  CalendarRepository(this._db);

  final AppDatabase _db;

  Future<List<CalendarEventEntity>> getAllCalendarEvents() async {
    final projectRows = await (_db.select(_db.projects)
          ..where((t) => t.isDeleted.equals(false)))
        .get();
    final projectNames = {for (final p in projectRows) p.id: p.name};

    final events = <CalendarEventEntity>[];

    // 1. Project target dates
    for (final p in projectRows) {
      if (p.expectedCompletionDate != null &&
          p.status != ProjectStatus.archived.value) {
        final completed = p.status == ProjectStatus.completed.value;
        events.add(
          CalendarEventEntity(
            id: p.id,
            projectId: p.id,
            projectName: p.name,
            title: 'Project Target: ${p.name}',
            kind: CalendarEventKind.projectTarget,
            date: p.expectedCompletionDate!,
            isCompleted: completed,
            isOverdue: AppDateUtils.isOverdue(
              p.expectedCompletionDate,
              isCompleted: completed,
            ),
            subtitle: 'Status: ${ProjectStatus.fromValue(p.status).label}',
          ),
        );
      }
    }

    // 2. Task deadlines
    final tasks = await (_db.select(_db.tasks)
          ..where((t) => t.isDeleted.equals(false) & t.dueDate.isNotNull()))
        .get();
    for (final t in tasks) {
      final completed = t.status == TaskStatus.completed.value ||
          t.status == TaskStatus.cancelled.value;
      events.add(
        CalendarEventEntity(
          id: t.id,
          projectId: t.projectId,
          projectName: projectNames[t.projectId] ?? 'Project',
          title: t.title,
          kind: CalendarEventKind.taskDeadline,
          date: t.dueDate!,
          isCompleted: completed,
          isOverdue: AppDateUtils.isOverdue(t.dueDate, isCompleted: completed),
          subtitle: 'Task • ${TaskStatus.fromValue(t.status).label}',
        ),
      );
    }

    // 3. Feature deadlines
    final features = await (_db.select(_db.features)
          ..where((f) => f.isDeleted.equals(false) & f.dueDate.isNotNull()))
        .get();
    for (final f in features) {
      final completed = f.status == FeatureStatus.completed.value ||
          f.status == FeatureStatus.cancelled.value;
      events.add(
        CalendarEventEntity(
          id: f.id,
          projectId: f.projectId,
          projectName: projectNames[f.projectId] ?? 'Project',
          title: f.title,
          kind: CalendarEventKind.featureDeadline,
          date: f.dueDate!,
          isCompleted: completed,
          isOverdue: AppDateUtils.isOverdue(f.dueDate, isCompleted: completed),
          subtitle: 'Feature • ${FeatureStatus.fromValue(f.status).label}',
        ),
      );
    }

    // 4. Milestone target dates
    final milestones = await (_db.select(_db.milestones)
          ..where((m) => m.isDeleted.equals(false) & m.targetDate.isNotNull()))
        .get();
    for (final m in milestones) {
      final completed = m.status == MilestoneStatus.completed.value;
      events.add(
        CalendarEventEntity(
          id: m.id,
          projectId: m.projectId,
          projectName: projectNames[m.projectId] ?? 'Project',
          title: m.title,
          kind: CalendarEventKind.milestoneTarget,
          date: m.targetDate!,
          isCompleted: completed,
          isOverdue:
              AppDateUtils.isOverdue(m.targetDate, isCompleted: completed),
          subtitle: 'Milestone • ${MilestoneStatus.fromValue(m.status).label}',
        ),
      );
    }

    // 5. Developer log entries
    final logs = await (_db.select(_db.developerLogs)
          ..where((l) => l.isDeleted.equals(false)))
        .get();
    for (final l in logs) {
      events.add(
        CalendarEventEntity(
          id: l.id,
          projectId: l.projectId,
          projectName: projectNames[l.projectId] ?? 'Project',
          title: l.workSummary,
          kind: CalendarEventKind.developerLog,
          date: l.logDate,
          isCompleted: true,
          isOverdue: false,
          subtitle:
              'Logged ${AppFormatUtils.formatDurationMinutes(l.timeSpentMinutes)}',
        ),
      );
    }

    events.sort((a, b) => a.date.compareTo(b.date));
    return events;
  }
}
