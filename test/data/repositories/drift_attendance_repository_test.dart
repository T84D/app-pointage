import 'dart:io';

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/repositories/drift_attendance_repository.dart';
import 'package:app_pointage/domain/entities/attendance_status.dart';
import 'package:app_pointage/domain/repositories/attendance_repository_exception.dart';
import 'package:app_pointage/features/attendance/application/attendance_providers.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftAttendanceRepository repository;
  late int classId;
  late int first;
  late int second;
  final now = DateTime.utc(2026, 12, 16, 8, 30);

  group('attendance operations', () {
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repository = DriftAttendanceRepository(db);
      classId = await db
          .into(db.classes)
          .insert(
            ClassesCompanion.insert(
              name: '6e A',
              nameKey: '6e a',
              createdAtUtc: '2026-12-16T08:00:00.000Z',
            ),
          );
      first = await db
          .into(db.students)
          .insert(
            StudentsCompanion.insert(
              classId: classId,
              lastName: 'Martin',
              firstName: 'Alex',
              createdAtUtc: '2026-12-16T08:00:00.000Z',
            ),
          );
      second = await db
          .into(db.students)
          .insert(
            StudentsCompanion.insert(
              classId: classId,
              lastName: 'Durand',
              firstName: 'Lou',
              createdAtUtc: '2026-12-16T08:00:00.000Z',
            ),
          );
    });
    tearDown(() => db.close());

    Future<int> start() async => (await repository.startSession(
      classId: classId,
      date: now,
      startedAtUtc: now,
    )).id!;

    test(
      'creates an immutable roster, resumes it and enforces one open session',
      () async {
        final id = await start();
        expect((await repository.getOpenSession(classId))!.id, id);
        final rows = await repository.getSessionAttendances(id);
        expect(rows.length, 2);
        expect(
          rows.every(
            (r) =>
                r.status == AttendanceStatus.unmarked && r.checkedAtUtc == null,
          ),
          isTrue,
        );
        await expectLater(
          start(),
          throwsA(
            isA<AttendanceRepositoryException>().having(
              (e) => e.failure,
              'failure',
              AttendanceFailure.sessionAlreadyOpen,
            ),
          ),
        );
        await (db.update(db.students)..where((s) => s.id.equals(first))).write(
          const StudentsCompanion(lastName: Value('Nouveau')),
        );
        expect(
          (await repository.getSessionAttendances(id))
              .any((r) => r.lastName == 'Martin'),
          isTrue,
        );
      },
    );

    test('individual status timestamps and explicit reset', () async {
      final id = await start();
      for (final status in AttendanceStatus.values) {
        await repository.setStatus(
          sessionId: id,
          studentId: first,
          status: status,
          checkedAtUtc: now,
        );
        final record = (await repository.getSessionAttendances(id))
            .singleWhere((r) => r.studentId == first);
        expect(record.status, status);
        expect(
          record.checkedAtUtc,
          status == AttendanceStatus.unmarked ? null : now,
        );
      }
    });

    test(
      'all present requires confirmation and leaves rows individually editable',
      () async {
        final id = await start();
        await repository.setStatus(
          sessionId: id,
          studentId: first,
          status: AttendanceStatus.late,
          checkedAtUtc: now,
        );
        await expectLater(
          repository.markSessionPresent(sessionId: id, checkedAtUtc: now),
          throwsA(
            isA<AttendanceRepositoryException>().having(
              (e) => e.failure,
              'failure',
              AttendanceFailure.confirmationRequired,
            ),
          ),
        );
        expect(
          (await repository.getSessionAttendances(id))
              .singleWhere((r) => r.studentId == second)
              .status,
          AttendanceStatus.unmarked,
        );
        await repository.markSessionPresent(
          sessionId: id,
          checkedAtUtc: now,
          replaceExisting: true,
        );
        expect(
          (await repository.getSessionAttendances(id))
              .every((r) => r.status == AttendanceStatus.present),
          isTrue,
        );
        await repository.setStatus(
          sessionId: id,
          studentId: second,
          status: AttendanceStatus.absent,
          checkedAtUtc: now,
        );
        expect(
          (await repository.getSessionAttendances(id))
              .singleWhere((r) => r.studentId == second)
              .status,
          AttendanceStatus.absent,
        );
      },
    );

    test('closing rolls back on failure, converts unmarked and protects closed session', () async {
      final id = await start();
      await expectLater(
        repository.closeSession(
          sessionId: id,
          closedAtUtc: now.subtract(const Duration(minutes: 1)),
        ),
        throwsA(isA<Exception>()),
      );
      expect(
        (await repository.getSessionAttendances(id))
            .every((r) => r.status == AttendanceStatus.unmarked),
        isTrue,
      );
      expect(await repository.getOpenSession(classId), isNotNull);
      final closed = now.add(const Duration(minutes: 5));
      await repository.closeSession(sessionId: id, closedAtUtc: closed);
      expect(await repository.getOpenSession(classId), isNull);
      final records = await repository.getSessionAttendances(id);
      expect(
        records.every(
          (r) =>
              r.status == AttendanceStatus.absent && r.checkedAtUtc == closed,
        ),
        isTrue,
      );
      await expectLater(
        repository.cancelSession(id),
        throwsA(isA<AttendanceRepositoryException>()),
      );
      await expectLater(
        repository.setStatus(
          sessionId: id,
          studentId: first,
          status: AttendanceStatus.present,
          checkedAtUtc: closed,
        ),
        throwsA(isA<AttendanceRepositoryException>()),
      );
      final session = (await repository.getSessionHistory(classId: classId))
          .single;
      expect(attendanceCsv(session, records), contains('6e A;2026-12-16;'));
      expect(attendanceCsv(session, records), contains('Martin;Alex'));
      final exported = await repository.getAttendanceExport();
      expect(exported.single.session.id, id);
      expect(attendanceCsvForSessions(exported), contains('Martin;Alex'));
    });

    test('cancellation deletes only the selected open session', () async {
      final previous = await start();
      await repository.closeSession(sessionId: previous, closedAtUtc: now);
      final id = await start();
      await repository.cancelSession(id);
      expect(await repository.getOpenSession(classId), isNull);
      expect(await repository.getSessionAttendances(id), isEmpty);
      expect((await repository.getSessionHistory()).single.id, previous);
      expect((await repository.getSessionAttendances(previous)).length, 2);
    });

    test('session creation rejects empty or archived classes', () async {
      await (db.update(
        db.students,
      )..where((s) => s.classId.equals(classId))).write(
        const StudentsCompanion(
          archivedAtUtc: Value('2026-12-16T08:00:00.000Z'),
        ),
      );
      await expectLater(
        start(),
        throwsA(
          isA<AttendanceRepositoryException>().having(
            (e) => e.failure,
            'failure',
            AttendanceFailure.noStudents,
          ),
        ),
      );
      await (db.update(db.classes)..where((c) => c.id.equals(classId))).write(
        const ClassesCompanion(
          archivedAtUtc: Value('2026-12-16T08:00:00.000Z'),
        ),
      );
      await expectLater(
        start(),
        throwsA(
          isA<AttendanceRepositoryException>().having(
            (e) => e.failure,
            'failure',
            AttendanceFailure.classNotActive,
          ),
        ),
      );
    });

    test(
      'a failed roster insert rolls back the session and all its rows',
      () async {
        await db.customStatement('''
      CREATE TRIGGER reject_second_student BEFORE INSERT ON Attendances
      WHEN NEW.student_id = $second
      BEGIN SELECT RAISE(ABORT, 'test failure'); END
    ''');
        await expectLater(start(), throwsA(isA<Exception>()));
        expect(await repository.getOpenSession(classId), isNull);
        expect(await db.select(db.attendances).get(), isEmpty);
      },
    );

    test('a failed bulk update leaves all statuses unchanged', () async {
      final id = await start();
      await db.customStatement('''
      CREATE TRIGGER reject_second_update BEFORE UPDATE ON Attendances
      WHEN NEW.student_id = $second
      BEGIN SELECT RAISE(ABORT, 'test failure'); END
    ''');
      await expectLater(
        repository.markSessionPresent(sessionId: id, checkedAtUtc: now),
        throwsA(isA<Exception>()),
      );
      expect(
        (await repository.getSessionAttendances(id))
            .every((record) => record.status == AttendanceStatus.unmarked),
        isTrue,
      );
    });
  });

  test('an open session survives closing and reopening the database', () async {
    final directory = await Directory.systemTemp.createTemp('attendance_test_');
    final file = File(
      '${directory.path}${Platform.pathSeparator}attendance.sqlite',
    );
    addTearDown(() => directory.delete(recursive: true));
    var persistent = AppDatabase(NativeDatabase(file));
    final persistentClass = await persistent
        .into(persistent.classes)
        .insert(
          ClassesCompanion.insert(
            name: 'A',
            nameKey: 'a',
            createdAtUtc: '2026-12-16T08:00:00.000Z',
          ),
        );
    final persistentStudent = await persistent
        .into(persistent.students)
        .insert(
          StudentsCompanion.insert(
            classId: persistentClass,
            lastName: 'Martin',
            firstName: 'Alex',
            createdAtUtc: '2026-12-16T08:00:00.000Z',
          ),
        );
    var store = DriftAttendanceRepository(persistent);
    final session = await store.startSession(
      classId: persistentClass,
      date: now,
      startedAtUtc: now,
    );
    await store.setStatus(
      sessionId: session.id!,
      studentId: persistentStudent,
      status: AttendanceStatus.late,
      checkedAtUtc: now,
    );
    await persistent.close();
    persistent = AppDatabase(NativeDatabase(file));
    store = DriftAttendanceRepository(persistent);
    try {
      expect((await store.getOpenSession(persistentClass))!.id, session.id);
      final row = (await store.getSessionAttendances(session.id!)).single;
      expect(row.status, AttendanceStatus.late);
      expect(row.checkedAtUtc, now);
    } finally {
      await persistent.close();
    }
  });
}
