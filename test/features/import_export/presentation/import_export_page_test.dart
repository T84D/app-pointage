// ignore_for_file: deprecated_member_use

import 'dart:convert';
import 'dart:typed_data';

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/database/app_database_provider.dart';
import 'package:app_pointage/features/import_export/application/csv_import_providers.dart';
import 'package:app_pointage/features/import_export/presentation/import_export_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final id = await db.into(db.classes).insert(ClassesCompanion.insert(
          name: '6e A',
          nameKey: '6e a',
          createdAtUtc: '2026-12-16T08:30:00.000Z',
        ));
    await db.into(db.students).insert(StudentsCompanion.insert(
          classId: id,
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

  testWidgets('requires preview and confirmation, with opt-in for homonyms',
      (tester) async {
    await start(
        tester, utf8.encode('nom;prenom\nMartin;Alex\nDupont;Lou\n;Sam'));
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

  testWidgets('allows choosing only one row for a repeated file identifier',
      (tester) async {
    await start(tester, utf8.encode('nom;prenom;identifiant\nA;B;42\nC;D;42'));
    await tester.tap(find.text('Choisir un fichier CSV'));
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
}
