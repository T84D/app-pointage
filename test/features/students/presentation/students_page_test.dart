import 'dart:async';

import 'package:app_pointage/data/database/app_database.dart' hide Student;
import 'package:app_pointage/data/database/app_database_provider.dart';
import 'package:app_pointage/data/repositories/drift_student_repository.dart';
import 'package:app_pointage/domain/entities/student.dart';
import 'package:app_pointage/features/students/application/student_providers.dart';
import 'package:app_pointage/features/students/presentation/students_page.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    for (final name in ['6e A', '6e B']) {
      await db.into(db.classes).insert(ClassesCompanion.insert(
            name: name,
            nameKey: name.toLowerCase(),
            createdAtUtc: '2026-12-16T08:30:00.000Z',
          ));
    }
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: const MaterialApp(home: Scaffold(body: StudentsPage())),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> add(
      WidgetTester tester, String last, String first, String external) async {
    await tester.tap(find.text('Ajouter un élève'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('student-last-name')), last);
    await tester.enterText(find.byKey(const Key('student-first-name')), first);
    await tester.enterText(
        find.byKey(const Key('student-external-id')), external);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
  }

  testWidgets('creates, searches, archives and restores a student',
      (tester) async {
    await start(tester);
    await add(tester, 'Martin', 'Alex', '42');
    expect(find.text('Martin Alex'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('student-search')), 'alex');
    await tester.pumpAndSettle();
    expect(find.text('Martin Alex'), findsOneWidget);
    await tester.tap(find.byTooltip('Actions pour Martin Alex'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archiver'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-student-action')));
    await tester.pumpAndSettle();
    expect(find.text('Aucun élève trouvé.'), findsOneWidget);
    await tester.tap(find.text('Archivés'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions pour Martin Alex'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-student-action')));
    await tester.pumpAndSettle();
    expect(find.text('Aucun élève archivé.'), findsOneWidget);
  });

  testWidgets('shows an identifier conflict without discarding the form',
      (tester) async {
    await start(tester);
    await add(tester, 'Martin', 'Alex', '42');
    await add(tester, 'Dupont', 'Lou', '42');
    expect(find.textContaining('Cet identifiant est déjà utilisé'),
        findsOneWidget);
    expect(find.text('Dupont'), findsOneWidget);
  });

  testWidgets('transfers to another active class', (tester) async {
    await start(tester);
    await add(tester, 'Martin', 'Alex', '');
    await tester.tap(find.byTooltip('Actions pour Martin Alex'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transférer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6e B').last);
    await tester.pumpAndSettle();
    expect(find.text('Aucun élève trouvé.'), findsOneWidget);
    final row = await db.select(db.students).getSingle();
    final dest = await (db.select(db.classes)
          ..where((c) => c.id.equals(row.classId)))
        .getSingle();
    expect(dest.name, '6e B');
  });

  testWidgets('edits and deletes an unreferenced student', (tester) async {
    await start(tester);
    await add(tester, 'Martin', 'Alex', '');
    await tester.tap(find.byTooltip('Actions pour Martin Alex'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('student-first-name')), 'Lou');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Martin Lou'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions pour Martin Lou'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-student-action')));
    await tester.pumpAndSettle();
    expect(find.text('Aucun élève trouvé.'), findsOneWidget);
    expect(await db.select(db.students).get(), isEmpty);
  });

  testWidgets('shows why an open session prevents archiving', (tester) async {
    await start(tester);
    await add(tester, 'Martin', 'Alex', '');
    final student = await db.select(db.students).getSingle();
    final classroom = await (db.select(db.classes)
          ..where((c) => c.id.equals(student.classId)))
        .getSingle();
    const time = '2026-12-16T08:30:00.000Z';
    final sessionId = await db
        .into(db.attendanceSessions)
        .insert(AttendanceSessionsCompanion.insert(
          classId: classroom.id,
          classNameSnapshot: classroom.name,
          sessionDate: '2026-12-16',
          startedAtUtc: time,
          status: 'open',
        ));
    await db.into(db.attendances).insert(AttendancesCompanion.insert(
          sessionId: sessionId,
          studentId: student.id,
          lastNameSnapshot: student.lastName,
          firstNameSnapshot: student.firstName,
          studentExternalIdSnapshot: Value(student.externalId),
          status: 'unmarked',
        ));

    await tester.tap(find.byTooltip('Actions pour Martin Alex'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archiver'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-student-action')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Terminez ou annulez la session ouverte'),
        findsOneWidget);
    expect(find.text('Martin Alex'), findsOneWidget);
  });

  test('disposes unused search filters', () async {
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    final provider =
        studentsProvider((classId: 1, archived: false, search: 'alex'));
    final listener = container.listen(provider, (_, _) {});
    await container.read(provider.future);
    expect(container.exists(provider), isTrue);
    listener.close();
    await container.pump();
    expect(container.exists(provider), isFalse);
    container.dispose();
  });

  testWidgets('refreshes students after leaving during archive',
      (tester) async {
    await db.into(db.students).insert(StudentsCompanion.insert(
          classId: 1,
          lastName: 'Martin',
          firstName: 'Alex',
          createdAtUtc: '2026-12-16T08:30:00.000Z',
        ));
    final repository = _DelayedStudentRepository(db, delayCreate: false);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      studentRepositoryProvider.overrideWithValue(repository),
    ]);
    final provider =
        studentsProvider((classId: 1, archived: false, search: ''));
    final listener = container.listen(provider, (_, _) {});
    await container.read(provider.future);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: StudentsPage())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions pour Martin Alex'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archiver'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-student-action')));
    await tester.pump();
    await repository.started.future;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: Text('Autre page'))),
    ));
    repository.release.complete();
    await tester.pumpAndSettle();
    expect(await container.read(provider.future), isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    listener.close();
    await tester.pump(const Duration(milliseconds: 1));
    container.dispose();
  });

  testWidgets('refreshes students after leaving during form save',
      (tester) async {
    final repository = _DelayedStudentRepository(db, delayCreate: true);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      studentRepositoryProvider.overrideWithValue(repository),
    ]);
    final provider =
        studentsProvider((classId: 1, archived: false, search: ''));
    final listener = container.listen(provider, (_, _) {});
    await container.read(provider.future);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: StudentsPage())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter un élève'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('student-last-name')), 'Martin');
    await tester.enterText(find.byKey(const Key('student-first-name')), 'Alex');
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    await repository.started.future;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: Text('Autre page'))),
    ));
    repository.release.complete();
    await tester.pumpAndSettle();
    expect((await container.read(provider.future)).single.lastName, 'Martin');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    listener.close();
    await tester.pump(const Duration(milliseconds: 1));
    container.dispose();
  });
}

class _DelayedStudentRepository extends DriftStudentRepository {
  _DelayedStudentRepository(super.database, {required this.delayCreate});

  final bool delayCreate;
  final started = Completer<void>();
  final release = Completer<void>();

  Future<void> _wait() async {
    started.complete();
    await release.future;
  }

  @override
  Future<void> archiveStudent(int id) async {
    if (!delayCreate) await _wait();
    await super.archiveStudent(id);
  }

  @override
  Future<void> createStudent(Student student) async {
    if (delayCreate) await _wait();
    await super.createStudent(student);
  }
}
