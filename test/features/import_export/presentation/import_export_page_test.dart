import 'dart:convert';
import 'dart:typed_data';

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/database/app_database_provider.dart';
import 'package:app_pointage/features/import_export/application/csv_import_providers.dart';
import 'package:app_pointage/features/import_export/presentation/import_export_page.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const csvHeader =
    'NOM,PRENOM,DATE NAISSANCE M,ADRESSE M,CODE POSTAL M,VILLE M,TEL M,MEL M,STATUT M M,CLASSE M';

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.into(db.classes).insert(ClassesCompanion.insert(
          name: '6e A',
          nameKey: '6e a',
          createdAtUtc: '2026-12-16T08:30:00.000Z',
        ));
    await db.into(db.students).insert(StudentsCompanion.insert(
          classId: 1,
          lastName: 'Martin',
          firstName: 'Alex',
          createdAtUtc: '2026-12-16T08:30:00.000Z',
        ));
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester, List<int> bytes) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        csvFilePickerProvider.overrideWithValue(
            () async => PickedCsv('eleves.csv', Uint8List.fromList(bytes))),
      ],
      child: const MaterialApp(home: Scaffold(body: ImportExportPage())),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('add mode previews all fields and confirms class addition',
      (tester) async {
    const row =
        'Dupont,Lou,2011-05-06,2 rue B,75000,Paris,0102030405,lou@example.fr,Actif,6e B';
    await start(tester, utf8.encode('$csvHeader\n$row'));
    await tester.tap(find.text('Ajouter les nouvelles classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    expect(find.textContaining('À importer : 1'), findsOneWidget);
    expect(find.textContaining('Lou'), findsOneWidget);
    expect((await db.select(db.students).get()), hasLength(1));

    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-final-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('1 élève(s) importé(s).'), findsOneWidget);
    expect(await db.select(db.classes).get(), hasLength(2));
    final imported = (await db.select(db.students).get())
        .singleWhere((student) => student.lastName == 'Dupont');
    final profile = await db
        .customSelect(
          'SELECT * FROM StudentDetails WHERE student_id = ?',
          variables: [Variable.withInt(imported.id)],
        )
        .getSingle();
    expect(profile.read<String?>('date_of_birth'), '2011-05-06');
    expect(imported.firstName, 'Lou');
  });

  testWidgets('shows an invalid UTF-8 error without writing', (tester) async {
    await start(tester, [0xff]);
    await tester.tap(find.text('Choisir un fichier CSV'));
    await tester.pumpAndSettle();
    expect(find.text('Le fichier doit être encodé en UTF-8.'), findsOneWidget);
    expect(find.byKey(const Key('import-confirm')), findsNothing);
    expect((await db.select(db.students).get()), hasLength(1));
  });
}
