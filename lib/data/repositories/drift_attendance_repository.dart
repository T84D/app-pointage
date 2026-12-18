import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_session.dart' as domain;
import '../../domain/entities/attendance_status.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../../domain/repositories/attendance_repository_exception.dart';
import '../database/app_database.dart';

class DriftAttendanceRepository implements AttendanceRepository {
  DriftAttendanceRepository(this._db);
  final AppDatabase _db;

  String _timestamp(DateTime time) =>
      '${time.toUtc().toIso8601String().substring(0, 23)}Z';

  domain.AttendanceSession _session(AttendanceSession row) =>
      domain.AttendanceSession(
        id: row.id,
        classId: row.classId,
        date: DateTime.parse(row.sessionDate),
        startedAtUtc: DateTime.parse(row.startedAtUtc),
        className: row.classNameSnapshot,
        closedAtUtc: row.closedAtUtc == null
            ? null
            : DateTime.parse(row.closedAtUtc!),
      );

  @override
  Future<domain.AttendanceSession> startSession({
    required int classId,
    required DateTime date,
    required DateTime startedAtUtc,
  }) async {
    try {
      return await _db.transaction(() async {
        final classroom =
            await (_db.select(_db.classes)..where(
                  (c) => c.id.equals(classId) & c.archivedAtUtc.isNull(),
                ))
                .getSingleOrNull();
        if (classroom == null) {
          throw const AttendanceRepositoryException(
            AttendanceFailure.classNotActive,
          );
        }
        if (await getOpenSession(classId) != null) {
          throw const AttendanceRepositoryException(
            AttendanceFailure.sessionAlreadyOpen,
          );
        }
        final students =
            await (_db.select(_db.students)..where(
                  (s) => s.classId.equals(classId) & s.archivedAtUtc.isNull(),
                ))
                .get();
        if (students.isEmpty) {
          throw const AttendanceRepositoryException(
            AttendanceFailure.noStudents,
          );
        }
        final id = await _db
            .into(_db.attendanceSessions)
            .insert(
              AttendanceSessionsCompanion.insert(
                classId: classId,
                classNameSnapshot: classroom.name,
                sessionDate: date.toIso8601String().substring(0, 10),
                startedAtUtc: _timestamp(startedAtUtc),
                status: 'open',
              ),
            );
        for (final student in students) {
          await _db
              .into(_db.attendances)
              .insert(
                AttendancesCompanion.insert(
                  sessionId: id,
                  studentId: student.id,
                  studentExternalIdSnapshot: Value(student.externalId),
                  lastNameSnapshot: student.lastName,
                  firstNameSnapshot: student.firstName,
                  status: 'unmarked',
                ),
              );
        }
        return _session(
          await (_db.select(
            _db.attendanceSessions,
          )..where((s) => s.id.equals(id))).getSingle(),
        );
      });
    } on SqliteException catch (error) {
      if (error.extendedResultCode ==
              SqlExtendedError.SQLITE_CONSTRAINT_UNIQUE &&
          await getOpenSession(classId) != null) {
        throw const AttendanceRepositoryException(
          AttendanceFailure.sessionAlreadyOpen,
        );
      }
      rethrow;
    }
  }

  @override
  Future<domain.AttendanceSession?> getOpenSession(int classId) async {
    final row =
        await (_db.select(_db.attendanceSessions)..where(
              (s) => s.classId.equals(classId) & s.status.equals('open'),
            ))
            .getSingleOrNull();
    return row == null ? null : _session(row);
  }

  Future<void> _ensureOpen(int sessionId) async {
    final session =
        await (_db.select(_db.attendanceSessions)
              ..where((s) => s.id.equals(sessionId) & s.status.equals('open')))
            .getSingleOrNull();
    if (session == null) {
      throw const AttendanceRepositoryException(
        AttendanceFailure.sessionNotOpen,
      );
    }
  }

  @override
  Future<void> setStatus({
    required int studentId,
    required int sessionId,
    required AttendanceStatus status,
    required DateTime checkedAtUtc,
  }) => _db.transaction(() async {
    await _ensureOpen(sessionId);
    final count =
        await (_db.update(_db.attendances)..where(
              (a) =>
                  a.sessionId.equals(sessionId) & a.studentId.equals(studentId),
            ))
            .write(
              AttendancesCompanion(
                status: Value(status.databaseValue),
                markedAtUtc: Value(
                  status == AttendanceStatus.unmarked
                      ? null
                      : _timestamp(checkedAtUtc),
                ),
              ),
            );
    if (count != 1) {
      throw const AttendanceRepositoryException(
        AttendanceFailure.attendanceNotFound,
      );
    }
  });

  @override
  Future<void> markSessionPresent({
    required int sessionId,
    required DateTime checkedAtUtc,
    bool replaceExisting = false,
  }) => _db.transaction(() async {
    await _ensureOpen(sessionId);
    if (!replaceExisting) {
      final others =
          await (_db.select(_db.attendances)..where(
                (a) =>
                    a.sessionId.equals(sessionId) &
                    a.status.isNotIn(['unmarked', 'present']),
              ))
              .get();
      if (others.isNotEmpty) {
        throw const AttendanceRepositoryException(
          AttendanceFailure.confirmationRequired,
        );
      }
    }
    await (_db.update(
      _db.attendances,
    )..where((a) => a.sessionId.equals(sessionId))).write(
      AttendancesCompanion(
        status: const Value('present'),
        markedAtUtc: Value(_timestamp(checkedAtUtc)),
      ),
    );
  });

  @override
  Future<void> closeSession({
    required int sessionId,
    required DateTime closedAtUtc,
  }) => _db.transaction(() async {
    await _ensureOpen(sessionId);
    final timestamp = _timestamp(closedAtUtc);
    await (_db.update(_db.attendances)..where(
          (a) => a.sessionId.equals(sessionId) & a.status.equals('unmarked'),
        ))
        .write(
          AttendancesCompanion(
            status: const Value('absent'),
            markedAtUtc: Value(timestamp),
          ),
        );
    await (_db.update(
      _db.attendanceSessions,
    )..where((s) => s.id.equals(sessionId))).write(
      AttendanceSessionsCompanion(
        status: const Value('closed'),
        closedAtUtc: Value(timestamp),
      ),
    );
  });

  @override
  Future<void> cancelSession(int sessionId) => _db.transaction(() async {
    await _ensureOpen(sessionId);
    await (_db.delete(
      _db.attendanceSessions,
    )..where((s) => s.id.equals(sessionId))).go();
  });

  @override
  Future<List<AttendanceRecord>> getSessionAttendances(int sessionId) async {
    final rows =
        await (_db.select(_db.attendances)
              ..where((a) => a.sessionId.equals(sessionId))
              ..orderBy([
                (a) => OrderingTerm(expression: a.lastNameSnapshot),
                (a) => OrderingTerm(expression: a.firstNameSnapshot),
              ]))
            .get();
    return rows
        .map(
          (row) => AttendanceRecord(
            id: row.id,
            studentId: row.studentId,
            sessionId: row.sessionId,
            status: AttendanceStatus.fromDatabase(row.status),
            lastName: row.lastNameSnapshot,
            firstName: row.firstNameSnapshot,
            externalId: row.studentExternalIdSnapshot,
            checkedAtUtc: row.markedAtUtc == null
                ? null
                : DateTime.parse(row.markedAtUtc!),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<
    List<({domain.AttendanceSession session, List<AttendanceRecord> records})>
  >
  getAttendanceExport() => _db.transaction(() async {
    final sessions = await getSessionHistory();
    final result =
        <
          ({domain.AttendanceSession session, List<AttendanceRecord> records})
        >[];
    for (final session in sessions) {
      result.add((
        session: session,
        records: await getSessionAttendances(session.id!),
      ));
    }
    return result;
  });

  @override
  Future<List<domain.AttendanceSession>> getSessionHistory({
    int? classId,
    DateTime? from,
    DateTime? through,
  }) async {
    final query = _db.select(_db.attendanceSessions);
    if (classId != null) query.where((s) => s.classId.equals(classId));
    if (from != null) {
      query.where(
        (s) => s.sessionDate.isBiggerOrEqualValue(
          from.toIso8601String().substring(0, 10),
        ),
      );
    }
    if (through != null) {
      query.where(
        (s) => s.sessionDate.isSmallerOrEqualValue(
          through.toIso8601String().substring(0, 10),
        ),
      );
    }
    return (await query.get()).map(_session).toList(growable: false);
  }
}
