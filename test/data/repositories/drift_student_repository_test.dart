import 'package:app_pointage/data/database/app_database.dart' hide Student;
import 'package:app_pointage/data/repositories/drift_student_repository.dart';
import 'package:app_pointage/domain/entities/student.dart';
import 'package:app_pointage/domain/repositories/student_repository_exception.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const timestamp = '2026-12-16T08:30:00.000Z';

void main() {
  late AppDatabase db;
  late DriftStudentRepository repository;
  late int firstClass;
  late int secondClass;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftStudentRepository(db,
        clock: () => DateTime.utc(2026, 12, 16, 8, 30));
    firstClass = await insertClass(db, 'A');
    secondClass = await insertClass(db, 'B');
  });
  tearDown(() => db.close());

  Student student(int classId,
          {String last = 'Martin',
          String first = 'Alex',
          String? externalId}) =>
      Student(
          id: null,
          classId: classId,
          lastName: last,
          firstName: first,
          externalId: externalId);
  Matcher failure(StudentFailure expected) => throwsA(
        isA<StudentRepositoryException>()
            .having((e) => e.failure, 'failure', expected),
      );
  Future<int> idIn(int classId) async =>
      (await repository.getStudents(classId: classId)).single.id!;

  test('validates, normalizes and searches names while allowing homonyms',
      () async {
    await repository.createStudent(
        student(firstClass, last: '  E\u0301cole  ', first: ' Alice '));
    await repository
        .createStudent(student(firstClass, last: 'École', first: 'Alice'));
    final matches = await repository.getStudents(
        classId: firstClass, search: 'alice e\u0301COLE');
    expect(matches.length, 2);
    expect(matches.first.lastName, 'École');
    expect(matches.first.firstName, 'Alice');
    await expectLater(repository.createStudent(student(firstClass, first: ' ')),
        failure(StudentFailure.invalidFirstName));
    await expectLater(
        repository.createStudent(student(firstClass, last: 'x' * 101)),
        failure(StudentFailure.invalidLastName));
  });

  test('persists student profile fields and validates birth dates', () async {
    await repository.createStudent(Student(
      id: null,
      classId: firstClass,
      lastName: 'Martin',
      firstName: 'Alex',
      dateOfBirth: '2010-02-01',
      address: '1 rue A',
      postalCode: '00100',
      city: 'Paris',
      phone: '0102030405',
      email: 'alex@example.fr',
      status: 'Actif',
    ));
    final created = (await repository.getStudents(classId: firstClass)).single;
    expect(created.dateOfBirth, '2010-02-01');
    expect(created.address, '1 rue A');
    expect(created.postalCode, '00100');
    expect(created.city, 'Paris');
    expect(created.phone, '0102030405');
    expect(created.email, 'alex@example.fr');
    expect(created.status, 'Actif');

    await repository.updateStudent(
      id: created.id!,
      lastName: created.lastName,
      firstName: created.firstName,
      dateOfBirth: '2010-02-01',
      address: '2 rue A',
      city: 'Lyon',
    );
    final updated = (await repository.getStudents(classId: firstClass)).single;
    expect(updated.address, '2 rue A');
    expect(updated.city, 'Lyon');
    expect(updated.postalCode, isNull);
    await expectLater(
      repository.updateStudent(
        id: created.id!,
        lastName: created.lastName,
        firstName: created.firstName,
        dateOfBirth: '2010-02-30',
      ),
      failure(StudentFailure.invalidDateOfBirth),
    );
  });

  test(
      'external identifiers remain unique for archived students, including on edit and transfer',
      () async {
    await repository.createStudent(student(firstClass, externalId: ' 123 '));
    final id = await idIn(firstClass);
    await repository.archiveStudent(id);
    await expectLater(
        repository.createStudent(student(firstClass, externalId: '123')),
        failure(StudentFailure.duplicateExternalId));
    await repository.createStudent(student(secondClass, externalId: '123'));
    final otherId = await idIn(secondClass);
    await expectLater(repository.transferStudent(otherId, firstClass),
        failure(StudentFailure.duplicateExternalId));
    await repository.createStudent(student(firstClass, first: 'Lou'));
    final lou = (await repository.getStudents(classId: firstClass)).single;
    await expectLater(
      repository.updateStudent(
          id: lou.id!, lastName: 'Martin', firstName: 'Lou', externalId: '123'),
      failure(StudentFailure.duplicateExternalId),
    );
    expect((await repository.getStudents(classId: secondClass)).single.id,
        otherId);
  });

  test('create, restore and transfer require an active destination class',
      () async {
    await repository.createStudent(student(firstClass));
    final id = await idIn(firstClass);
    await repository.archiveStudent(id);
    await (db.update(db.classes)..where((c) => c.id.equals(firstClass))).write(
      const ClassesCompanion(archivedAtUtc: Value(timestamp)),
    );
    await expectLater(
        repository.restoreStudent(id), failure(StudentFailure.classNotActive));
    await expectLater(repository.createStudent(student(firstClass)),
        failure(StudentFailure.classNotActive));
    await (db.update(db.classes)..where((c) => c.id.equals(secondClass))).write(
      const ClassesCompanion(archivedAtUtc: Value(timestamp)),
    );
    await expectLater(repository.transferStudent(id, secondClass),
        failure(StudentFailure.classNotActive));
    await (db.update(db.classes)..where((c) => c.id.equals(secondClass))).write(
      const ClassesCompanion(archivedAtUtc: Value(null)),
    );
    await repository.transferStudent(id, secondClass);
    await repository.restoreStudent(id);
    expect((await repository.getStudents(classId: secondClass)).single.id, id);
  });

  test(
      'open roster blocks archiving and transfer, while other students remain allowed',
      () async {
    await repository.createStudent(student(firstClass));
    final id = await idIn(firstClass);
    await insertAttendance(db, firstClass, id);
    await repository.createStudent(student(firstClass, first: 'Lou'));
    final lou = (await repository.getStudents(classId: firstClass))
        .firstWhere((s) => s.firstName == 'Lou');
    await expectLater(
        repository.archiveStudent(id), failure(StudentFailure.openSession));
    await expectLater(repository.transferStudent(id, secondClass),
        failure(StudentFailure.openSession));
    await repository.transferStudent(lou.id!, secondClass);
    expect((await repository.getStudents(classId: firstClass)).single.id, id);
  });

  test('edits and transfers preserve closed snapshots and prevent deletion',
      () async {
    await repository.createStudent(student(firstClass, externalId: 'id-1'));
    final id = await idIn(firstClass);
    final sessionId =
        await insertAttendance(db, firstClass, id, externalId: 'id-1');
    await (db.update(db.attendances)..where((a) => a.studentId.equals(id)))
        .write(
      const AttendancesCompanion(
          status: Value('present'), markedAtUtc: Value(timestamp)),
    );
    await (db.update(db.attendanceSessions)
          ..where((s) => s.id.equals(sessionId)))
        .write(
      const AttendanceSessionsCompanion(
          status: Value('closed'), closedAtUtc: Value(timestamp)),
    );
    await repository.updateStudent(
        id: id, lastName: 'Durand', firstName: 'Lou', externalId: 'id-2');
    await repository.transferStudent(id, secondClass);
    await repository.archiveStudent(id);
    final snapshot = await db.select(db.attendances).getSingle();
    expect(snapshot.lastNameSnapshot, 'Martin');
    expect(snapshot.firstNameSnapshot, 'Alex');
    expect(snapshot.studentExternalIdSnapshot, 'id-1');
    expect((await db.select(db.attendanceSessions).getSingle()).classId,
        firstClass);
    await expectLater(
        repository.deleteStudent(id), failure(StudentFailure.hasAttendance));
    await repository.restoreStudent(id);
    expect((await repository.getStudents(classId: secondClass)).single.lastName,
        'Durand');
  });

  test('deletes only students without attendance and reports missing records',
      () async {
    await repository.createStudent(student(firstClass));
    final id = await idIn(firstClass);
    await repository.deleteStudent(id);
    expect(await repository.getStudents(classId: firstClass), isEmpty);
    await expectLater(
        repository.deleteStudent(id), failure(StudentFailure.studentNotFound));
  });
}

Future<int> insertClass(AppDatabase db, String name) =>
    db.into(db.classes).insert(
          ClassesCompanion.insert(
              name: name, nameKey: name.toLowerCase(), createdAtUtc: timestamp),
        );

Future<int> insertAttendance(AppDatabase db, int classId, int studentId,
    {String? externalId}) async {
  final classroom = await (db.select(db.classes)
        ..where((c) => c.id.equals(classId)))
      .getSingle();
  final session = await db
      .into(db.attendanceSessions)
      .insert(AttendanceSessionsCompanion.insert(
        classId: classId,
        classNameSnapshot: classroom.name,
        sessionDate: '2026-12-16',
        startedAtUtc: timestamp,
        status: 'open',
      ));
  await db.into(db.attendances).insert(AttendancesCompanion.insert(
        sessionId: session,
        studentId: studentId,
        lastNameSnapshot: 'Martin',
        firstNameSnapshot: 'Alex',
        studentExternalIdSnapshot: Value(externalId),
        status: 'unmarked',
      ));
  return session;
}
