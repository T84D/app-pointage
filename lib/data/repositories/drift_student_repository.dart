import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';
import '../../domain/repositories/student_repository_exception.dart';
import '../database/app_database.dart' hide Student;
import '../database/app_database.dart' as db show Student;

class DriftStudentRepository implements StudentRepository {
  DriftStudentRepository(this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Future<List<Student>> getStudents({
    required int classId,
    bool archived = false,
    String? search,
  }) async {
    final rows = await (_db.select(_db.students)
          ..where((row) =>
              row.classId.equals(classId) &
              (archived
                  ? row.archivedAtUtc.isNotNull()
                  : row.archivedAtUtc.isNull()))
          ..orderBy([
            (row) => OrderingTerm(expression: row.lastName),
            (row) => OrderingTerm(expression: row.firstName),
          ]))
        .get();
    final terms = unorm
        .nfc(search?.trim().toLowerCase() ?? '')
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty);
    return rows
        .where((row) {
          final name =
              unorm.nfc('${row.lastName} ${row.firstName}'.toLowerCase());
          return terms.every(name.contains);
        })
        .map((row) => Student(
              id: row.id,
              classId: row.classId,
              lastName: row.lastName,
              firstName: row.firstName,
              externalId: row.externalId,
            ))
        .toList(growable: false);
  }

  @override
  Future<void> createStudent(Student student) async {
    if (student.id != null) {
      throw const StudentRepositoryException(StudentFailure.invalidStudent);
    }
    final fields =
        _fields(student.lastName, student.firstName, student.externalId);
    await _translate(() => _db.transaction(() async {
          await _requireActiveClass(student.classId);
          await _db.into(_db.students).insert(StudentsCompanion.insert(
                classId: student.classId,
                lastName: fields.lastName,
                firstName: fields.firstName,
                externalId: Value(fields.externalId),
                createdAtUtc: _timestamp(),
              ));
        }));
  }

  @override
  Future<void> updateStudent({
    required int id,
    required String lastName,
    required String firstName,
    String? externalId,
  }) async {
    final fields = _fields(lastName, firstName, externalId);
    await _translate(() async {
      final changed = await (_db.update(_db.students)
            ..where((row) => row.id.equals(id)))
          .write(StudentsCompanion(
        lastName: Value(fields.lastName),
        firstName: Value(fields.firstName),
        externalId: Value(fields.externalId),
      ));
      if (changed == 0) {
        throw const StudentRepositoryException(StudentFailure.studentNotFound);
      }
    });
  }

  @override
  Future<void> archiveStudent(int id) async {
    await _translate(() => _db.transaction(() async {
          final student = await _requireStudent(id);
          if (student.archivedAtUtc != null) {
            throw const StudentRepositoryException(
                StudentFailure.alreadyArchived);
          }
          await (_db.update(_db.students)..where((row) => row.id.equals(id)))
              .write(StudentsCompanion(archivedAtUtc: Value(_timestamp())));
        }));
  }

  @override
  Future<void> restoreStudent(int id) async {
    await _translate(() => _db.transaction(() async {
          final student = await _requireStudent(id);
          if (student.archivedAtUtc == null) {
            throw const StudentRepositoryException(
                StudentFailure.alreadyActive);
          }
          await _requireActiveClass(student.classId);
          await (_db.update(_db.students)..where((row) => row.id.equals(id)))
              .write(const StudentsCompanion(archivedAtUtc: Value(null)));
        }));
  }

  @override
  Future<void> transferStudent(int id, int targetClassId) async {
    await _translate(() => _db.transaction(() async {
          final student = await _requireStudent(id);
          if (student.classId == targetClassId) {
            throw const StudentRepositoryException(StudentFailure.sameClass);
          }
          await _requireActiveClass(targetClassId);
          await (_db.update(_db.students)..where((row) => row.id.equals(id)))
              .write(StudentsCompanion(classId: Value(targetClassId)));
        }));
  }

  @override
  Future<void> deleteStudent(int id) async {
    await _translate(() => _db.transaction(() async {
          await _requireStudent(id);
          final attendance = await (_db.select(_db.attendances)
                ..where((row) => row.studentId.equals(id))
                ..limit(1))
              .getSingleOrNull();
          if (attendance != null) {
            throw const StudentRepositoryException(
                StudentFailure.hasAttendance);
          }
          await (_db.delete(_db.students)..where((row) => row.id.equals(id)))
              .go();
        }));
  }

  Future<db.Student> _requireStudent(int id) async {
    final student = await (_db.select(_db.students)
          ..where((row) => row.id.equals(id)))
        .getSingleOrNull();
    if (student == null) {
      throw const StudentRepositoryException(StudentFailure.studentNotFound);
    }
    return student;
  }

  Future<void> _requireActiveClass(int id) async {
    final classroom = await (_db.select(_db.classes)
          ..where((row) => row.id.equals(id) & row.archivedAtUtc.isNull()))
        .getSingleOrNull();
    if (classroom == null) {
      throw const StudentRepositoryException(StudentFailure.classNotActive);
    }
  }

  Future<T> _translate<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on SqliteException catch (error) {
      if (error.extendedResultCode ==
              SqlExtendedError.SQLITE_CONSTRAINT_UNIQUE &&
          error.message.contains('Students.class_id, Students.external_id')) {
        throw const StudentRepositoryException(
            StudentFailure.duplicateExternalId);
      }
      if (error.extendedResultCode ==
              SqlExtendedError.SQLITE_CONSTRAINT_TRIGGER &&
          error.message.contains('student_has_open_session')) {
        throw const StudentRepositoryException(StudentFailure.openSession);
      }
      if (error.extendedResultCode ==
          SqlExtendedError.SQLITE_CONSTRAINT_FOREIGNKEY) {
        throw const StudentRepositoryException(StudentFailure.hasAttendance);
      }
      rethrow;
    }
  }

  ({String lastName, String firstName, String? externalId}) _fields(
    String lastName,
    String firstName,
    String? externalId,
  ) {
    final last = unorm.nfc(lastName.trim());
    final first = unorm.nfc(firstName.trim());
    if (last.isEmpty || last.runes.length > 100) {
      throw const StudentRepositoryException(StudentFailure.invalidLastName);
    }
    if (first.isEmpty || first.runes.length > 100) {
      throw const StudentRepositoryException(StudentFailure.invalidFirstName);
    }
    final external = externalId?.trim();
    return (
      lastName: last,
      firstName: first,
      externalId: external == null || external.isEmpty ? null : external,
    );
  }

  String _timestamp() =>
      '${_clock().toUtc().toIso8601String().substring(0, 23)}Z';
}
