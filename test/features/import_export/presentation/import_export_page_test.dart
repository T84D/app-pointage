import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/database/app_database_provider.dart';
import 'package:app_pointage/data/repositories/drift_student_repository.dart';
import 'package:app_pointage/features/classes/application/class_providers.dart';
import 'package:app_pointage/features/import_export/application/csv_import_models.dart';
import 'package:app_pointage/features/import_export/application/csv_import_providers.dart';
import 'package:app_pointage/features/import_export/application/student_csv_import.dart';
import 'package:app_pointage/features/import_export/application/student_csv_parser.dart';
import 'package:app_pointage/features/import_export/presentation/import_export_page.dart';
import 'package:app_pointage/features/students/application/student_providers.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final id = await db.into(db.classes).insert(
          ClassesCompanion.insert(
            name: '6e A',
            nameKey: '6e a',
            createdAtUtc: '2026-12-16T08:30:00.000Z',
          ),
        );
    await db.into(db.students).insert(
          StudentsCompanion.insert(
            classId: id,
            lastName: 'Martin',
            firstName: 'Alex',
            createdAtUtc: '2026-12-16T08:30:00.000Z',
          ),
        );
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester, List<int> bytes) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          csvFilePickerProvider.overrideWithValue(
            () async => PickedCsv('eleves.csv', Uint8List.fromList(bytes)),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ImportExportPage())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('requires preview and confirmation, with opt-in for homonyms', (
    tester,
  ) async {
    await start(
      tester,
      utf8.encode('nom;prenom\nMartin;Alex\nDupont;Lou\n;Sam'),
    );
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Valides : 1'), findsOneWidget);
    expect(find.textContaining('Doublons potentiels : 1'), findsOneWidget);
    expect((await db.select(db.students).get()).length, 1);
    await tester.tap(find.byKey(const ValueKey('import-row-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    expect((await db.select(db.students).get()).length, 1);
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('2 élève(s) importé(s).'), findsOneWidget);
    expect((await db.select(db.students).get()).length, 3);
  });

  testWidgets('shows an invalid UTF-8 error without writing', (tester) async {
    await start(tester, [0xff]);
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    expect(find.text('Le fichier doit être encodé en UTF-8.'), findsOneWidget);
    expect(find.byKey(const Key('import-confirm')), findsNothing);
    expect((await db.select(db.students).get()).length, 1);
  });

  testWidgets('allows choosing only one row for a repeated file identifier', (
    tester,
  ) async {
    await start(tester, utf8.encode('nom;prenom;identifiant\nA;B;42\nC;D;42'));
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('import-row-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('import-row-3')));
    await tester.pumpAndSettle();
    expect(find.text('Importer 1 élève(s)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pumpAndSettle();
    final imported = (await db.select(db.students).get())
        .where((student) => student.externalId == '42')
        .single;
    expect(imported.lastName, 'C');
  });

  testWidgets('allows mapping school columns before creating classes', (
    tester,
  ) async {
    await start(
      tester,
      utf8.encode(
        'Identité;Divers;Groupe\nDUPONT Lou;ignoré;6e A\nDURAND Sam;ignoré;5e B',
      ),
    );
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    expect(find.text('Correspondance des colonnes'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mapping-Nom + prénom')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 — Identité').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('mapping-Classe')));
    await tester.tap(find.byKey(const ValueKey('mapping-Classe')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 — Groupe').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mapping-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Valides : 2'), findsOneWidget);
    expect(find.textContaining('5e B (à créer)'), findsOneWidget);
    expect((await db.select(db.classes).get()).length, 1);
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('2 élève(s) importé(s).'), findsOneWidget);
    final classes = await db.select(db.classes).get();
    expect(classes.length, 2);
    final created = classes.singleWhere((c) => c.name == '5e B');
    final imported = (await db.select(db.students).get()).singleWhere(
      (s) => s.firstName == 'Sam',
    );
    expect(imported.classId, created.id);
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    expect(find.text('5e B'), findsWidgets);
  });

  testWidgets('ignores rejected rows when selecting a repeated identifier',
      (tester) async {
    await start(tester, utf8.encode(
      'nom;prenom;identifiant\nA;B;42\nC;D;42\n;Sam;42',
    ));
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('import-row-3')));
    await tester.tap(find.byKey(const ValueKey('import-row-3')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Importer 1 élève(s)'), findsOneWidget);
  });

  testWidgets('imports mapped classes when no active class exists', (
    tester,
  ) async {
    await db.delete(db.students).go();
    await db.delete(db.classes).go();
    await start(tester, utf8.encode('NOM Prenom;CLASSE M\nDUPONT Lou;6e A'));
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mapping-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Valides : 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pumpAndSettle();
    expect((await db.select(db.classes).get()).single.name, '6e A');
    expect((await db.select(db.students).get()).single.lastName, 'DUPONT');
  });

  testWidgets('refreshes lists after leaving during CSV import',
      (tester) async {
    final importer = _DelayedCsvImport(db);
    final bytes = utf8.encode(
      'NOM Prenom;CLASSE M\nDUPONT Lou;6e A\nDURAND Sam;5e B',
    );
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      studentCsvImportProvider.overrideWithValue(importer),
      csvFilePickerProvider.overrideWithValue(
        () async => PickedCsv('eleves.csv', Uint8List.fromList(bytes)),
      ),
    ]);
    final studentFilter =
        studentsProvider((classId: 1, archived: false, search: ''));
    final classListener = container.listen(classesProvider(false), (_, _) {});
    final studentListener = container.listen(studentFilter, (_, _) {});
    await container.read(classesProvider(false).future);
    await container.read(studentFilter.future);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: ImportExportPage())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mapping-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pump();
    await importer.started.future;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: Text('Autre page'))),
    ));
    importer.release.complete();
    await tester.pumpAndSettle();
    expect((await container.read(classesProvider(false).future)).length, 2);
    expect((await container.read(studentFilter.future)).length, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    classListener.close();
    studentListener.close();
    await tester.pump(const Duration(milliseconds: 1));
    container.dispose();
  });
}

class _DelayedCsvImport extends StudentCsvImport {
  _DelayedCsvImport(AppDatabase db)
      : super(db, DriftStudentRepository(db), const StudentCsvParser());

  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<int> import({
    required ImportPreview preview,
    required List<int> bytes,
    required Set<int> selectedLines,
  }) async {
    started.complete();
    await release.future;
    return super.import(
      preview: preview,
      bytes: bytes,
      selectedLines: selectedLines,
    );
  }
}
