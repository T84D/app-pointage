import 'package:drift/drift.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../../../data/database/app_database.dart' hide Student;
import '../../../data/database/app_database.dart' as db show Student;
import '../../../domain/entities/student.dart';
import '../../../domain/repositories/student_repository.dart';
import 'csv_import_models.dart';
import 'student_csv_parser.dart';

class StudentCsvImport {
  const StudentCsvImport(
    this._db,
    this._students,
    this._parser, {
    DateTime Function()? clock,
  }) : _clock = clock;

  final AppDatabase _db;
  final StudentRepository _students;
  final StudentCsvParser _parser;
  final DateTime Function()? _clock;

  Future<ImportPreview> preview(List<int> bytes, ImportMode mode) async {
    final rows = _parser.parse(bytes);
    return _db.transaction(() => _preview(rows, mode));
  }

  Future<ImportPreview> _preview(
    List<CsvStudentRow> rows,
    ImportMode mode,
  ) async {
    final allClasses = await _db.select(_db.classes).get();
    if (mode == ImportMode.replace) {
      final openSession = await (_db.select(_db.attendanceSessions)
            ..where((session) => session.status.equals('open'))
            ..limit(1))
          .getSingleOrNull();
      if (openSession != null) {
        throw const ImportException(ImportFailure.openSession);
      }
    }

    final existingClassKeys = allClasses.map((row) => row.nameKey).toSet();
    final seen = <String>{};
    final result = <ImportPreviewRow>[];
    for (final row in rows) {
      if (row.errors.isNotEmpty) {
        result.add(ImportPreviewRow(
          row,
          ImportRowStatus.rejected,
          row.errors.join(' '),
        ));
        continue;
      }
      final duplicateKey = [
        _classKey(row.className),
        row.lastName.toLowerCase(),
        row.firstName.toLowerCase(),
        row.dateOfBirth ?? '',
      ].join('\u0000');
      if (!seen.add(duplicateKey)) {
        result.add(ImportPreviewRow(
          row,
          ImportRowStatus.rejected,
          'Cette personne apparaît plusieurs fois dans la même classe.',
        ));
      } else if (mode == ImportMode.add &&
          existingClassKeys.contains(_classKey(row.className))) {
        result.add(ImportPreviewRow(
          row,
          ImportRowStatus.existingClass,
          'Classe déjà présente : cette ligne ne modifiera pas ses élèves.',
        ));
      } else {
        result.add(ImportPreviewRow(row, ImportRowStatus.valid, null));
      }
    }
    final roster = await _db.customSelect('''
      SELECT Students.id, Students.class_id, Students.last_name,
        Students.first_name, Students.external_id, Students.archived_at_utc,
        StudentDetails.date_of_birth, StudentDetails.address,
        StudentDetails.postal_code, StudentDetails.city, StudentDetails.phone,
        StudentDetails.email, StudentDetails.status
      FROM Students LEFT JOIN StudentDetails
        ON StudentDetails.student_id = Students.id
      ORDER BY Students.id
    ''').get();
    final snapshot = [
      ...allClasses.map((row) => [
            row.id,
            row.nameKey,
            row.archivedAtUtc,
          ].join('\u0000')),
      ...roster.map((row) => [
            row.read<int>('id'),
            row.read<int>('class_id'),
            row.read<String>('last_name'),
            row.read<String>('first_name'),
            row.read<String?>('external_id'),
            row.read<String?>('archived_at_utc'),
            row.read<String?>('date_of_birth'),
            row.read<String?>('address'),
            row.read<String?>('postal_code'),
            row.read<String?>('city'),
            row.read<String?>('phone'),
            row.read<String?>('email'),
            row.read<String?>('status'),
          ].join('\u0000')),
    ].join('\u0001');
    return ImportPreview(
      mode: mode,
      rows: List.unmodifiable(result),
      snapshot: snapshot,
    );
  }

  Future<int> import({
    required ImportPreview preview,
    required List<int> bytes,
  }) async {
    final parsed = _parser.parse(bytes);
    return _db.transaction(() async {
      final current = await _preview(parsed, preview.mode);
      if (!_samePreview(preview, current)) {
        throw const ImportException(ImportFailure.stalePreview);
      }
      final invalid = current.rows
          .where((row) => row.status == ImportRowStatus.rejected)
          .toList();
      if (invalid.isNotEmpty) {
        throw ImportException(
          ImportFailure.invalidRows,
          message: 'Corrigez les lignes invalides avant de lancer l’import.',
        );
      }

      final rowsToImport = current.rows
          .where((row) => row.status == ImportRowStatus.valid)
          .map((row) => row.student)
          .toList();
      if (preview.mode == ImportMode.replace) {
        await _replaceClasses(rowsToImport);
      } else {
        await _addClasses(rowsToImport);
      }
      return rowsToImport.length;
    });
  }

  Future<void> _addClasses(List<CsvStudentRow> rows) async {
    final grouped = _groupByClass(rows);
    final existingClasses = await _db.select(_db.classes).get();
    final existingByKey = {for (final row in existingClasses) row.nameKey: row};
    for (final entry in grouped.entries) {
      if (existingByKey.containsKey(entry.key)) continue;
      final classId = await _getOrCreateClass(entry.value.first.className);
      for (final student in entry.value) {
        await _students.createStudent(_student(student, classId));
      }
    }
  }

  Future<void> _replaceClasses(List<CsvStudentRow> rows) async {
    final grouped = _groupByClass(rows);
    final classes = await _db.select(_db.classes).get();
    final byKey = <String, ClassesData>{
      for (final row in classes.where((row) => row.archivedAtUtc == null))
        row.nameKey: row,
    };
    for (final row in classes.where((row) => row.archivedAtUtc != null)) {
      byKey.putIfAbsent(row.nameKey, () => row);
    }
    final keptClassIds = <int>{};
    for (final entry in grouped.entries) {
      final classId = await _getOrCreateClass(
        entry.value.first.className,
        existing: byKey[entry.key],
      );
      keptClassIds.add(classId);
      await _replaceStudents(classId, entry.value);
    }

    final removedClasses =
        classes.where((row) => !keptClassIds.contains(row.id));
    for (final classroom in removedClasses) {
      await _removeClass(classroom.id);
    }
  }

  Map<String, List<CsvStudentRow>> _groupByClass(List<CsvStudentRow> rows) {
    final grouped = <String, List<CsvStudentRow>>{};
    for (final row in rows) {
      grouped.putIfAbsent(_classKey(row.className), () => []).add(row);
    }
    return grouped;
  }

  Future<int> _getOrCreateClass(
    String className, {
    ClassesData? existing,
  }) async {
    final normalizedName = unorm.nfc(
      className.trim().replaceAll(RegExp(r'\s+'), ' '),
    );
    var existingClass = existing;
    if (existingClass == null) {
      existingClass = await (_db.select(_db.classes)
            ..where((row) => row.nameKey.equals(_classKey(className)))
            ..limit(1))
          .getSingleOrNull();
    }
    if (existingClass != null) {
      await (_db.update(_db.classes)
            ..where((row) => row.id.equals(existingClass.id)))
          .write(ClassesCompanion(
        name: Value(normalizedName),
        nameKey: Value(_classKey(normalizedName)),
        archivedAtUtc: const Value(null),
      ));
      return existingClass.id;
    }
    final now = (_clock ?? DateTime.now)().toUtc().toIso8601String();
    final timestamp = '${now.substring(0, 23)}Z';
    final id = await _db.into(_db.classes).insert(ClassesCompanion.insert(
          name: normalizedName,
          nameKey: _classKey(normalizedName),
          createdAtUtc: timestamp,
        ));
    return id;
  }

  Future<void> _replaceStudents(
    int classId,
    List<CsvStudentRow> imported,
  ) async {
    final existing = await (_db.select(_db.students)
          ..where((row) => row.classId.equals(classId)))
        .get();
    final details = await _db.customSelect(
      '''
      SELECT student_id, date_of_birth FROM StudentDetails
      JOIN Students ON Students.id = StudentDetails.student_id
      WHERE Students.class_id = ?
      ''',
      variables: [Variable.withInt(classId)],
    ).get();
    final birthDates = {
      for (final row in details)
        row.read<int>('student_id'): row.read<String?>('date_of_birth'),
    };
    final byIdentity = <String, List<db.Student>>{};
    for (final student in existing) {
      final identity = _studentKey(
        student.lastName,
        student.firstName,
        birthDates[student.id],
      );
      byIdentity.putIfAbsent(identity, () => []).add(student);
    }

    final retained = <int>{};
    for (final row in imported) {
      final candidates = byIdentity[_studentKey(
        row.lastName,
        row.firstName,
        row.dateOfBirth,
      )];
      final student = candidates == null || candidates.isEmpty
          ? null
          : candidates.removeAt(0);
      if (student == null) {
        await _students.createStudent(_student(row, classId));
        continue;
      }
      retained.add(student.id);
      if (student.archivedAtUtc != null) {
        await _students.restoreStudent(student.id);
      }
      await _students.updateStudent(
        id: student.id,
        lastName: row.lastName,
        firstName: row.firstName,
        externalId: student.externalId,
        dateOfBirth: row.dateOfBirth,
        address: row.address,
        postalCode: row.postalCode,
        city: row.city,
        phone: row.phone,
        email: row.email,
        status: row.status,
      );
    }

    for (final student in existing) {
      if (retained.contains(student.id)) continue;
      final attendance = await (_db.select(_db.attendances)
            ..where((row) => row.studentId.equals(student.id))
            ..limit(1))
          .getSingleOrNull();
      if (attendance == null) {
        await (_db.delete(_db.students)
              ..where((row) => row.id.equals(student.id)))
            .go();
      } else if (student.archivedAtUtc == null) {
        await (_db.update(_db.students)
              ..where((row) => row.id.equals(student.id)))
            .write(StudentsCompanion(
          archivedAtUtc: Value(_timestamp()),
        ));
      }
    }
  }

  Future<void> _removeClass(int classId) async {
    final session = await (_db.select(_db.attendanceSessions)
          ..where((row) => row.classId.equals(classId))
          ..limit(1))
        .getSingleOrNull();
    final students = await (_db.select(_db.students)
          ..where((row) => row.classId.equals(classId)))
        .get();
    for (final student in students) {
      final attendance = await (_db.select(_db.attendances)
            ..where((row) => row.studentId.equals(student.id))
            ..limit(1))
          .getSingleOrNull();
      if (attendance == null) {
        await (_db.delete(_db.students)
              ..where((row) => row.id.equals(student.id)))
            .go();
      } else if (student.archivedAtUtc == null) {
        await (_db.update(_db.students)
              ..where((row) => row.id.equals(student.id)))
            .write(StudentsCompanion(
          archivedAtUtc: Value(_timestamp()),
        ));
      }
    }
    if (session == null) {
      await (_db.delete(_db.classes)
            ..where((row) => row.id.equals(classId)))
          .go();
    } else {
      await (_db.update(_db.classes)
            ..where((row) => row.id.equals(classId)))
          .write(ClassesCompanion(archivedAtUtc: Value(_timestamp())));
    }
  }

  Student _student(CsvStudentRow row, int classId) => Student(
        id: null,
        classId: classId,
        lastName: row.lastName,
        firstName: row.firstName,
        dateOfBirth: row.dateOfBirth,
        address: row.address,
        postalCode: row.postalCode,
        city: row.city,
        phone: row.phone,
        email: row.email,
        status: row.status,
      );

  String _studentKey(String lastName, String firstName, String? dateOfBirth) =>
      '${unorm.nfc(lastName.trim().toLowerCase())}\u0000'
      '${unorm.nfc(firstName.trim().toLowerCase())}\u0000${dateOfBirth ?? ''}';

  String _classKey(String name) =>
      unorm.nfc(name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase());

  String _timestamp() {
    final isoTimestamp = (_clock ?? DateTime.now)().toUtc().toIso8601String();
    return '${isoTimestamp.substring(0, 23)}Z';
  }

  bool _samePreview(ImportPreview before, ImportPreview after) {
    if (before.mode != after.mode ||
        before.snapshot != after.snapshot ||
        before.rows.length != after.rows.length) {
      return false;
    }
    for (var i = 0; i < before.rows.length; i++) {
      final old = before.rows[i];
      final current = after.rows[i];
      final a = old.student;
      final b = current.student;
      if (old.status != current.status ||
          a.line != b.line ||
          a.lastName != b.lastName ||
          a.firstName != b.firstName ||
          a.dateOfBirth != b.dateOfBirth ||
          a.address != b.address ||
          a.postalCode != b.postalCode ||
          a.city != b.city ||
          a.phone != b.phone ||
          a.email != b.email ||
          a.status != b.status ||
          a.className != b.className) {
        return false;
      }
    }
    return true;
  }
}
