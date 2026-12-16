import 'dart:convert';

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/repositories/drift_student_repository.dart';
import 'package:app_pointage/features/import_export/application/csv_import_models.dart';
import 'package:app_pointage/features/import_export/application/student_csv_import.dart';
import 'package:app_pointage/features/import_export/application/student_csv_parser.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const time = '2026-12-16T08:30:00.000Z';

void main() {
  late AppDatabase db;
  late StudentCsvImport importer;
  late int classId;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    importer = StudentCsvImport(
        db, DriftStudentRepository(db), const StudentCsvParser());
    classId = await db.into(db.classes).insert(
        ClassesCompanion.insert(name: 'A', nameKey: 'a', createdAtUtc: time));
  });
  tearDown(() => db.close());

  Matcher failure(ImportFailure failure) => throwsA(isA<ImportException>()
      .having((error) => error.failure, 'failure', failure));
  Future<void> student(String last, String first,
      {String? id, bool archived = false}) async {
    await db.into(db.students).insert(StudentsCompanion.insert(
          classId: classId,
          lastName: last,
          firstName: first,
          externalId: Value(id),
          createdAtUtc: time,
          archivedAtUtc: Value(archived ? time : null),
        ));
  }

  Future<void> openSession() async {
    await db
        .into(db.attendanceSessions)
        .insert(AttendanceSessionsCompanion.insert(
          classId: classId,
          classNameSnapshot: 'A',
          sessionDate: '2026-12-16',
          startedAtUtc: time,
          status: 'open',
        ));
  }

  test(
      'preview classifies rejected rows, existing and file IDs and potential homonyms without writes',
      () async {
    await student('Martin', 'Alex', id: 'existing', archived: true);
    await student('Dupont', 'Lou');
    final bytes = utf8.encode('nom;prenom;identifiant\n'
        'X;Y;existing\nA;B;123\nC;D;123\nDupont;Lou;\nE;F;\nE;F;\n;Sam;');
    final preview = await importer.preview(classId, bytes);
    expect(preview.rows.map((r) => r.status), [
      ImportRowStatus.duplicateId,
      ImportRowStatus.valid,
      ImportRowStatus.duplicateFileId,
      ImportRowStatus.potentialDuplicate,
      ImportRowStatus.valid,
      ImportRowStatus.potentialDuplicate,
      ImportRowStatus.rejected,
    ]);
    expect(preview.rows[1].message, contains('Identifiant répété'));
    expect((await db.select(db.students).get()).length, 2);
    await expectLater(
      importer.import(preview: preview, bytes: bytes, selectedLines: {3, 4}),
      failure(ImportFailure.stalePreview),
    );
    await importer
        .import(preview: preview, bytes: bytes, selectedLines: {4, 5, 6});
    expect((await db.select(db.students).get()).length, 5);
  });

  test(
      'refuses open session and archived class at preview and rechecks on confirmation',
      () async {
    final bytes = utf8.encode('nom;prenom\nMartin;Alex');
    final preview = await importer.preview(classId, bytes);
    await openSession();
    await expectLater(
        importer.preview(classId, bytes), failure(ImportFailure.openSession));
    await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {2}),
        failure(ImportFailure.openSession));
    expect(await db.select(db.students).get(), isEmpty);
    await db.delete(db.attendanceSessions).go();
    await (db.update(db.classes)..where((c) => c.id.equals(classId)))
        .write(const ClassesCompanion(archivedAtUtc: Value(time)));
    await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {2}),
        failure(ImportFailure.classUnavailable));
  });

  test(
      'rejects stale previews and cannot import conflicting or unpreviewed lines',
      () async {
    final bytes =
        utf8.encode('nom;prenom;identifiant\nMartin;Alex;123\nLou;Sam;456');
    final preview = await importer.preview(classId, bytes);
    await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {99}),
        failure(ImportFailure.stalePreview));
    await student('Nouveau', 'Nom', id: '456');
    await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {2, 3}),
        failure(ImportFailure.stalePreview));
    expect((await db.select(db.students).get()).length, 1);
  });

  test('rolls back all rows when a later insert fails', () async {
    final bytes = utf8.encode('nom;prenom\nMartin;Alex\nRefus;Lou');
    final preview = await importer.preview(classId, bytes);
    await db.customStatement(
        "CREATE TRIGGER test_import_failure BEFORE INSERT ON Students WHEN NEW.last_name = 'Refus' BEGIN SELECT RAISE(ABORT, 'test_failure'); END");
    await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {2, 3}),
        throwsA(anything));
    expect(await db.select(db.students).get(), isEmpty);
  });
}
