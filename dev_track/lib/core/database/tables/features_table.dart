import 'package:drift/drift.dart';
import 'package:dev_track/core/database/tables/projects_table.dart';

@TableIndex(name: 'idx_features_project', columns: {#projectId})
@TableIndex(name: 'idx_features_status', columns: {#status})
class Features extends Table {
  TextColumn get id => text()();
  TextColumn get projectId =>
      text().references(Projects, #id, onDelete: KeyAction.cascade)();
  TextColumn get releaseId => text().nullable()();
  TextColumn get milestoneId => text().nullable()();

  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('upcoming'))();
  TextColumn get priority => text().withDefault(const Constant('normal'))();

  RealColumn get estimatedEffortHours => real().nullable()();
  RealColumn get actualEffortHours => real().nullable()();
  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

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
