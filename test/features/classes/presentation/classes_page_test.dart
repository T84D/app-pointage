// ignore_for_file: deprecated_member_use

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/database/app_database_provider.dart';
import 'package:app_pointage/features/classes/presentation/classes_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('creates, archives, and restores a class', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: const MaterialApp(
          home: Scaffold(body: ClassesPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aucune classe pour le moment.'), findsOneWidget);

    await tester.tap(find.text('Nouvelle classe'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('class-name')), '6e A');
    await tester.tap(find.text('Créer la classe'));
    await tester.pumpAndSettle();
    expect(find.text('6e A'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions pour 6e A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archiver'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-class-action')));
    await tester.pumpAndSettle();
    expect(find.text('Aucune classe pour le moment.'), findsOneWidget);

    await tester.tap(find.text('Archivées'));
    await tester.pumpAndSettle();
    expect(find.text('6e A'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions pour 6e A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-class-action')));
    await tester.pumpAndSettle();
    expect(find.text('6e A'), findsNothing);
  });
}
