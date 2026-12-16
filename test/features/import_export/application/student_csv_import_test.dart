import 'dart:convert';

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/repositories/drift_student_repository.dart';
import 'package:app_pointage/features/import_export/application/csv_import_models.dart';
import 'package:app_pointage/features/import_export/application/student_csv_import.dart';
import 'package:app_pointage/features/import_export/application/student_csv_parser.dart';
import 'package:drift/drift.dart' hide isNull;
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
      db,
      DriftStudentRepository(db),
      const StudentCsvParser(),
    );
    classId = await db
        .into(db.classes)
        .insert(
          ClassesCompanion.insert(name: 'A', nameKey: 'a', createdAtUtc: time),
        );
  });
  tearDown(() => db.close());

  Matcher failure(ImportFailure failure) => throwsA(
    isA<ImportException>().having((error) => error.failure, 'failure', failure),
  );
  Future<void> student(
    String last,
    String first, {
    String? id,
    bool archived = false,
  }) async {
    await db
        .into(db.students)
        .insert(
          StudentsCompanion.insert(
            classId: classId,
            lastName: last,
            firstName: first,
            externalId: Value(id),
            createdAtUtc: time,
            archivedAtUtc: Value(archived ? time : null),
          ),
        );
  }

  Future<void> openSession() async {
    await db
        .into(db.attendanceSessions)
        .insert(
          AttendanceSessionsCompanion.insert(
            classId: classId,
            classNameSnapshot: 'A',
            sessionDate: '2026-12-16',
            startedAtUtc: time,
            status: 'open',
          ),
        );
  }

  test('preview classifies rejected rows, existing and file IDs and potential homonyms without writes', () async {
    await student('Martin', 'Alex', id: 'existing', archived: true);
    await student('Dupont', 'Lou');
    final bytes = utf8.encode(
      'nom;prenom;identifiant\n'
      'X;Y;existing\nA;B;123\nC;D;123\nDupont;Lou;\nE;F;\nE;F;\n;Sam;',
    );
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
    await importer.import(
      preview: preview,
      bytes: bytes,
      selectedLines: {4, 5, 6},
    );
    expect((await db.select(db.students).get()).length, 5);
  });

  test(
    'detects existing and file homonyms regardless of Unicode case',
    () async {
      await student('Martin', 'Alex');
      final bytes = utf8.encode(
        'nom;prenom\nMARTIN;aLEX\nStraße;LÉA\nSTRASSE;Léa',
      );
      final preview = await importer.preview(classId, bytes);
      expect(preview.rows.map((row) => row.status), [
        ImportRowStatus.potentialDuplicate,
        ImportRowStatus.valid,
        ImportRowStatus.potentialDuplicate,
      ]);
    },
  );

  test('matches legacy class keys and refuses ambiguous class names', () async {
    await db
        .into(db.classes)
        .insert(
          ClassesCompanion.insert(
            name: 'Straße',
            nameKey: 'straße',
            createdAtUtc: time,
          ),
        );
    final bytes = utf8.encode('nom;prenom;classe\nMARTIN;Alex;STRASSE');
    const mapping = CsvColumnMapping(lastName: 0, firstName: 1, className: 2);
    final preview = await importer.preview(null, bytes, mapping: mapping);
    expect(preview.rows.single.targetClassId, isA<int>());
    expect(preview.rows.single.targetClassName, 'STRASSE');
    await db
        .into(db.classes)
        .insert(
          ClassesCompanion.insert(
            name: 'STRASSE',
            nameKey: 'strasse',
            createdAtUtc: time,
          ),
        );
    await expectLater(
      importer.preview(null, bytes, mapping: mapping),
      failure(ImportFailure.ambiguousClass),
    );
    await expectLater(
      importer.import(preview: preview, bytes: bytes, selectedLines: {2}),
      failure(ImportFailure.ambiguousClass),
    );
    expect(await db.select(db.students).get(), isEmpty);
    expect((await db.select(db.classes).get()).length, 3);
  });

  test('refuses open session and archived class at preview and rechecks on confirmation', () async {
    final bytes = utf8.encode('nom;prenom\nMartin;Alex');
    final preview = await importer.preview(classId, bytes);
    await openSession();
    await expectLater(
      importer.preview(classId, bytes),
      failure(ImportFailure.openSession),
    );
    await expectLater(
      importer.import(preview: preview, bytes: bytes, selectedLines: {2}),
      failure(ImportFailure.openSession),
    );
    expect(await db.select(db.students).get(), isEmpty);
    await db.delete(db.attendanceSessions).go();
    await (db.update(db.classes)..where((c) => c.id.equals(classId))).write(
      const ClassesCompanion(archivedAtUtc: Value(time)),
    );
    await expectLater(
      importer.import(preview: preview, bytes: bytes, selectedLines: {2}),
      failure(ImportFailure.classUnavailable),
    );
  });

  test(
    'rejects stale previews and cannot import conflicting or unpreviewed lines',
    () async {
      final bytes = utf8.encode(
        'nom;prenom;identifiant\nMartin;Alex;123\nLou;Sam;456',
      );
      final preview = await importer.preview(classId, bytes);
      await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {99}),
        failure(ImportFailure.stalePreview),
      );
      await student('Nouveau', 'Nom', id: '456');
      await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {2, 3}),
        failure(ImportFailure.stalePreview),
      );
      expect((await db.select(db.students).get()).length, 1);
    },
  );

  test('rolls back all rows when a later insert fails', () async {
    final bytes = utf8.encode('nom;prenom\nMartin;Alex\nRefus;Lou');
    final preview = await importer.preview(classId, bytes);
    await db.customStatement(
      "CREATE TRIGGER test_import_failure BEFORE INSERT ON Students WHEN NEW.last_name = 'Refus' BEGIN SELECT RAISE(ABORT, 'test_failure'); END",
    );
    await expectLater(
      importer.import(preview: preview, bytes: bytes, selectedLines: {2, 3}),
      throwsA(anything),
    );
    expect(await db.select(db.students).get(), isEmpty);
  });

  test('imports mapped rows into existing and newly created classes', () async {
    final bytes = utf8.encode(
      'NOM Prenom;ignored;CLASSE M;ID\n'
      'DUPONT Lou;x;a;42\n'
      'DURAND Sam;x;Nouvelle;42\n'
      'MARTIN Alex;x; nouvelle ;43\n'
      'PERSONNE Ici;x;Inutilisée;44',
    );
    const mapping = CsvColumnMapping(fullName: 0, className: 2, externalId: 3);
    final preview = await importer.preview(null, bytes, mapping: mapping);
    expect(
      preview.rows.map((row) => row.status),
      everyElement(ImportRowStatus.valid),
    );
    expect((await db.select(db.classes).get()).length, 1);
    expect(
      await importer.import(
        preview: preview,
        bytes: bytes,
        selectedLines: {2, 3, 4},
      ),
      3,
    );
    final classes = await db.select(db.classes).get();
    expect(classes.length, 2);
    final created = classes.singleWhere((c) => c.name == 'Nouvelle');
    final students = await db.select(db.students).get();
    expect(students.singleWhere((s) => s.firstName == 'Lou').classId, classId);
    expect(students.where((s) => s.classId == created.id).length, 2);
  });

  test(
    'rechecks mapped classes and rolls back newly created classes',
    () async {
      final bytes = utf8.encode(
        'NOM Prenom;CLASSE M\n'
        'DUPONT Lou;Nouvelle\nREFUS Sam;Autre',
      );
      const mapping = CsvColumnMapping(fullName: 0, className: 1);
      final preview = await importer.preview(null, bytes, mapping: mapping);
      await db.customStatement(
        "CREATE TRIGGER test_import_failure BEFORE INSERT ON Students WHEN NEW.last_name = 'REFUS' BEGIN SELECT RAISE(ABORT, 'test_failure'); END",
      );
      await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {2, 3}),
        throwsA(anything),
      );
      expect((await db.select(db.classes).get()).length, 1);
      expect(await db.select(db.students).get(), isEmpty);

      await db
          .into(db.classes)
          .insert(
            ClassesCompanion.insert(
              name: 'Nouvelle',
              nameKey: 'nouvelle',
              createdAtUtc: time,
            ),
          );
      await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {2}),
        failure(ImportFailure.stalePreview),
      );
    },
  );

  test('checks sessions and duplicate identifiers per mapped class', () async {
    await student('Ancien', 'Eleve', id: '42');
    final bytes = utf8.encode(
      'nom;prenom;classe;id\n'
      'Autre;Lou;A;42\nNouveau;Sam;B;42\nEncore;Sam;b;42',
    );
    const mapping = CsvColumnMapping(
      lastName: 0,
      firstName: 1,
      className: 2,
      externalId: 3,
    );
    final preview = await importer.preview(null, bytes, mapping: mapping);
    expect(preview.rows.map((row) => row.status), [
      ImportRowStatus.duplicateId,
      ImportRowStatus.valid,
      ImportRowStatus.duplicateFileId,
    ]);
    await openSession();
    await expectLater(
      importer.preview(null, bytes, mapping: mapping),
      failure(ImportFailure.openSession),
    );
    await expectLater(
      importer.import(preview: preview, bytes: bytes, selectedLines: {3}),
      failure(ImportFailure.openSession),
    );
  });

  test(
    'comma export is previewed without writes and imported atomically',
    () async {
      final bytes = utf8.encode(
        'NOM Prenom,ADRESSE M,CLASSE M\n'
        'DA SILVA Sarah Marie,"12, rue",A\n'
        'REFUS Sam,adresse,Nouvelle',
      );
      final preview = await importer.preview(null, bytes);
      expect(preview.rows.map((row) => row.targetClassName), ['A', 'Nouvelle']);
      expect(preview.rows.first.targetClassId, classId);
      expect(preview.rows.last.targetClassId, isNull);
      expect((await db.select(db.classes).get()).length, 1);
      expect(await db.select(db.students).get(), isEmpty);
      await db.customStatement(
        "CREATE TRIGGER test_import_failure BEFORE INSERT ON Students WHEN NEW.last_name = 'REFUS' BEGIN SELECT RAISE(ABORT, 'test_failure'); END",
      );
      await expectLater(
        importer.import(preview: preview, bytes: bytes, selectedLines: {2, 3}),
        throwsA(anything),
      );
      expect((await db.select(db.classes).get()).length, 1);
      expect(await db.select(db.students).get(), isEmpty);
    },
  );
}
