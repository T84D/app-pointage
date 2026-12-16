import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';
import 'triggers.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Classes, Students, AttendanceSessions, Attendances])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'app_pointage'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) async {
          await migrator.createAll();
          for (final trigger in databaseTriggers) {
            await customStatement(trigger);
          }
        },
        onUpgrade: (migrator, from, to) async {
          throw StateError(
            'No database migration is defined from schema $from to $to.',
          );
        },
        beforeOpen: (_) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
