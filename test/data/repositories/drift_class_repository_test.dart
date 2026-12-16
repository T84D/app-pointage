import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/core/name_normalization.dart';
import 'package:app_pointage/data/repositories/drift_class_repository.dart';
import 'package:app_pointage/domain/entities/classroom.dart';
import 'package:app_pointage/domain/repositories/class_repository_exception.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const _timestamp = '2026-12-16T08:30:00.000Z';

void main() {
  test('normalizes Unicode names with full case folding', () {
    expect(normalizedNameKey('  STRASSE  '), normalizedNameKey('Straße'));
    expect(normalizedNameKey('E\u0301COLE'), normalizedNameKey('école'));
    expect(normalizedNameKey('ΟΣ'), normalizedNameKey('ος'));
  });

  late AppDatabase database;
  late DriftClassRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftClassRepository(
      database,
      clock: () => DateTime.utc(2026, 12, 16, 8, 30),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('lists active and archived classes separately', () async {
    final active = await repository.createClass(
      const Classroom(id: null, name: '6e A'),
    );
    final archived = await repository.createClass(
      const Classroom(id: null, name: '5e B'),
    );
    await repository.archiveClass(archived.id!);

    expect((await repository.getClasses()).map((classroom) => classroom.name), [
      active.name,
    ]);
    expect(
      (await repository.getClasses(archived: true))
          .map((classroom) => classroom.name),
      [archived.name],
    );
  });

  test('normalizes names before enforcing active-name uniqueness', () async {
    final classroom = await repository.createClass(
      const Classroom(id: null, name: '  E\u0301COLE   A  '),
    );

    expect(classroom.name, 'ÉCOLE A');
    final storedClass = await (database.select(
      database.classes,
    )..where((row) => row.id.equals(classroom.id!))).getSingle();
    expect(storedClass.nameKey, 'école a');

    await expectLater(
      repository.createClass(const Classroom(id: null, name: 'école a')),
      throwsA(
        isA<ClassRepositoryException>().having(
          (error) => error.failure,
          'failure',
          ClassRepositoryFailure.nameAlreadyExists,
        ),
      ),
    );
  });

  test(
    'preserves legacy colliding names and rejects new equivalent names',
    () async {
      final first = await database
          .into(database.classes)
          .insert(
            ClassesCompanion.insert(
              name: 'Straße',
              nameKey: 'straße',
              createdAtUtc: _timestamp,
            ),
          );
      final second = await database
          .into(database.classes)
          .insert(
            ClassesCompanion.insert(
              name: 'STRASSE',
              nameKey: 'strasse',
              createdAtUtc: _timestamp,
            ),
          );
      await expectLater(
        repository.createClass(const Classroom(id: null, name: 'Strasse')),
        throwsA(
          isA<ClassRepositoryException>().having(
            (error) => error.failure,
            'failure',
            ClassRepositoryFailure.nameAlreadyExists,
          ),
        ),
      );
      await repository.updateClass(Classroom(id: second, name: 'Autre'));
      await repository.archiveClass(first);
      await repository.createClass(const Classroom(id: null, name: 'STRASSE'));
      await expectLater(
        repository.restoreClass(first),
        throwsA(
          isA<ClassRepositoryException>().having(
            (error) => error.failure,
            'failure',
            ClassRepositoryFailure.nameAlreadyExists,
          ),
        ),
      );
      expect((await database.select(database.classes).get()).length, 3);
    },
  );

  test(
    'updates a class name and description in either lifecycle state',
    () async {
      final classroom = await repository.createClass(
        const Classroom(id: null, name: '5e A'),
      );

      await repository.updateClass(
        Classroom(
          id: classroom.id,
          name: '5e B',
          description: 'Groupe du matin',
        ),
      );
      final updatedActive = (await repository.getClasses()).single;
      expect(updatedActive.id, classroom.id);
      expect(updatedActive.name, '5e B');
      expect(updatedActive.description, 'Groupe du matin');

      await repository.archiveClass(classroom.id!);
      await repository.updateClass(
        Classroom(
          id: classroom.id,
          name: '5e C',
          description: 'Groupe modifié',
        ),
      );
      await repository.restoreClass(classroom.id!);

      expect((await repository.getClasses()).single.name, '5e C');
    },
  );

  test(
    'restoring a class fails when an active class has the same name',
    () async {
      final archived = await repository.createClass(
        const Classroom(id: null, name: '3e A'),
      );
      await repository.archiveClass(archived.id!);
      await repository.createClass(const Classroom(id: null, name: '3e A'));

      await expectLater(
        repository.restoreClass(archived.id!),
        throwsA(
          isA<ClassRepositoryException>().having(
            (error) => error.failure,
            'failure',
            ClassRepositoryFailure.nameAlreadyExists,
          ),
        ),
      );
    },
  );

  test('archiving a class with an open session is refused by SQLite', () async {
    final classroom = await repository.createClass(
      const Classroom(id: null, name: '4e C'),
    );
    await _insertOpenSession(database, classroom: classroom);

    await expectLater(
      repository.archiveClass(classroom.id!),
      throwsA(
        isA<ClassRepositoryException>().having(
          (error) => error.failure,
          'failure',
          ClassRepositoryFailure.classHasOpenSession,
        ),
      ),
    );
    expect((await repository.getClasses()).single.name, '4e C');
  });

  test('deletion requires the class to have no students or sessions', () async {
    final withStudent = await repository.createClass(
      const Classroom(id: null, name: '2e A'),
    );
    await database
        .into(database.students)
        .insert(
          StudentsCompanion.insert(
            classId: withStudent.id!,
            lastName: 'Martin',
            firstName: 'Alex',
            createdAtUtc: _timestamp,
          ),
        );

    final withSession = await repository.createClass(
      const Classroom(id: null, name: '2e B'),
    );
    await _insertOpenSession(database, classroom: withSession);

    await expectLater(
      repository.deleteClass(withStudent.id!),
      throwsA(
        isA<ClassRepositoryException>().having(
          (error) => error.failure,
          'failure',
          ClassRepositoryFailure.classHasStudents,
        ),
      ),
    );
    await expectLater(
      repository.deleteClass(withSession.id!),
      throwsA(
        isA<ClassRepositoryException>().having(
          (error) => error.failure,
          'failure',
          ClassRepositoryFailure.classHasSessions,
        ),
      ),
    );
  });

  test('deletes a class that has no students or sessions', () async {
    final classroom = await repository.createClass(
      const Classroom(id: null, name: '1re A'),
    );

    await repository.deleteClass(classroom.id!);

    expect(await repository.getClasses(), isEmpty);
  });
}

Future<void> _insertOpenSession(
  AppDatabase database, {
  required Classroom classroom,
}) async {
  await database
      .into(database.attendanceSessions)
      .insert(
        AttendanceSessionsCompanion.insert(
          classId: classroom.id!,
          classNameSnapshot: classroom.name,
          sessionDate: '2026-12-16',
          startedAtUtc: _timestamp,
          status: 'open',
        ),
      );
}
