import 'package:drift/drift.dart';

import '../../../core/name_normalization.dart';
import '../../../data/database/app_database.dart' hide Student;
import '../../../data/database/app_database.dart' as db show Student;
import '../../../data/repositories/drift_class_repository.dart';
import '../../../domain/entities/classroom.dart';
import '../../../domain/entities/student.dart';
import '../../../domain/repositories/class_repository.dart';
import '../../../domain/repositories/student_repository.dart';
import 'csv_import_models.dart';
import 'student_csv_parser.dart';

class StudentCsvImport {
  StudentCsvImport(
    this._db,
    this._students,
    this._parser, {
    ClassRepository? classes,
  }) : _classes = classes ?? DriftClassRepository(_db);

  final AppDatabase _db;
  final StudentRepository _students;
  final StudentCsvParser _parser;
  final ClassRepository _classes;

  Future<ImportPreview> preview(
    int? classId,
    List<int> bytes, {
    CsvColumnMapping? mapping,
  }) async {
    mapping ??= _parser.automaticMapping(_parser.headers(bytes));
    if (mapping == null) {
      throw const ImportException(ImportFailure.invalidHeader);
    }
    final rows = _parser.parse(bytes, mapping: mapping);
    return _db.transaction(() => _preview(classId, rows, mapping!));
  }

  String _classKey(String name) => normalizedNameKey(name);

  Future<ImportPreview> _preview(
    int? classId,
    List<CsvStudentRow> rows,
    CsvColumnMapping mapping,
  ) async {
    final classes = await (_db.select(
      _db.classes,
    )..where((c) => c.archivedAtUtc.isNull())).get();
    final byKey = <String, List<ClassesData>>{};
    for (final classroom in classes) {
      (byKey[_classKey(classroom.name)] ??= []).add(classroom);
    }
    ClassesData? targetFor(String name) {
      final matches = byKey[_classKey(name)] ?? [];
      if (matches.length > 1) {
        throw const ImportException(ImportFailure.ambiguousClass);
      }
      return matches.isEmpty ? null : matches.single;
    }

    final byId = {for (final c in classes) c.id: c};
    if (mapping.className == null && !byId.containsKey(classId)) {
      throw const ImportException(ImportFailure.classUnavailable);
    }
    final targetIds = <int>{};
    for (final row in rows.where((row) => row.errors.isEmpty)) {
      final target = mapping.className == null
          ? byId[classId]
          : targetFor(row.className!);
      if (target != null) targetIds.add(target.id);
    }
    if (mapping.className == null) targetIds.add(classId!);
    if (targetIds.isNotEmpty) {
      final open =
          await (_db.select(_db.attendanceSessions)
                ..where(
                  (s) => s.classId.isIn(targetIds) & s.status.equals('open'),
                )
                ..limit(1))
              .getSingleOrNull();
      if (open != null) throw const ImportException(ImportFailure.openSession);
    }
    final existing = targetIds.isEmpty
        ? <db.Student>[]
        : await (_db.select(
            _db.students,
          )..where((s) => s.classId.isIn(targetIds))).get();
    final ids = existing
        .where((s) => s.externalId != null)
        .map((s) => (s.classId, s.externalId!))
        .toSet();
    final names = existing
        .where((s) => s.archivedAtUtc == null)
        .map(
          (s) => (
            s.classId,
            normalizedNameKey(s.lastName),
            normalizedNameKey(s.firstName),
          ),
        )
        .toSet();
    final fileIds = <(String, String)>{};
    final fileNames = <(String, String, String)>{};
    final idCounts = <(String, String), int>{};
    String key(CsvStudentRow row) =>
        mapping.className == null ? '#$classId' : _classKey(row.className!);
    for (final row in rows.where((row) => row.errors.isEmpty)) {
      if (row.externalId != null) {
        idCounts.update(
          (key(row), row.externalId!),
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final results = <ImportPreviewRow>[];
    for (final row in rows) {
      if (row.errors.isNotEmpty) {
        final className = row.className;
        final validClassName =
            className != null &&
            className.isNotEmpty &&
            className.runes.length <= 100 &&
            !className.contains('\u0000');
        final target = mapping.className == null
            ? byId[classId]
            : validClassName
            ? targetFor(className)
            : null;
        results.add(
          ImportPreviewRow(
            row,
            ImportRowStatus.rejected,
            row.errors.join(' '),
            targetClassId: target?.id,
            targetClassName: mapping.className == null
                ? target?.name
                : validClassName
                ? className
                : null,
          ),
        );
        continue;
      }
      final target = mapping.className == null
          ? byId[classId]
          : targetFor(row.className!);
      final targetName = mapping.className == null
          ? target!.name
          : row.className;
      final idKey = row.externalId == null ? null : (key(row), row.externalId!);
      final nameKey = (
        key(row),
        normalizedNameKey(row.lastName),
        normalizedNameKey(row.firstName),
      );
      ImportRowStatus status;
      String? message;
      if (row.externalId != null &&
          target != null &&
          ids.contains((target.id, row.externalId!))) {
        status = ImportRowStatus.duplicateId;
        message = 'Identifiant déjà présent dans cette classe, éventuellement chez un élève archivé.';
      } else if (idKey != null && !fileIds.add(idKey)) {
        status = ImportRowStatus.duplicateFileId;
        message = 'Identifiant répété dans le fichier : une seule ligne peut être retenue.';
      } else if (row.externalId == null &&
          ((target != null &&
                  names.contains((
                    target.id,
                    normalizedNameKey(row.lastName),
                    normalizedNameKey(row.firstName),
                  ))) ||
              fileNames.contains(nameKey))) {
        status = ImportRowStatus.potentialDuplicate;
        message = 'Nom et prénom déjà présents : confirmer s’il s’agit d’un autre élève.';
      } else {
        status = ImportRowStatus.valid;
        if (idKey != null && idCounts[idKey] != 1) {
          message = 'Identifiant répété dans le fichier : une seule ligne peut être retenue.';
        }
      }
      fileNames.add(nameKey);
      results.add(
        ImportPreviewRow(
          row,
          status,
          message,
          targetClassId: target?.id,
          targetClassName: targetName,
        ),
      );
    }
    return ImportPreview(
      classId: classId,
      rows: List.unmodifiable(results),
      mapping: mapping,
    );
  }

  Future<int> import({
    required ImportPreview preview,
    required List<int> bytes,
    required Set<int> selectedLines,
  }) async {
    if (selectedLines.isEmpty) {
      throw const ImportException(ImportFailure.noSelection);
    }
    final parsed = _parser.parse(bytes, mapping: preview.mapping);
    return _db.transaction(() async {
      final current = await _preview(preview.classId, parsed, preview.mapping);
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
            before.student.className != now.student.className ||
            before.student.rawFullName != now.student.rawFullName ||
            before.targetClassId != now.targetClassId ||
            before.targetClassName != now.targetClassName ||
            before.status != now.status ||
            before.message != now.message) {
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
      final selected = current.rows
          .where((row) => selectedLines.contains(row.student.line))
          .toList();
      final selectedIds = <(String, String)>{};
      for (final row in selected) {
        final id = row.student.externalId;
        if (id != null &&
            !selectedIds.add((_classKey(row.targetClassName!), id))) {
          throw const ImportException(ImportFailure.stalePreview);
        }
      }
      final createdClasses = <String, int>{};
      for (final row in selected) {
        var targetId = row.targetClassId;
        if (targetId == null) {
          final name = row.targetClassName!;
          final key = _classKey(name);
          targetId = createdClasses[key];
          if (targetId == null) {
            final created = await _classes.createClass(
              Classroom(id: null, name: name),
            );
            targetId = created.id!;
            createdClasses[key] = targetId;
          }
        }
        await _students.createStudent(
          Student(
            id: null,
            classId: targetId,
            lastName: row.student.lastName,
            firstName: row.student.firstName,
            externalId: row.student.externalId,
          ),
        );
      }
      return selectedLines.length;
    });
  }
}
