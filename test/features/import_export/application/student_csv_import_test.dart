import 'dart:convert';

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/repositories/drift_student_repository.dart';
import 'package:app_pointage/features/import_export/application/csv_import_models.dart';
import 'package:app_pointage/features/import_export/application/student_csv_import.dart';
import 'package:app_pointage/features/import_export/application/student_csv_parser.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const time = '2026-12-16T08:30:00.000Z';
const header =
    'NOM,PRENOM,DATE NAISSANCE M,ADRESSE M,CODE POSTAL M,VILLE M,TEL M,MEL M,STATUT M M,CLASSE M';

String row({
  required String last,
  required String first,
  String date = '',
  String address = '',
  String postalCode = '',
  String city = '',
  String phone = '',
  String email = '',
  String status = '',
  required String classroom,
}) =>
    [last, first, date, address, postalCode, city, phone, email, status, classroom]
        .join(',');

void main() {
  late AppDatabase db;
  late StudentCsvImport importer;
  late int classId;

  Matcher failure(ImportFailure failure) => throwsA(isA<ImportException>()
      .having((error) => error.failure, 'failure', failure));

  Future<int> createClass(String name) => db.into(db.classes).insert(
        ClassesCompanion.insert(
          name: name,
          nameKey: name.toLowerCase(),
          createdAtUtc: time,
        ),
      );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    importer = StudentCsvImport(
      db,
      DriftStudentRepository(db, clock: () => DateTime.utc(2026, 12, 16)),
      const StudentCsvParser(),
      clock: () => DateTime.utc(2026, 12, 16),
    );
    classId = await createClass('A');
  });

  tearDown(() => db.close());

  Future<int> createStudent(int inClass, String last, String first) =>
      db.into(db.students).insert(StudentsCompanion.insert(
            classId: inClass,
            lastName: last,
            firstName: first,
            createdAtUtc: time,
          ));

  Future<void> startSessionWithAttendance(int studentId) async {
    final sessionId = await db
        .into(db.attendanceSessions)
        .insert(AttendanceSessionsCompanion.insert(
          classId: classId,
          classNameSnapshot: 'A',
          sessionDate: '2026-12-16',
          startedAtUtc: time,
          status: 'open',
        ));
    await db.into(db.attendances).insert(AttendancesCompanion.insert(
          sessionId: sessionId,
          studentId: studentId,
          lastNameSnapshot: 'Ancien',
          firstNameSnapshot: 'Élève',
          status: 'present',
          markedAtUtc: const Value(time),
        ));
    await (db.update(db.attendanceSessions)
          ..where((row) => row.id.equals(sessionId)))
        .write(const AttendanceSessionsCompanion(
      status: Value('closed'),
      closedAtUtc: Value(time),
    ));
  }

  test('replacement synchronizes classes, students and their profile fields',
      () async {
    await createStudent(classId, 'Absent', 'Base');
    final bytes = utf8.encode('$header\n'
        '${row(last: 'Martin', first: 'Lou', date: '2010-02-01', address: '1 rue A', postalCode: '00100', city: 'Paris', phone: '0102030405', email: 'lou@example.fr', status: 'Actif', classroom: 'A')}\n'
        '${row(last: 'Durand', first: 'Sam', classroom: 'B')}');
    final preview = await importer.preview(bytes, ImportMode.replace);

    expect(preview.rows.map((item) => item.status),
        [ImportRowStatus.valid, ImportRowStatus.valid]);
    expect(await importer.import(preview: preview, bytes: bytes), 2);

    final classes = await db.select(db.classes).get();
    expect(classes.map((item) => item.name).toSet(), {'A', 'B'});
    final students = await db.select(db.students).get();
    expect(students, hasLength(2));
    expect(students.map((item) => item.lastName).toSet(), {'Martin', 'Durand'});
    final importedStudent = students.singleWhere((item) => item.lastName == 'Martin');
    final profile = await db
        .customSelect('SELECT * FROM StudentDetails WHERE student_id = ?',
            variables: [Variable.withInt(importedStudent.id)])
        .getSingle();
    expect(profile.read<String?>('date_of_birth'), '2010-02-01');
    expect(profile.read<String?>('postal_code'), '00100');
    expect(profile.read<String?>('email'), 'lou@example.fr');
  });

  test('replacement archives classes and students with attendance history',
      () async {
    final historicalStudent = await createStudent(classId, 'Ancien', 'Élève');
    await startSessionWithAttendance(historicalStudent);
    final bytes =
        utf8.encode('$header\n${row(last: 'Nouveau', first: 'Élève', classroom: 'B')}');
    final preview = await importer.preview(bytes, ImportMode.replace);

    await importer.import(preview: preview, bytes: bytes);

    final classroom = await (db.select(db.classes)
          ..where((item) => item.id.equals(classId)))
        .getSingle();
    final student = await (db.select(db.students)
          ..where((item) => item.id.equals(historicalStudent)))
        .getSingle();
    expect(classroom.archivedAtUtc, '2026-12-16T00:00:00.000Z');
    expect(student.archivedAtUtc, '2026-12-16T00:00:00.000Z');
    expect(await db.select(db.attendances).get(), hasLength(1));
  });

  test('add mode leaves existing classes untouched and adds missing classes',
      () async {
    await createStudent(classId, 'Existing', 'Student');
    final bytes = utf8.encode('$header\n'
        '${row(last: 'Ignored', first: 'Student', classroom: 'A')}\n'
        '${row(last: 'New', first: 'Student', classroom: 'B')}');
    final preview = await importer.preview(bytes, ImportMode.add);
    expect(preview.rows.map((item) => item.status),
        [ImportRowStatus.existingClass, ImportRowStatus.valid]);

    expect(await importer.import(preview: preview, bytes: bytes), 1);
    final students = await db.select(db.students).get();
    expect(students.map((item) => item.lastName).toSet(), {'Existing', 'New'});
    expect(await db.select(db.classes).get(), hasLength(2));
  });

  test('blocks replacement during an open session and detects stale preview',
      () async {
    final bytes = utf8.encode(
        '$header\n${row(last: 'Martin', first: 'Lou', classroom: 'B')}');
    final preview = await importer.preview(bytes, ImportMode.replace);
    await db
        .into(db.attendanceSessions)
        .insert(AttendanceSessionsCompanion.insert(
          classId: classId,
          classNameSnapshot: 'A',
          sessionDate: '2026-12-16',
          startedAtUtc: time,
          status: 'open',
        ));
    await expectLater(
        importer.import(preview: preview, bytes: bytes),
        failure(ImportFailure.openSession));

    await db.delete(db.attendanceSessions).go();
    await createClass('B');
    await expectLater(
        importer.import(preview: preview, bytes: bytes),
        failure(ImportFailure.stalePreview));
  });

  test('does not import invalid rows', () async {
    final bytes = utf8.encode(
        '$header\n${row(last: '', first: 'Lou', classroom: 'B')}');
    final preview = await importer.preview(bytes, ImportMode.replace);
    expect(preview.rows.single.status, ImportRowStatus.rejected);
    await expectLater(
        importer.import(preview: preview, bytes: bytes),
        failure(ImportFailure.invalidRows));
    expect(await db.select(db.classes).get(), hasLength(1));
  });
}
