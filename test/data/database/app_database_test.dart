import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/domain/entities/attendance_status.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const _timestamp = '2026-12-16T08:30:00.000Z';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('enables SQLite foreign key enforcement', () async {
    final result =
        await database.customSelect('PRAGMA foreign_keys').getSingle();

    expect(result.read<int>('foreign_keys'), 1);
  });

  test(
    'enforces uniqueness of active class names and permits archived reuse',
    () async {
      final classId = await _insertClass(database, name: '3A', nameKey: '3a');

      await expectLater(
        _insertClass(database, name: '3a', nameKey: '3a'),
        throwsA(anything),
      );

      await (database.update(database.classes)
            ..where((row) => row.id.equals(classId)))
          .write(const ClassesCompanion(
        archivedAtUtc: Value(_timestamp),
      ));

      await _insertClass(database, name: '3a', nameKey: '3a');
    },
  );

  test(
    'enforces uniqueness of an attendance per session and student',
    () async {
      final classId = await _insertClass(database);
      final studentId = await _insertStudent(database, classId: classId);
      final sessionId = await _insertSession(database, classId: classId);

      await _insertAttendance(
        database,
        sessionId: sessionId,
        studentId: studentId,
      );

      await expectLater(
        _insertAttendance(database, sessionId: sessionId, studentId: studentId),
        throwsA(anything),
      );
    },
  );

  test('allows only one open session per class', () async {
    final classId = await _insertClass(database);
    final studentId = await _insertStudent(database, classId: classId);
    final sessionId = await _insertSession(database, classId: classId);
    final attendanceId = await _insertAttendance(
      database,
      sessionId: sessionId,
      studentId: studentId,
    );

    await expectLater(
      _insertSession(database, classId: classId),
      throwsA(anything),
    );

    await (database.update(
      database.attendances,
    )..where((row) => row.id.equals(attendanceId)))
        .write(
      const AttendancesCompanion(
        status: Value('present'),
        markedAtUtc: Value(_timestamp),
      ),
    );

    await (database.update(
      database.attendanceSessions,
    )..where((row) => row.id.equals(sessionId)))
        .write(
      const AttendanceSessionsCompanion(
        status: Value('closed'),
        closedAtUtc: Value(_timestamp),
      ),
    );

    await _insertSession(database, classId: classId);
  });

  test('rejects rows that reference missing parents', () async {
    await expectLater(
      _insertStudent(database, classId: 999),
      throwsA(anything),
    );
    await expectLater(
      _insertSession(database, classId: 999),
      throwsA(anything),
    );
    await expectLater(
      _insertAttendance(database, sessionId: 999, studentId: 999),
      throwsA(anything),
    );
  });

  test('restricts deleting referenced classes and students', () async {
    final classId = await _insertClass(database);
    final studentId = await _insertStudent(database, classId: classId);
    final sessionId = await _insertSession(database, classId: classId);
    await _insertAttendance(
      database,
      sessionId: sessionId,
      studentId: studentId,
    );

    await expectLater(
      (database.delete(
        database.classes,
      )..where((row) => row.id.equals(classId)))
          .go(),
      throwsA(anything),
    );
    await expectLater(
      (database.delete(
        database.students,
      )..where((row) => row.id.equals(studentId)))
          .go(),
      throwsA(anything),
    );
  });

  test('cascades attendance deletion when its session is deleted', () async {
    final classId = await _insertClass(database);
    final studentId = await _insertStudent(database, classId: classId);
    final sessionId = await _insertSession(database, classId: classId);
    await _insertAttendance(
      database,
      sessionId: sessionId,
      studentId: studentId,
    );

    await (database.delete(
      database.attendanceSessions,
    )..where((row) => row.id.equals(sessionId)))
        .go();

    expect(await database.select(database.attendances).get(), isEmpty);
  });

  test('rejects inconsistent session and attendance states', () async {
    final classId = await _insertClass(database);

    await expectLater(
      database.into(database.attendanceSessions).insert(
            AttendanceSessionsCompanion.insert(
              classId: classId,
              classNameSnapshot: '3A',
              sessionDate: '2026-12-16',
              startedAtUtc: _timestamp,
              status: 'closed',
            ),
          ),
      throwsA(anything),
    );

    final studentId = await _insertStudent(database, classId: classId);
    final sessionId = await _insertSession(database, classId: classId);
    await expectLater(
      database.into(database.attendances).insert(
            AttendancesCompanion.insert(
              sessionId: sessionId,
              studentId: studentId,
              lastNameSnapshot: 'Martin',
              firstNameSnapshot: 'Alex',
              status: 'present',
            ),
          ),
      throwsA(anything),
    );
  });

  test(
    'enforces class, student, and closed-session lifecycle triggers',
    () async {
      final classId = await _insertClass(database);
      final otherClassId = await _insertClass(
        database,
        name: '4A',
        nameKey: '4a',
      );
      final studentId = await _insertStudent(database, classId: classId);
      final sessionId = await _insertSession(database, classId: classId);
      final attendanceId = await _insertAttendance(
        database,
        sessionId: sessionId,
        studentId: studentId,
      );

      await expectLater(
        (database.update(database.classes)
              ..where((row) => row.id.equals(classId)))
            .write(const ClassesCompanion(
          archivedAtUtc: Value(_timestamp),
        )),
        throwsA(anything),
      );
      await expectLater(
        (database.update(database.students)
              ..where((row) => row.id.equals(studentId)))
            .write(const StudentsCompanion(
          archivedAtUtc: Value(_timestamp),
        )),
        throwsA(anything),
      );
      await expectLater(
        (database.update(database.students)
              ..where((row) => row.id.equals(studentId)))
            .write(StudentsCompanion(classId: Value(otherClassId))),
        throwsA(anything),
      );
      await expectLater(
        (database.update(
          database.attendanceSessions,
        )..where((row) => row.id.equals(sessionId)))
            .write(
          const AttendanceSessionsCompanion(
            status: Value('closed'),
            closedAtUtc: Value(_timestamp),
          ),
        ),
        throwsA(anything),
      );

      await (database.update(
        database.attendances,
      )..where((row) => row.id.equals(attendanceId)))
          .write(
        const AttendancesCompanion(
          status: Value('present'),
          markedAtUtc: Value(_timestamp),
        ),
      );
      await (database.update(
        database.attendanceSessions,
      )..where((row) => row.id.equals(sessionId)))
          .write(
        const AttendanceSessionsCompanion(
          status: Value('closed'),
          closedAtUtc: Value(_timestamp),
        ),
      );

      await expectLater(
        (database.delete(
          database.attendanceSessions,
        )..where((row) => row.id.equals(sessionId)))
            .go(),
        throwsA(anything),
      );
      await expectLater(
        (database.update(database.attendances)
              ..where((row) => row.id.equals(attendanceId)))
            .write(const AttendancesCompanion(status: Value('absent'))),
        throwsA(anything),
      );
    },
  );

  test('prevents moving an attendance into a closed session', () async {
    await _checkClosedDestination(database);
  });

  test('upgrades the version 1 trigger without losing data', () async {
    await database.close();
    final sqlite = sqlite3.openInMemory();
    final old = AppDatabase(
      NativeDatabase.opened(sqlite, closeUnderlyingOnClose: false),
    );
    await _insertClass(old, name: 'Existing', nameKey: 'existing');
    await old.customStatement(
      'DROP TRIGGER attendances_require_open_session_for_update',
    );
    await old.customStatement('''
      CREATE TRIGGER attendances_require_open_session_for_update
      BEFORE UPDATE ON Attendances
      WHEN NOT EXISTS (
        SELECT 1 FROM AttendanceSessions
        WHERE id = OLD.session_id AND status = 'open'
      )
      BEGIN
        SELECT RAISE(ABORT, 'closed_session_is_immutable');
      END
    ''');
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    database = AppDatabase(NativeDatabase.opened(sqlite));
    expect((await database.select(database.classes).get()).single.name,
        'Existing');
    final version =
        await database.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);
    await _checkClosedDestination(database);
  });

  test('attendance status values satisfy the SQLite constraints', () async {
    final classId = await _insertClass(database);
    final studentId = await _insertStudent(database, classId: classId);
    final sessionId = await _insertSession(database, classId: classId);
    final attendanceId = await _insertAttendance(
      database,
      sessionId: sessionId,
      studentId: studentId,
    );
    for (final status in AttendanceStatus.values) {
      await (database.update(database.attendances)
            ..where((row) => row.id.equals(attendanceId)))
          .write(AttendancesCompanion(
        status: Value(status.databaseValue),
        markedAtUtc: const Value(_timestamp),
      ));
    }
  });
}

Future<void> _checkClosedDestination(AppDatabase database) async {
  final classId = await _insertClass(database);
  final closedStudent = await _insertStudent(database, classId: classId);
  final closedSession = await _insertSession(database, classId: classId);
  final closedAttendance = await _insertAttendance(
    database,
    sessionId: closedSession,
    studentId: closedStudent,
  );
  await (database.update(database.attendances)
        ..where((row) => row.id.equals(closedAttendance)))
      .write(const AttendancesCompanion(
    status: Value('present'),
    markedAtUtc: Value(_timestamp),
  ));
  await (database.update(database.attendanceSessions)
        ..where((row) => row.id.equals(closedSession)))
      .write(const AttendanceSessionsCompanion(
    status: Value('closed'),
    closedAtUtc: Value(_timestamp),
  ));
  final openStudent = await _insertStudent(database, classId: classId);
  final openSession = await _insertSession(database, classId: classId);
  final openAttendance = await _insertAttendance(
    database,
    sessionId: openSession,
    studentId: openStudent,
  );
  await expectLater(
    (database.update(database.attendances)
          ..where((row) => row.id.equals(openAttendance)))
        .write(AttendancesCompanion(sessionId: Value(closedSession))),
    throwsA(anything),
  );
  final row = await (database.select(database.attendances)
        ..where((row) => row.id.equals(openAttendance)))
      .getSingle();
  expect(row.sessionId, openSession);
}

Future<int> _insertClass(
  AppDatabase database, {
  String name = '3A',
  String nameKey = '3a',
}) {
  return database.into(database.classes).insert(
        ClassesCompanion.insert(
          name: name,
          nameKey: nameKey,
          createdAtUtc: _timestamp,
        ),
      );
}

Future<int> _insertStudent(AppDatabase database, {required int classId}) {
  return database.into(database.students).insert(
        StudentsCompanion.insert(
          classId: classId,
          lastName: 'Martin',
          firstName: 'Alex',
          createdAtUtc: _timestamp,
        ),
      );
}

Future<int> _insertSession(AppDatabase database, {required int classId}) {
  return database.into(database.attendanceSessions).insert(
        AttendanceSessionsCompanion.insert(
          classId: classId,
          classNameSnapshot: '3A',
          sessionDate: '2026-12-16',
          startedAtUtc: _timestamp,
          status: 'open',
        ),
      );
}

Future<int> _insertAttendance(
  AppDatabase database, {
  required int sessionId,
  required int studentId,
}) {
  return database.into(database.attendances).insert(
        AttendancesCompanion.insert(
          sessionId: sessionId,
          studentId: studentId,
          lastNameSnapshot: 'Martin',
          firstNameSnapshot: 'Alex',
          status: 'unmarked',
        ),
      );
}
