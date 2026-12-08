import 'package:drift/drift.dart';
import 'package:dev_track/core/database/tables/projects_table.dart';

@TableIndex(name: 'idx_dev_logs_project', columns: {#projectId})
@TableIndex(name: 'idx_dev_logs_date', columns: {#logDate})
class DeveloperLogs extends Table {
  TextColumn get id => text()();
  TextColumn get projectId =>
      text().references(Projects, #id, onDelete: KeyAction.cascade)();

  DateTimeColumn get logDate => dateTime()();
  TextColumn get workSummary => text()();
  TextColumn get completedWork => text().withDefault(const Constant(''))();
  TextColumn get problemsEncountered => text().withDefault(const Constant(''))();
  TextColumn get pendingWork => text().withDefault(const Constant(''))();
  IntColumn get timeSpentMinutes => integer().withDefault(const Constant(0))();
  TextColumn get additionalNotes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get remoteId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}