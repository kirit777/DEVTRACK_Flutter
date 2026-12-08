import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/database/tables/activity_history_table.dart';
import 'package:dev_track/core/database/tables/attachments_table.dart';
import 'package:dev_track/core/database/tables/bugs_table.dart';
import 'package:dev_track/core/database/tables/developer_logs_table.dart';
import 'package:dev_track/core/database/tables/features_table.dart';
import 'package:dev_track/core/database/tables/milestones_table.dart';
import 'package:dev_track/core/database/tables/notes_table.dart';
import 'package:dev_track/core/database/tables/project_categories_table.dart';
import 'package:dev_track/core/database/tables/project_technologies_table.dart';
import 'package:dev_track/core/database/tables/projects_table.dart';
import 'package:dev_track/core/database/tables/releases_table.dart';
import 'package:dev_track/core/database/tables/tasks_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    ProjectCategories,
    Projects,
    ProjectTechnologies,
    Features,
    Bugs,
    Tasks,
    Notes,
    Milestones,
    DeveloperLogs,
    Releases,
    Attachments,
    ActivityHistory,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => AppConstants.databaseSchemaVersion;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _seedDefaultCategories();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Future schema migrations will be handled cleanly here.
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _seedDefaultCategories() async {
    const uuid = Uuid();
    final now = DateTime.now();
    final defaults = [
      ('Mobile App', 'mobile-app', 'smartphone', '#2563EB', 1),
      ('Web Application', 'web-app', 'globe', '#0891B2', 2),
      ('Backend & API', 'backend-api', 'server', '#059669', 3),
      ('Developer Tool & CLI', 'dev-tool', 'terminal', '#7C3AED', 4),
      ('Desktop Software', 'desktop', 'monitor', '#D97706', 5),
      ('Library & SDK', 'library-sdk', 'package', '#EC4899', 6),
      ('Game Development', 'game-dev', 'gamepad', '#EF4444', 7),
      ('Other', 'other', 'folder', '#64748B', 8),
    ];

    await batch((batch) {
      batch.insertAll(
        projectCategories,
        defaults
            .map(
              (item) => ProjectCategoriesCompanion.insert(
                id: uuid.v4(),
                name: item.$1,
                slug: item.$2,
                iconName: Value(item.$3),
                colorHex: Value(item.$4),
                sortOrder: Value(item.$5),
                isSystem: const Value(true),
                createdAt: now,
                updatedAt: now,
              ),
            )
            .toList(),
      );
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, AppConstants.databaseFileName));
    return NativeDatabase.createInBackground(file);
  });
}