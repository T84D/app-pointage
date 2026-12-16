import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../../core/name_normalization.dart';
import '../../domain/entities/classroom.dart';
import '../../domain/repositories/class_repository.dart';
import '../../domain/repositories/class_repository_exception.dart';
import '../database/app_database.dart';

class DriftClassRepository implements ClassRepository {
  DriftClassRepository(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final DateTime Function() _clock;

  @override
  Future<List<Classroom>> getClasses({
    bool archived = false,
    String? search,
  }) async {
    final query = _database.select(_database.classes)
      ..where(
        (row) => archived
            ? row.archivedAtUtc.isNotNull()
            : row.archivedAtUtc.isNull(),
      )
      ..orderBy([(row) => OrderingTerm(expression: row.name)]);

    final rows = await query.get();
    final normalizedSearch = search == null ? null : normalizedNameKey(search);
    return rows
        .where(
          (row) =>
              normalizedSearch == null ||
              normalizedSearch.isEmpty ||
              normalizedNameKey(row.name).contains(normalizedSearch),
        )
        .map(_toEntity)
        .toList(growable: false);
  }

  @override
  Future<Classroom> createClass(Classroom classroom) async {
    if (classroom.id != null) {
      throw const ClassRepositoryException(ClassRepositoryFailure.invalidClass);
    }

    final fields = _prepareFields(classroom);
    final id = await _withSqliteErrors(
      () => _database.transaction(() async {
        await _ensureNameAvailable(fields.nameKey);
        return _database
            .into(_database.classes)
            .insert(
              ClassesCompanion.insert(
                name: fields.name,
                nameKey: fields.nameKey,
                description: Value(fields.description),
                createdAtUtc: _formatTimestamp(_clock()),
              ),
            );
      }),
    );

    return Classroom(
      id: id,
      name: fields.name,
      description: fields.description,
    );
  }

  @override
  Future<void> updateClass(Classroom classroom) async {
    final id = classroom.id;
    if (id == null) {
      throw const ClassRepositoryException(ClassRepositoryFailure.invalidClass);
    }

    final fields = _prepareFields(classroom);
    final affected = await _withSqliteErrors(
      () => _database.transaction(() async {
        final existing = await (_database.select(
          _database.classes,
        )..where((row) => row.id.equals(id))).getSingleOrNull();
        if (existing != null && existing.archivedAtUtc == null) {
          await _ensureNameAvailable(fields.nameKey, excludingId: id);
        }
        return (_database.update(
          _database.classes,
        )..where((row) => row.id.equals(id))).write(
          ClassesCompanion(
            name: Value(fields.name),
            nameKey: Value(fields.nameKey),
            description: Value(fields.description),
          ),
        );
      }),
    );
    if (affected == 0) {
      throw const ClassRepositoryException(
        ClassRepositoryFailure.classNotFound,
      );
    }
  }

  @override
  Future<void> archiveClass(int id) async {
    await _withSqliteErrors(() async {
      final affected =
          await (_database.update(
                _database.classes,
              )..where((row) => row.id.equals(id) & row.archivedAtUtc.isNull()))
              .write(
                ClassesCompanion(
                  archivedAtUtc: Value(_formatTimestamp(_clock())),
                ),
              );

      if (affected == 0) {
        await _throwForMissingOrWrongStatus(id, expectedArchived: false);
      }
    });
  }

  @override
  Future<void> restoreClass(int id) async {
    await _withSqliteErrors(
      () => _database.transaction(() async {
        final classroom = await (_database.select(
          _database.classes,
        )..where((row) => row.id.equals(id))).getSingleOrNull();
        if (classroom != null && classroom.archivedAtUtc != null) {
          await _ensureNameAvailable(
            normalizedNameKey(classroom.name),
            excludingId: id,
          );
        }
        final affected =
            await (_database.update(_database.classes)..where(
                  (row) => row.id.equals(id) & row.archivedAtUtc.isNotNull(),
                ))
                .write(
                  ClassesCompanion(
                    archivedAtUtc: const Value(null),
                    nameKey: classroom == null
                        ? const Value.absent()
                        : Value(normalizedNameKey(classroom.name)),
                  ),
                );

        if (affected == 0) {
          await _throwForMissingOrWrongStatus(id, expectedArchived: true);
        }
      }),
    );
  }

  @override
  Future<void> deleteClass(int id) async {
    await _withSqliteErrors(
      () => _database.transaction(() async {
        final classroom = await (_database.select(
          _database.classes,
        )..where((row) => row.id.equals(id))).getSingleOrNull();
        if (classroom == null) {
          throw const ClassRepositoryException(
            ClassRepositoryFailure.classNotFound,
          );
        }

        final sessions = await (_database.select(
          _database.attendanceSessions,
        )..where((row) => row.classId.equals(id))).get();
        if (sessions.isNotEmpty) {
          throw const ClassRepositoryException(
            ClassRepositoryFailure.classHasSessions,
          );
        }

        final students = await (_database.select(
          _database.students,
        )..where((row) => row.classId.equals(id))).get();
        if (students.isNotEmpty) {
          throw const ClassRepositoryException(
            ClassRepositoryFailure.classHasStudents,
          );
        }

        final deleted = await (_database.delete(
          _database.classes,
        )..where((row) => row.id.equals(id))).go();
        if (deleted == 0) {
          throw const ClassRepositoryException(
            ClassRepositoryFailure.classNotFound,
          );
        }
      }),
      mapForeignKeyFailure: true,
    );
  }

  Future<void> _throwForMissingOrWrongStatus(
    int id, {
    required bool expectedArchived,
  }) async {
    final classroom = await (_database.select(
      _database.classes,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    if (classroom == null) {
      throw const ClassRepositoryException(
        ClassRepositoryFailure.classNotFound,
      );
    }

    throw ClassRepositoryException(
      expectedArchived
          ? ClassRepositoryFailure.classAlreadyActive
          : ClassRepositoryFailure.classAlreadyArchived,
    );
  }

  Future<void> _ensureNameAvailable(String key, {int? excludingId}) async {
    final active = await (_database.select(
      _database.classes,
    )..where((row) => row.archivedAtUtc.isNull())).get();
    if (active.any(
      (row) => row.id != excludingId && normalizedNameKey(row.name) == key,
    )) {
      throw const ClassRepositoryException(
        ClassRepositoryFailure.nameAlreadyExists,
      );
    }
  }

  Future<T> _withSqliteErrors<T>(
    Future<T> Function() operation, {
    bool mapForeignKeyFailure = false,
  }) async {
    try {
      return await operation();
    } on SqliteException catch (error) {
      if (error.extendedResultCode ==
          SqlExtendedError.SQLITE_CONSTRAINT_UNIQUE) {
        throw const ClassRepositoryException(
          ClassRepositoryFailure.nameAlreadyExists,
        );
      }
      if (error.extendedResultCode ==
              SqlExtendedError.SQLITE_CONSTRAINT_TRIGGER &&
          error.message.contains('class_has_open_session')) {
        throw const ClassRepositoryException(
          ClassRepositoryFailure.classHasOpenSession,
        );
      }
      if (mapForeignKeyFailure &&
          error.extendedResultCode ==
              SqlExtendedError.SQLITE_CONSTRAINT_FOREIGNKEY) {
        throw const ClassRepositoryException(
          ClassRepositoryFailure.classHasReferences,
        );
      }
      rethrow;
    }
  }

  _ClassFields _prepareFields(Classroom classroom) {
    final name = unorm.nfc(
      classroom.name.trim().replaceAll(RegExp(r'\s+'), ' '),
    );
    if (name.isEmpty || name.runes.length > 100) {
      throw const ClassRepositoryException(ClassRepositoryFailure.invalidName);
    }

    final description = classroom.description?.trim();
    final normalizedDescription = description == null || description.isEmpty
        ? null
        : description;
    if (normalizedDescription != null &&
        normalizedDescription.runes.length > 500) {
      throw const ClassRepositoryException(
        ClassRepositoryFailure.invalidDescription,
      );
    }

    final nameKey = normalizedNameKey(name);
    return _ClassFields(
      name: name,
      nameKey: nameKey,
      description: normalizedDescription,
    );
  }

  Classroom _toEntity(ClassesData row) =>
      Classroom(id: row.id, name: row.name, description: row.description);

  String _formatTimestamp(DateTime dateTime) {
    final isoTimestamp = dateTime.toUtc().toIso8601String();
    return '${isoTimestamp.substring(0, 23)}Z';
  }
}

class _ClassFields {
  const _ClassFields({
    required this.name,
    required this.nameKey,
    required this.description,
  });

  final String name;
  final String nameKey;
  final String? description;
}
