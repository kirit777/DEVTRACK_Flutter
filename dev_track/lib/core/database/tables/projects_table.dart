import 'package:drift/drift.dart';
import 'package:dev_track/core/database/tables/project_categories_table.dart';

@TableIndex(name: 'idx_projects_status', columns: {#status})
@TableIndex(name: 'idx_projects_priority', columns: {#priority})
@TableIndex(name: 'idx_projects_category', columns: {#categoryId})
class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text()
      .nullable()
      .references(ProjectCategories, #id, onDelete: KeyAction.setNull)();

  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get iconName => text().withDefault(const Constant('code'))();
  TextColumn get colorHex => text().withDefault(const Constant('#2563EB'))();
  TextColumn get platform => text().withDefault(const Constant('flutter'))();
  TextColumn get languages => text().withDefault(const Constant('[]'))();
  TextColumn get status => text().withDefault(const Constant('planning'))();
  TextColumn get priority => text().withDefault(const Constant('normal'))();

  DateTimeColumn get startDate => dateTime().nullable()();
  DateTimeColumn get expectedCompletionDate => dateTime().nullable()();
  DateTimeColumn get actualCompletionDate => dateTime().nullable()();

  TextColumn get githubUrl => text().nullable()();
  TextColumn get liveUrl => text().nullable()();
  TextColumn get clientName => text().nullable()();
  TextColumn get additionalInfo => text().nullable()();

  // Progress configuration
  TextColumn get progressStrategy =>
      text().withDefault(const Constant('weighted'))();
  RealColumn get manualProgress => real().nullable()();
  RealColumn get milestoneWeight => real().withDefault(const Constant(0.4))();
  RealColumn get featureWeight => real().withDefault(const Constant(0.35))();
  RealColumn get taskWeight => real().withDefault(const Constant(0.25))();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  // Cloud Sync Metadata
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get remoteId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
