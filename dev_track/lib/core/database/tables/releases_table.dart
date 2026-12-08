import 'package:drift/drift.dart';
import 'package:dev_track/core/database/tables/projects_table.dart';

@TableIndex(name: 'idx_releases_project', columns: {#projectId})
class Releases extends Table {
  TextColumn get id => text()();
  TextColumn get projectId =>
      text().references(Projects, #id, onDelete: KeyAction.cascade)();

  TextColumn get versionNumber => text()();
  TextColumn get buildNumber => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get releaseDate => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('draft'))();

  TextColumn get newFeatures => text().withDefault(const Constant(''))();
  TextColumn get bugFixes => text().withDefault(const Constant(''))();
  TextColumn get improvements => text().withDefault(const Constant(''))();
  TextColumn get breakingChanges => text().withDefault(const Constant(''))();
  TextColumn get releaseNotes => text().withDefault(const Constant(''))();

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