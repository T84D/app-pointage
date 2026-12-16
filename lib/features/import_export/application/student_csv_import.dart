import 'package:drift/drift.dart';

import '../../../data/database/app_database.dart' hide Student;
import '../../../domain/entities/student.dart';
import '../../../domain/repositories/student_repository.dart';
import 'csv_import_models.dart';
import 'student_csv_parser.dart';

class StudentCsvImport {
  const StudentCsvImport(this._db, this._students, this._parser);

  final AppDatabase _db;
  final StudentRepository _students;
  final StudentCsvParser _parser;

  Future<ImportPreview> preview(int classId, List<int> bytes) async {
    final rows = _parser.parse(bytes);
    return _db.transaction(() => _preview(classId, rows));
  }

  Future<ImportPreview> _preview(int classId, List<CsvStudentRow> rows) async {
    final classroom = await (_db.select(_db.classes)
          ..where((c) => c.id.equals(classId) & c.archivedAtUtc.isNull()))
        .getSingleOrNull();
    if (classroom == null) {
      throw const ImportException(ImportFailure.classUnavailable);
    }
    final openSession = await (_db.select(_db.attendanceSessions)
          ..where((s) => s.classId.equals(classId) & s.status.equals('open'))
          ..limit(1))
        .getSingleOrNull();
    if (openSession != null) {
      throw const ImportException(ImportFailure.openSession);
    }
    final existing = await (_db.select(_db.students)
          ..where((s) => s.classId.equals(classId)))
        .get();
    final ids = existing.map((s) => s.externalId).whereType<String>().toSet();
    final activeNames = existing
        .where((s) => s.archivedAtUtc == null)
        .map((s) => (s.lastName, s.firstName))
        .toSet();
    final fileIds = <String>{};
    final fileNames = <(String, String)>{};
    final results = <ImportPreviewRow>[];
    final idCounts = <String, int>{};
    for (final row in rows) {
      if (row.errors.isEmpty && row.externalId != null) {
        idCounts.update(row.externalId!, (count) => count + 1,
            ifAbsent: () => 1);
      }
    }
    for (final row in rows) {
      if (row.errors.isNotEmpty) {
        results.add(ImportPreviewRow(
            row, ImportRowStatus.rejected, row.errors.join(' ')));
        continue;
      }
      final name = (row.lastName, row.firstName);
      if (row.externalId != null && ids.contains(row.externalId)) {
        results.add(ImportPreviewRow(row, ImportRowStatus.duplicateId,
            'Identifiant déjà présent dans cette classe, éventuellement chez un élève archivé.'));
      } else if (row.externalId != null && !fileIds.add(row.externalId!)) {
        results.add(ImportPreviewRow(row, ImportRowStatus.duplicateFileId,
            'Identifiant répété dans le fichier : une seule ligne peut être retenue.'));
      } else if (row.externalId == null &&
          (activeNames.contains(name) || fileNames.contains(name))) {
        results.add(ImportPreviewRow(row, ImportRowStatus.potentialDuplicate,
            'Nom et prénom déjà présents : confirmer s’il s’agit d’un autre élève.'));
      } else {
        final repeatedId =
            row.externalId != null && idCounts[row.externalId] != 1;
        results.add(ImportPreviewRow(
          row,
          ImportRowStatus.valid,
          repeatedId
              ? 'Identifiant répété dans le fichier : une seule ligne peut être retenue.'
              : null,
        ));
      }
      fileNames.add(name);
    }
    return ImportPreview(classId: classId, rows: List.unmodifiable(results));
  }

  Future<int> import({
    required ImportPreview preview,
    required List<int> bytes,
    required Set<int> selectedLines,
  }) async {
    if (selectedLines.isEmpty) {
      throw const ImportException(ImportFailure.noSelection);
    }
    final parsed = _parser.parse(bytes);
    return _db.transaction(() async {
      final current = await _preview(preview.classId, parsed);
      if (current.rows.length != preview.rows.length) {
        throw const ImportException(ImportFailure.stalePreview);
      }
      final allowed = <int>{};
      for (var i = 0; i < current.rows.length; i++) {
        final before = preview.rows[i];
        final now = current.rows[i];
        if (before.student.line != now.student.line ||
            before.student.lastName != now.student.lastName ||
            before.student.firstName != now.student.firstName ||
            before.student.externalId != now.student.externalId ||
            before.status != now.status) {
          throw const ImportException(ImportFailure.stalePreview);
        }
        if (now.status == ImportRowStatus.valid ||
            now.status == ImportRowStatus.duplicateFileId ||
            now.status == ImportRowStatus.potentialDuplicate) {
          allowed.add(now.student.line);
        }
      }
      if (!allowed.containsAll(selectedLines)) {
        throw const ImportException(ImportFailure.stalePreview);
      }
      final selectedIds = <String>{};
      for (final row in current.rows
          .where((row) => selectedLines.contains(row.student.line))) {
        final externalId = row.student.externalId;
        if (externalId != null && !selectedIds.add(externalId)) {
          throw const ImportException(ImportFailure.stalePreview);
        }
      }
      for (final row in current.rows
          .where((row) => selectedLines.contains(row.student.line))) {
        await _students.createStudent(Student(
          id: null,
          classId: preview.classId,
          lastName: row.student.lastName,
          firstName: row.student.firstName,
          externalId: row.student.externalId,
        ));
      }
      return selectedLines.length;
    });
  }
}
