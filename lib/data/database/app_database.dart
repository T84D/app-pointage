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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) async {
          await migrator.createAll();
          await _createStudentDetails();
          for (final trigger in databaseTriggers) {
            await customStatement(trigger);
          }
        },
        onUpgrade: (migrator, from, to) async {
          if (from < 2) await _createStudentDetails();
        },
        beforeOpen: (_) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _createStudentDetails() => customStatement('''
    CREATE TABLE IF NOT EXISTS StudentDetails (
      student_id INTEGER PRIMARY KEY
        REFERENCES Students(id) ON DELETE CASCADE,
      date_of_birth TEXT CHECK (
        date_of_birth IS NULL OR (
          length(date_of_birth) = 10
          AND date_of_birth GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(date_of_birth) IS NOT NULL
        )
      ),
      address TEXT CHECK (address IS NULL OR length(address) <= 500),
      postal_code TEXT CHECK (postal_code IS NULL OR length(postal_code) <= 20),
      city TEXT CHECK (city IS NULL OR length(city) <= 100),
      phone TEXT CHECK (phone IS NULL OR length(phone) <= 50),
      email TEXT CHECK (email IS NULL OR length(email) <= 254),
      status TEXT CHECK (status IS NULL OR length(status) <= 100)
    )
  ''');
}
