import 'package:drift/drift.dart';
import 'package:dev_track/core/database/tables/projects_table.dart';

@TableIndex(name: 'idx_notes_project', columns: {#projectId})
@TableIndex(name: 'idx_notes_category', columns: {#category})
class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get projectId =>
      text().references(Projects, #id, onDelete: KeyAction.cascade)();
  TextColumn get featureId => text().nullable()();

  TextColumn get title => text()();
  TextColumn get content => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant('general'))();
  TextColumn get tags => text().withDefault(const Constant('[]'))();
  TextColumn get codeLanguage => text().nullable()();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();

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