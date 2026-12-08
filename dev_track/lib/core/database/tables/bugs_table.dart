import 'package:drift/drift.dart';
import 'package:dev_track/core/database/tables/projects_table.dart';

@TableIndex(name: 'idx_bugs_project', columns: {#projectId})
@TableIndex(name: 'idx_bugs_status', columns: {#status})
@TableIndex(name: 'idx_bugs_severity', columns: {#severity})
class Bugs extends Table {
  TextColumn get id => text()();
  TextColumn get projectId =>
      text().references(Projects, #id, onDelete: KeyAction.cascade)();
  TextColumn get featureId => text().nullable()();
  TextColumn get releaseId => text().nullable()();

  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get stepsToReproduce => text().withDefault(const Constant(''))();
  TextColumn get expectedResult => text().withDefault(const Constant(''))();
  TextColumn get actualResult => text().withDefault(const Constant(''))();

  TextColumn get severity => text().withDefault(const Constant('medium'))();
  TextColumn get priority => text().withDefault(const Constant('normal'))();
  TextColumn get status => text().withDefault(const Constant('open'))();

  TextColumn get affectedVersion => text().nullable()();
  TextColumn get resolutionNotes => text().nullable()();

  DateTimeColumn get reportedAt => dateTime()();
  DateTimeColumn get fixedAt => dateTime().nullable()();
  DateTimeColumn get verifiedAt => dateTime().nullable()();
  IntColumn get reopenedCount => integer().withDefault(const Constant(0))();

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