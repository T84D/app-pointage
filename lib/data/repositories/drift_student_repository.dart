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
    final details =
        await _db.customSelect('SELECT * FROM StudentDetails').get();
    final detailsByStudentId = {
      for (final row in details) row.read<int>('student_id'): row,
    };
    return rows.where((row) {
          final name =
              unorm.nfc('${row.lastName} ${row.firstName}'.toLowerCase());
          return terms.every(name.contains);
        }).map((row) {
          final detail = detailsByStudentId[row.id];
          return Student(
              id: row.id,
              classId: row.classId,
              lastName: row.lastName,
              firstName: row.firstName,
              externalId: row.externalId,
              dateOfBirth: detail?.read<String?>('date_of_birth'),
              address: detail?.read<String?>('address'),
              postalCode: detail?.read<String?>('postal_code'),
              city: detail?.read<String?>('city'),
              phone: detail?.read<String?>('phone'),
              email: detail?.read<String?>('email'),
              status: detail?.read<String?>('status'),
            );
        })
        .toList(growable: false);
  }

  @override
  Future<void> createStudent(Student student) async {
    if (student.id != null) {
      throw const StudentRepositoryException(StudentFailure.invalidStudent);
    }
    final fields = _fields(
      student.lastName,
      student.firstName,
      student.externalId,
      student.dateOfBirth,
      student.address,
      student.postalCode,
      student.city,
      student.phone,
      student.email,
      student.status,
    );
    await _translate(() => _db.transaction(() async {
          await _requireActiveClass(student.classId);
          final id = await _db.into(_db.students).insert(StudentsCompanion.insert(
                classId: student.classId,
                lastName: fields.lastName,
                firstName: fields.firstName,
                externalId: Value(fields.externalId),
                createdAtUtc: _timestamp(),
              ));
          await _writeDetails(id, fields);
        }));
  }

  @override
  Future<void> updateStudent({
    required int id,
    required String lastName,
    required String firstName,
    String? externalId,
    String? dateOfBirth,
    String? address,
    String? postalCode,
    String? city,
    String? phone,
    String? email,
    String? status,
  }) async {
    final fields = _fields(
      lastName,
      firstName,
      externalId,
      dateOfBirth,
      address,
      postalCode,
      city,
      phone,
      email,
      status,
    );
    await _translate(() => _db.transaction(() async {
          final changed = await (_db.update(_db.students)
                ..where((row) => row.id.equals(id)))
              .write(StudentsCompanion(
            lastName: Value(fields.lastName),
            firstName: Value(fields.firstName),
            externalId: Value(fields.externalId),
          ));
          if (changed == 0) {
            throw const StudentRepositoryException(
                StudentFailure.studentNotFound);
          }
          await _writeDetails(id, fields);
        }));
  }

  Future<void> _writeDetails(
    int studentId,
    ({
      String lastName,
      String firstName,
      String? externalId,
      String? dateOfBirth,
      String? address,
      String? postalCode,
      String? city,
      String? phone,
      String? email,
      String? status,
    }) fields,
  ) async {
    await _db.customStatement(
      '''
      INSERT INTO StudentDetails (
        student_id, date_of_birth, address, postal_code, city, phone, email, status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(student_id) DO UPDATE SET
        date_of_birth = excluded.date_of_birth,
        address = excluded.address,
        postal_code = excluded.postal_code,
        city = excluded.city,
        phone = excluded.phone,
        email = excluded.email,
        status = excluded.status
      ''',
      [
        Variable.withInt(studentId),
        Variable.withString(fields.dateOfBirth),
        Variable.withString(fields.address),
        Variable.withString(fields.postalCode),
        Variable.withString(fields.city),
        Variable.withString(fields.phone),
        Variable.withString(fields.email),
        Variable.withString(fields.status),
      ],
    );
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

  ({
    String lastName,
    String firstName,
    String? externalId,
    String? dateOfBirth,
    String? address,
    String? postalCode,
    String? city,
    String? phone,
    String? email,
    String? status,
  }) _fields(
    String lastName,
    String firstName,
    String? externalId,
    String? dateOfBirth,
    String? address,
    String? postalCode,
    String? city,
    String? phone,
    String? email,
    String? status,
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
    final birthDate = _optional(dateOfBirth);
    if (birthDate != null && !_isIsoDate(birthDate)) {
      throw const StudentRepositoryException(StudentFailure.invalidDateOfBirth);
    }
    final normalizedAddress = _optional(address);
    final normalizedPostalCode = _optional(postalCode);
    final normalizedCity = _optional(city);
    final normalizedPhone = _optional(phone);
    final normalizedEmail = _optional(email);
    final normalizedStatus = _optional(status);
    if ((normalizedAddress?.runes.length ?? 0) > 500 ||
        (normalizedPostalCode?.runes.length ?? 0) > 20 ||
        (normalizedCity?.runes.length ?? 0) > 100 ||
        (normalizedPhone?.runes.length ?? 0) > 50 ||
        (normalizedEmail?.runes.length ?? 0) > 254 ||
        (normalizedStatus?.runes.length ?? 0) > 100) {
      throw const StudentRepositoryException(
        StudentFailure.invalidStudentProfile,
      );
    }
    return (
      lastName: last,
      firstName: first,
      externalId: external == null || external.isEmpty ? null : external,
      dateOfBirth: birthDate,
      address: normalizedAddress,
      postalCode: normalizedPostalCode,
      city: normalizedCity,
      phone: normalizedPhone,
      email: normalizedEmail,
      status: normalizedStatus,
    );
  }

  String? _optional(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }

  bool _isIsoDate(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) return false;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime.utc(year, month, day);
    return date.year == year && date.month == month && date.day == day;
  }

  String _timestamp() =>
      '${_clock().toUtc().toIso8601String().substring(0, 23)}Z';
}
