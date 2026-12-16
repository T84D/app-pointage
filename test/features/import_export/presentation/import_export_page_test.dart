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

  Future<void> choose(WidgetTester tester) async {
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
  }

  Future<void> preview(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('mapping-next')));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pumpAndSettle();
  }

  testWidgets('legacy format previews and requires confirmation for homonyms', (
    tester,
  ) async {
    await start(
      tester,
      utf8.encode('nom;prenom\nMartin;Alex\nDupont;Lou\n;Sam'),
    );
    await choose(tester);
    expect(find.textContaining('Étape 2 sur 4'), findsOneWidget);
    await preview(tester);
    expect(find.textContaining('Élèves détectés : 3'), findsOneWidget);
    expect(find.textContaining('Doublons : 1'), findsOneWidget);
    expect(find.textContaining('Lignes invalides : 1'), findsOneWidget);
    expect((await db.select(db.students).get()).length, 1);
    await tester.tap(find.byKey(const ValueKey('import-row-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Étape 4 sur 4'), findsOneWidget);
    expect((await db.select(db.students).get()).length, 1);
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('2 élève(s) importé(s).'), findsOneWidget);
    expect((await db.select(db.students).get()).length, 3);
  });

  testWidgets('shows an invalid UTF-8 error without writing', (tester) async {
    await start(tester, [0xff]);
    await choose(tester);
    expect(find.text('Le fichier doit être encodé en UTF-8.'), findsOneWidget);
    expect((await db.select(db.students).get()).length, 1);
  });

  testWidgets('allows choosing only one repeated identifier', (tester) async {
    await start(tester, utf8.encode('nom;prenom;identifiant\nA;B;42\nC;D;42'));
    await choose(tester);
    await preview(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('import-row-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('import-row-3')));
    await tester.pumpAndSettle();
    expect(find.text('Continuer avec 1 élève(s)'), findsOneWidget);
    await confirm(tester);
    final imported = (await db.select(db.students).get()).singleWhere(
      (student) => student.externalId == '42',
    );
    expect(imported.lastName, 'C');
  });

  testWidgets('groups Unicode class names and ignores rejected rows when selecting IDs', (tester) async {
    await start(tester, utf8.encode(
      'nom;prenom;classe;identifiant\n'
      'A;B;Straße;42\nC;D;STRASSE;42\n;Sam;;42',
    ));
    await choose(tester);
    await preview(tester);
    expect(find.textContaining('Classes détectées : 1'), findsOneWidget);
    expect(find.textContaining('Classes à créer : 1'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('import-row-3')));
    await tester.tap(find.byKey(const ValueKey('import-row-3')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Continuer avec 1 élève(s)'), findsOneWidget);
    await confirm(tester);
    expect((await db.select(db.classes).get()).length, 2);
  });

  testWidgets('detects school columns and confirms new classes explicitly', (
    tester,
  ) async {
    await start(
      tester,
      utf8.encode(
        'NOM Prenom,ADRESSE M,CLASSE M\n'
        'DUPONT Lou,"12, rue",6e A\n'
        'DA SILVA Sarah Marie,privé,5e B\n'
        'DURAND SAM,privé,5e B',
      ),
    );
    await choose(tester);
    expect(find.text('Nom complet : NOM Prenom'), findsOneWidget);
    expect(find.text('Classe : CLASSE M'), findsOneWidget);
    expect(find.byKey(const ValueKey('mapping-Nom + prénom')), findsNothing);
    await preview(tester);
    expect(find.textContaining('Élèves détectés : 3'), findsOneWidget);
    expect(find.textContaining('Classes détectées : 2'), findsOneWidget);
    expect(find.textContaining('Classes à créer : 1'), findsOneWidget);
    expect(find.textContaining('Lignes invalides : 1'), findsOneWidget);
    expect((await db.select(db.classes).get()).length, 1);
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Classes à créer : 5e B'), findsOneWidget);
    expect((await db.select(db.classes).get()).length, 1);
    expect((await db.select(db.students).get()).length, 1);
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pumpAndSettle();
    final classes = await db.select(db.classes).get();
    final created = classes.singleWhere((c) => c.name == '5e B');
    final imported = (await db.select(db.students).get()).singleWhere(
      (s) => s.firstName == 'Sarah Marie',
    );
    expect(imported.lastName, 'DA SILVA');
    expect(imported.classId, created.id);
  });

  testWidgets('permits manual matching when columns are not recognized', (
    tester,
  ) async {
    await start(
      tester,
      utf8.encode(
        'Identité;Divers;Groupe\nDUPONT Lou;ignoré;6e A\nDURAND Sam;ignoré;5e B',
      ),
    );
    await choose(tester);
    await tester.tap(find.byKey(const ValueKey('mapping-Nom + prénom')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 — Identité').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('mapping-Classe')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mapping-Classe')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 — Groupe').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('mapping-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mapping-confirm')));
    await tester.pumpAndSettle();
    await preview(tester);
    expect(find.textContaining('Élèves détectés : 2'), findsOneWidget);
    await confirm(tester);
    expect((await db.select(db.classes).get()).length, 2);
  });

  testWidgets('can correct automatically detected columns before preview', (
    tester,
  ) async {
    await start(tester, utf8.encode('nom,prenom,classe\nDupont,Lou,5e B'));
    await choose(tester);
    await tester.tap(find.text('Modifier la correspondance'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('mapping-Classe')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mapping-Classe')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Non utilisé').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('mapping-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mapping-confirm')));
    await tester.pumpAndSettle();
    await preview(tester);
    expect(find.textContaining('Classes à créer : 0'), findsOneWidget);
    await confirm(tester);
    expect((await db.select(db.classes).get()).length, 1);
    expect(
      (await db.select(db.students).get())
          .singleWhere((student) => student.lastName == 'Dupont')
          .classId,
      (await db.select(db.classes).get()).single.id,
    );
  });

  testWidgets('imports into new classes when none exist', (tester) async {
    await db.delete(db.students).go();
    await db.delete(db.classes).go();
    await start(tester, utf8.encode('NOM Prenom;CLASSE M\nDUPONT Lou;6e A'));
    await choose(tester);
    await preview(tester);
    await confirm(tester);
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
    await tester.tap(find.byKey(const Key('mapping-next')));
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
